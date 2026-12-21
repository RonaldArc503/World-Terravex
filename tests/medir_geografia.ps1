param([int]$Seconds=18,[int[]]$Seeds=@(31415,31416,414),[switch]$Village,[switch]$Families,[switch]$Trades,[switch]$Routes,[switch]$Realms,[switch]$Wars,[switch]$Tech,[switch]$Culture,[switch]$River,[switch]$Districts,[switch]$Mills,[switch]$Pioneers,[switch]$Walls,[ValidateRange(0,5)][int]$Territory=0,[ValidateRange(0,5)][int]$Army=0)
$ErrorActionPreference="Stop"
$project=Split-Path -Parent $PSScriptRoot
$exe=Join-Path $project 'build\CuencaDelAmbar.exe'
$out=Join-Path $project 'docs\pruebas\geografia'
if ($Village) { $out=Join-Path $project 'docs\pruebas\agricultura' }
if ($Families) { $out=Join-Path $project 'docs\pruebas\familias' }
if ($Trades) { $out=Join-Path $project 'docs\pruebas\oficios' }
if ($Routes) { $out=Join-Path $project 'docs\pruebas\aldeas' }
if ($Realms) { $out=Join-Path $project 'docs\pruebas\reinos' }
if ($Wars) { $out=Join-Path $project 'docs\pruebas\guerras' }
if ($Tech) { $out=Join-Path $project 'docs\pruebas\tecnologia' }
if ($Culture) { $out=Join-Path $project 'docs\pruebas\culturas' }
if ($Army) { $out=Join-Path $project 'docs\pruebas\ejercito' }
if ($Territory) { $out=Join-Path $project 'docs\pruebas\territorios' }
if ($Walls) { $out=Join-Path $project 'docs\pruebas\murallas' }
if ($Pioneers) { $out=Join-Path $project 'docs\pruebas\pioneros' }
if ($Mills) { $out=Join-Path $project 'docs\pruebas\molinos' }
if ($Districts) { $out=Join-Path $project 'docs\pruebas\barrios' }
if ($River) { $out=Join-Path $project 'docs\pruebas\fluvial' }
$threads=[Environment]::ProcessorCount
$oldProfile=$env:APPDATA
# Separate profile, so profiling never changes the player's checkpoints or logs.
try {
    $env:APPDATA=Join-Path $project 'build\benchmark-geografia'
    New-Item -ItemType Directory -Path $out,$env:APPDATA -Force | Out-Null
    foreach ($seed in $Seeds) {
        $extra=if ($seed -eq 414) { @('--size=240','--rivers=2','--lakes=2','--mountains=15') } else { @() }
        $arguments=@('--',"--benchmark=$Seconds","--seed=$seed","--count=60")+$extra
        $label=if ($Army) { "$seed-x$Army" } elseif ($Territory) { "$seed-x$Territory" } else { "$seed" }
        if ($Army) { $arguments+="--benchmark-army=$Army" }
        if ($Territory) { $arguments+="--benchmark-territory=$Territory" }
        if ($Walls) { $arguments+='--benchmark-siege' }
        if ($Mills -or $Pioneers) { $arguments+='--benchmark-mills' }
        if ($Districts) { $arguments+='--benchmark-districts' }
        if ($River) {
            if ($seed -ne 31415) { throw 'El ejemplo usa la semilla 31415.' }
            $arguments+='--benchmark-river'
        }
        if ($Culture) { $arguments+='--benchmark-culture' }
        if ($Village) { $arguments+='--benchmark-village' }
        if ($Families) { $arguments+='--benchmark-families' }
        if ($Trades) { $arguments+='--benchmark-trades' }
        if ($Tech) {
            if ($seed -ne 31415) { throw 'El ejemplo usa la semilla 31415.' }
            $arguments+='--benchmark-tech'
        }
        if ($Wars) {
            if ($seed -ne 31415) { throw 'La campaña de ejemplo usa la semilla 31415.' }
            $arguments+='--benchmark-war'
        }
        if ($Realms) {
            if ($seed -ne 31415) { throw 'El ejemplo de reinos usa la semilla 31415.' }
            $arguments+='--benchmark-realms'
        }
        if ($Routes) {
            if ($seed -ne 31415) { throw 'El ejemplo de rutas usa la semilla 31415.' }
            $arguments+='--benchmark-routes'
        }
        $start=Get-Date
        $game=Start-Process -FilePath $exe -WindowStyle Hidden -WorkingDirectory $project -ArgumentList $arguments -PassThru
        $timer=[Diagnostics.Stopwatch]::StartNew()
        $prev=0.0
        $cpu=0.0
        $samples=while (-not $game.HasExited) {
            $zone=Get-Counter -Counter '\Thermal Zone Information(*)\High Precision Temperature' -MaxSamples 1 -ErrorAction SilentlyContinue
            $sensor=$zone.CounterSamples | Where-Object Path -Match 'tz01' | Select-Object -First 1
            if (-not $sensor) { Start-Sleep -Milliseconds 600 }
            $game.Refresh()
            if ($game.HasExited) { break }
            $now=$timer.Elapsed.TotalSeconds
            $time=$game.TotalProcessorTime.TotalSeconds
            $gpu=(& nvidia-smi -i 0 --query-gpu=temperature.gpu,utilization.gpu,memory.used --format=csv,noheader,nounits) -split ', *'
            [PSCustomObject]@{
                seconds=[Math]::Round($now,2)
                process_cpu_pct=[Math]::Round(100*($time-$cpu)/($now-$prev)/$threads,2)
                working_set_mib=[Math]::Round($game.WorkingSet64/1MB,1)
                gpu_c=[int]$gpu[0]
                gpu_pct=[int]$gpu[1]
                total_gpu_mib=[int]$gpu[2]
                zone_tz01_c=if ($sensor) { [Math]::Round($sensor.RawValue/10.0-273.15,1) }
            }
            $prev=$now
            $cpu=$time
            if ($now -gt $Seconds+150) { throw "Tiempo agotado para $seed." }
        }
        $source=Get-ChildItem -LiteralPath $env:APPDATA -Filter 'bench-60.json' -Recurse -File | Where-Object { $_.LastWriteTime -ge $start } | Select-Object -First 1
        if (-not $source -or $game.ExitCode -ne 0) { throw "Error de medición $seed." }
        Copy-Item -LiteralPath $source.FullName -Destination (Join-Path $out "bench-$label.json") -Force
        $samples | Export-Csv -LiteralPath (Join-Path $out "hardware-$label.csv") -Encoding utf8
        Get-Content -LiteralPath $source.FullName -Raw | ConvertFrom-Json | Format-Table seed,fps,p95_ms,p99_ms,over_16_67,video_mib,generation_ms
        $samples | Measure-Object -Property process_cpu_pct,working_set_mib,gpu_c,gpu_pct,total_gpu_mib,zone_tz01_c -Average -Maximum | Format-Table Property,Average,Maximum
    }
} finally {
    $env:APPDATA=$oldProfile
}
