param([Parameter(Mandatory)][string]$Godot, [switch]$SinLimite)
$ErrorActionPreference='Stop'
$engine=(Resolve-Path -LiteralPath $Godot).Path
$root=Split-Path -Parent $PSScriptRoot
$lab=Join-Path $root ('build/lab/terraformacion/'+[guid]::NewGuid().ToString('N'))
$log=Join-Path $lab 'carga.log'
$csv=Join-Path $lab 'carga.csv'
$profileBefore=$env:APPDATA
$localBefore=$env:LOCALAPPDATA
try {
    $env:APPDATA=Join-Path $lab 'perfil'
    $env:LOCALAPPDATA=Join-Path $lab 'local'
    New-Item -ItemType Directory -Path $env:APPDATA,$env:LOCALAPPDATA -Force | Out-Null
    $options=@('--path','.', '--resolution','1536x864','--position','-4200,-4200','--audio-driver','Dummy','--quit-after','1800','--log-file',('"'+$log+'"'),'-s','tests/terraform_load.gd')
    if ($SinLimite) { $options+=@('--','--uncapped') }
    $gpu=Get-Command nvidia-smi -ErrorAction SilentlyContinue
    $proc=Start-Process -FilePath $engine -WindowStyle Hidden -ArgumentList $options -WorkingDirectory $root -PassThru
    'S,RAM_MiB,PeakRAM_MiB,GPU_C,GPU_MiB,GPU_pct' | Set-Content -LiteralPath $csv
    $timer=[Diagnostics.Stopwatch]::StartNew()
    while (!$proc.HasExited) {
        $proc.Refresh()
        if ($proc.HasExited) {break}
        $ram=[int]($proc.WorkingSet64/1MB)
        $peak=[int]($proc.PeakWorkingSet64/1MB)
        $device=',,'
        if ($gpu) {
            $sample=@(& $gpu.Source --query-gpu=temperature.gpu,memory.used,utilization.gpu --format=csv,noheader,nounits)
            if ($LASTEXITCODE -eq 0 -and $sample.Count) {$device=$sample[0]}
        }
        "$([int]$timer.Elapsed.TotalSeconds),$ram,$peak,$device" | Add-Content -LiteralPath $csv
        Start-Sleep -Milliseconds 800
    }
    Get-Content -LiteralPath $log
    Write-Output $csv
    if ($proc.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:') -or !(Select-String -LiteralPath $log -Pattern 'ESTRÉS · errores 0')) {
        throw "Falló la prueba de edición. Consulta $log"
    }
} finally {
    $env:APPDATA=$profileBefore
    $env:LOCALAPPDATA=$localBefore
}
