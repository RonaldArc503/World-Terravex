param([int]$Seconds=20,[int[]]$Counts=@(120,2000,5000))
$ErrorActionPreference="Stop"
$root=Split-Path -Parent $PSScriptRoot
$folder=Join-Path $root 'docs\pruebas\aldea'
New-Item -ItemType Directory -Force -Path $folder | Out-Null
$exe=Join-Path $root 'build\CuencaDelAmbar.exe'
$smi=Join-Path $env:SystemRoot 'System32\nvidia-smi.exe'
$threads=[Environment]::ProcessorCount
foreach($n in $Counts) {
    $start=Get-Date
    $game=Start-Process -FilePath $exe -WorkingDirectory $root -ArgumentList @('--',"--benchmark=$Seconds","--count=$n") -PassThru
    $timer=[Diagnostics.Stopwatch]::StartNew()
    $previousTime=0.0
    $previousCpu=0.0
    $data=while(-not $game.HasExited) {
        Start-Sleep -Milliseconds 620
        $game.Refresh()
        if ($game.HasExited) { break }
        $now=$timer.Elapsed.TotalSeconds
        $cpu=$game.TotalProcessorTime.TotalSeconds
        $cpuPct=100*($cpu-$previousCpu)/($now-$previousTime)/$threads
        $memory=$game.WorkingSet64/1MB
        $previousTime=$now
        $previousCpu=$cpu
        $gpu=(& $smi -i 0 --query-gpu=temperature.gpu,utilization.gpu,memory.used --format=csv,noheader,nounits) -split ', *'
        [PSCustomObject]@{
            seconds=[Math]::Round($now,2)
            process_cpu_pct=[Math]::Round($cpuPct,2)
            working_set_mib=[Math]::Round($memory,1)
            gpu_c=[int]$gpu[0]
            gpu_pct=[int]$gpu[1]
            total_gpu_mib=[int]$gpu[2]
        }
        if ($now -gt $Seconds+40) { throw "Se agotó el tiempo previsto para medir $n." }
    }
    $source=Get-ChildItem -LiteralPath "$env:APPDATA\Godot\app_userdata" -Filter "bench-$n.json" -Recurse -File | Where-Object { $_.LastWriteTime -ge $start -and $_.Directory.Name -like 'Cuenca del *mbar' } | Select-Object -First 1
    if (-not $source) { throw "Falta el informe para $n." }
    Copy-Item -LiteralPath $source.FullName -Destination $folder -Force
    $data | Export-Csv -LiteralPath (Join-Path $folder "hardware-$n.csv") -Encoding utf8
    Get-Content -LiteralPath $source.FullName
    $data | Measure-Object -Property process_cpu_pct,working_set_mib,gpu_c,gpu_pct,total_gpu_mib -Maximum -Average | Format-Table Property,Maximum,Average
}
