param([string]$Exe = "$PSScriptRoot\..\build\CuencaDelAmbar.exe", [switch]$SinAudio)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$exePath = (Resolve-Path -LiteralPath $Exe).Path
$profilePath = Join-Path $project ("build\lab\inicio-" + [guid]::NewGuid().ToString('N'))
$original = $env:APPDATA
try {
    New-Item -ItemType Directory -Path $profilePath | Out-Null
    $env:APPDATA = $profilePath
    $gameArgs = '--resolution 1536x864 --position -5200,-5200 --audio-driver Dummy -- --trace-startup --benchmark=12 --seed=31415 --size=192 --benchmark-village=5'
    if ($SinAudio) { $gameArgs += ' --sin-audio' }
    $process = Start-Process -FilePath $exePath -ArgumentList $gameArgs -WorkingDirectory $project -WindowStyle Hidden -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw "Código de salida $($process.ExitCode)" }
    $log = Get-ChildItem -LiteralPath $profilePath -Recurse -File -Filter 'startup.json' | Select-Object -First 1
    if (!$log) { throw 'Falta la traza de arranque' }
    $frames = Get-Content -Raw -LiteralPath $log.FullName | ConvertFrom-Json
    $stats = Get-Content -Raw -LiteralPath (Join-Path $log.DirectoryName 'bench-60.json') | ConvertFrom-Json
    $preparation = @($frames | Where-Object phase -eq 'warmup')
    $game = @($frames | Where-Object phase -eq 'play')
    if ($frames.Count -ne 12 -or !$preparation.Count -or !$game.Count -or $frames[0].phase -ne 'warmup') { throw 'Inicio incompleto' }
    if ($game[0].tick -ne 4900 -or ($preparation | Where-Object tick -ne 4900)) { throw 'El mundo avanzó durante la preparación' }
    if ($game[0].calls -le 0 -or $stats.tick -le 4900 -or $stats.speed -ne 5) { throw 'Faltan dibujo o simulación' }
    [pscustomobject]@{
        GPU = $stats.gpu
        Preparacion_ms = $stats.warmup_ms
        Primer_dibujo_jugable_ms = $game[0].draw_ms
        Pico_desde_inicio_ms = $stats.peak_from_play_ms
        P95_ms = $stats.p95_ms
        Archivos = $log.DirectoryName
    }
    if ($stats.peak_from_play_ms -ge 1000) { throw 'Pausa de un segundo o más durante la partida' }
} finally {
    $env:APPDATA = $original
}
