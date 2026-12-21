param([int[]]$Seeds=@(31415,31416,414,42,8765),[int]$Years=150,[switch]$Wars,[switch]$Tech,[switch]$Culture,[switch]$River,[switch]$Districts,[switch]$Mills,[int]$Size=192,
    [string]$Godot="$HOME\Desktop\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe")
$ErrorActionPreference='Stop'
$project=Split-Path -Parent $PSScriptRoot
$oldProfile=$env:APPDATA
$jobs=@()
$phase=if ($Mills) { 'molinos' } elseif ($Districts) { 'barrios' } elseif ($River) { 'fluvial' } elseif ($Culture) { 'culturas' } elseif ($Tech) { 'tecnologia' } elseif ($Wars) { 'guerras' } else { 'reinos' }
try {
    foreach ($seed in $Seeds) {
        $env:APPDATA=Join-Path $project "build\lab\$phase-$seed"
        New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
        $duration=if ($seed -eq 31415) { [Math]::Max(300,$Years) } else { $Years }
        $log=Join-Path $project "docs\pruebas\$phase\valle-$seed.txt"
        $err=Join-Path $env:APPDATA 'stderr.txt'
        $argsGame=@('--headless','--path','.','--script','res://tests/communities.gd','--',"--years=$duration","--seed=$seed","--size=$Size")
        $game=Start-Process -FilePath $Godot -WorkingDirectory $project -ArgumentList $argsGame -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $err -PassThru
        $jobs+=@{game=$game; log=$log; err=$err}
    }
    foreach ($job in $jobs) {
        $job.game.WaitForExit()
        Get-Content $job.log -Tail 2
        if ($job.game.ExitCode -ne 0 -or (Get-Item $job.err).Length -gt 0) {
            Get-Content $job.err
            throw "Error en $($job.log)"
        }
    }
} finally {
    $env:APPDATA=$oldProfile
}
