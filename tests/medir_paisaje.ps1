param([Parameter(Mandatory)][string]$Godot,[ValidateSet('perf-antes','perf-despues')][string]$Mode='perf-despues')
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$lab=Join-Path $root 'build/lab/arte'
$dir=Join-Path $lab $Mode
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$origin=$env:APPDATA
try {
  $env:APPDATA=Join-Path $lab 'perfil'
  $p=Start-Process -FilePath $Godot -WorkingDirectory $root -WindowStyle Hidden -PassThru -ArgumentList "--path . --resolution 1536x864 --position -4200,-4200 --audio-driver Dummy --quit-after 3200 --log-file `"$dir/game.log`" -s tests/landscape_art.gd -- $Mode"
  $timer=[Diagnostics.Stopwatch]::StartNew()
  $last=0
  $cpu=0
  $samples=while (!$p.WaitForExit(400)) {
    $p.Refresh()
    if ($p.HasExited) {break}
    $now=$timer.Elapsed.TotalSeconds
    $used=$p.CPU
    $stats=@(& nvidia-smi.exe --query-gpu=utilization.gpu,temperature.gpu,memory.used --format=csv,noheader,nounits)
    if ($stats.Count -and $stats[0] -match '^\d+,') {
      $v=$stats[0] -split ',\s*'
      [pscustomobject]@{unix_ms=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
        cpu_pct=[math]::Round(100*($used-$cpu)/(($now-$last)*[Environment]::ProcessorCount),2)
        ram_mib=[int]($p.WorkingSet64/1MB)
        gpu_pct=$v[0]
        gpu_c=$v[1]
        vram_mib=$v[2]}
    }
    $last=$now
    $cpu=$used
  }
  $samples | Export-Csv "$dir/hardware.csv"
  Get-Content "$dir/game.log" -Encoding utf8
  if ($p.ExitCode -or (Import-Csv "$dir/frames.csv").Count -ne 2400) {throw "Medición incompleta"}
} finally { $env:APPDATA=$origin }
