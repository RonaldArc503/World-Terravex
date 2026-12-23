param(
  [string]$Binary='build/CuencaDelAmbar.exe',
  [ValidateRange(1,86400)][int]$Seconds=3600,
  [int]$Seed=31415
)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$exe=(Resolve-Path -LiteralPath $Binary).Path
$lab=Join-Path $root ('build/lab/166/'+[guid]::NewGuid().ToString('N'))
$original=$env:APPDATA
function Copy-ScaleCheckpoint([string]$folder) {
  $save=Get-ChildItem -LiteralPath $env:APPDATA -Recurse -Filter auto.sav | Select-Object -First 1
  if (!$save) {return}
  $dest=Join-Path $folder "$($save.LastWriteTimeUtc.Ticks).sav"
  if (!(Test-Path -LiteralPath $dest)) {
    Copy-Item -LiteralPath $save.FullName -Destination $dest
  }
}
try {
  $env:APPDATA=Join-Path $lab 'profile'
  New-Item -ItemType Directory -Path $env:APPDATA -Force | Out-Null
  $smi=Join-Path $env:windir 'System32/nvidia-smi.exe'
  $clock=[Diagnostics.Stopwatch]::StartNew()
  $args2="--resolution 1536x864 --position -5200,-5200 --log-file ""$lab/game.log"" -- --benchmark-scale=$Seconds --seed=$Seed"
  $p=Start-Process -FilePath $exe -ArgumentList $args2 -WindowStyle Hidden -PassThru
  Write-Output "PID $($p.Id) · $lab"
  $prevCpu=0
  $prevTime=0
  $archive=New-Item -ItemType Directory -Path "$lab/checkpoints"
  while (!$p.WaitForExit(5000)) {
    $p.Refresh()
    if ($p.HasExited) {break}
    $now=$clock.Elapsed.TotalSeconds
    $cpu=$p.CPU
    $mb=[int]($p.WorkingSet64/1MB)
    $priv=[int]($p.PrivateMemorySize64/1MB)
    $gpu=@($null,$null,$null)
    if (Test-Path -LiteralPath $smi) {
      $lines=@(& $smi --query-gpu=utilization.gpu,temperature.gpu,memory.used --format=csv,noheader,nounits)
      if ($lines.Count -gt 0 -and $lines[0] -match '^\d+,') {$gpu=$lines[0] -split ',\s*'}
    }
    [pscustomobject]@{
      seconds=[math]::Round($now,2)
      cpu_pct=[math]::Round(100*($cpu-$prevCpu)/(($now-$prevTime)*[Environment]::ProcessorCount),2)
      ram_mib=$mb
      private_mib=$priv
      gpu_pct=$gpu[0]
      gpu_c=$gpu[1]
      device_vram_mib=$gpu[2]
    } | Export-Csv -Append -Path "$lab/hardware.csv"
    $prevCpu=$cpu
    $prevTime=$now
    Copy-ScaleCheckpoint $archive.FullName
  }
  Copy-ScaleCheckpoint $archive.FullName
  $report=Get-ChildItem $env:APPDATA -Recurse -Filter scale.jsonl | Select-Object -First 1
  if (!$report) {throw "Falta el informe de $lab"}
  Copy-Item -LiteralPath $report.FullName -Destination "$lab/scale.jsonl"
  $events=Get-Content -LiteralPath $report.FullName | ConvertFrom-Json
  $last=$events[-1]
  $expected=@($events | Where-Object event -eq 'save').Count
  $actual=@(Get-ChildItem -LiteralPath $archive.FullName -Filter *.sav).Count
  $last | ConvertTo-Json -Depth 4
  if ($p.ExitCode -ne 0 -or $last.event -ne 'end' -or $last.failed -or $last.active_s -lt $Seconds -or $actual -ne $expected -or
      (Select-String -Path "$lab/game.log" -Pattern 'ERROR:' -Quiet)) {
    throw "Falló la prueba de escala en $lab"
  }
} finally {
  $env:APPDATA=$original
}
