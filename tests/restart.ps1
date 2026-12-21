# Exercise the real Windows export in a separate profile without focusing it.
param([switch]$Village,[switch]$Families,[switch]$Trades,[switch]$Routes,[switch]$Realms,[switch]$Wars,[switch]$Tech,[switch]$Culture,[switch]$River,[switch]$Districts,[switch]$Mills,[switch]$Pioneers,[switch]$Walls,[switch]$Territory,[switch]$Army,[switch]$Strategy)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$exe=Join-Path $root 'build\CuencaDelAmbar.exe'
$lab=Join-Path $root ('build\qa-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $lab | Out-Null
if (-not ('GameWindowTest' -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class GameWindowTest {
    delegate bool Visitor(IntPtr h, IntPtr data);
    [DllImport("user32.dll")] static extern bool EnumWindows(Visitor cb,IntPtr data);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out int id);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,int msg,int key,int data);
    public static IntPtr Find(int pid) {
        IntPtr target=IntPtr.Zero;
        EnumWindows((h,d)=>{
            int id;
            GetWindowThreadProcessId(h,out id);
            if(id==pid && GetWindowTextLength(h)>0){target=h;return false;}
            return true;
        },IntPtr.Zero);
        return target;
    }
}
"@
}
function Send-GameKey([IntPtr]$Handle,[int]$Key) {
    [void][GameWindowTest]::PostMessage($Handle,256,$Key,1)
    [void][GameWindowTest]::PostMessage($Handle,257,$Key,-1073741823)
    Start-Sleep -Milliseconds 400
}
function Read-GameBody([string]$Path) {
    $data=[IO.File]::ReadAllBytes($Path)
    $start=48+[BitConverter]::ToInt32($data,8)
    return [Convert]::ToBase64String($data,$start,($data.Length-$start))
}
$previous=$env:APPDATA
try {
    $env:APPDATA=$lab
    if ($Village -or $Families -or $Trades -or $Routes -or $Realms -or $Wars -or $Tech -or $Culture -or $River -or $Districts -or $Mills -or $Pioneers -or $Walls -or $Territory -or $Army -or $Strategy) {
        $labName=if ($Strategy) { 'estrategia' } elseif ($Army) { 'ejercito' } elseif ($Territory) { 'territorios' } elseif ($Walls) { 'murallas' } elseif ($Pioneers) { 'pioneros' } elseif ($Mills) { 'molinos' } elseif ($Districts) { 'barrios' } elseif ($River) { 'fluvial' } elseif ($Culture) { 'culturas' } elseif ($Tech) { 'tecnologia' } elseif ($Wars) { 'guerras' } elseif ($Realms) { 'reinos' } elseif ($Routes) { 'aldeas' } elseif ($Trades) { 'oficios' } elseif ($Families) { 'familia' } else { 'agro' }
        $fixture=Get-ChildItem -Path (Join-Path $root "build\lab\$labName-*\*\manual.sav") -File |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $fixture) { throw 'Ejecuta la prueba de escena antes de esta prueba.' }
        $title=(Get-Content -LiteralPath (Join-Path $root 'project.godot') -Encoding utf8 |
            Where-Object { $_ -like 'config/name=*' }).Split('"')[1]
        $dest=Join-Path $lab ("Godot\app_userdata\$title\partidas\"+$fixture.Directory.Name)
        New-Item -ItemType Directory -Path $dest -Force | Out-Null
        Copy-Item -LiteralPath $fixture.FullName -Destination $dest
        Write-Output "Perfil aislado con una copia de la aldea de prueba ($labName)."
    }
    foreach ($iteration in 1,2) {
        $window=[IntPtr]::Zero
        $game=Start-Process -FilePath $exe -WorkingDirectory $root -WindowStyle Hidden -ArgumentList @('--resolution','768x432','--position','-5200,-5200','--quit-after','9000') -PassThru
        try {
            Start-Sleep -Seconds $(if ($Territory -or $Walls -or $Pioneers -or $Mills -or $Districts -or $River -or $Culture) { 10 } else { 18 })
            $window=[GameWindowTest]::Find($game.Id)
            if ($game.HasExited -or $window -eq [IntPtr]::Zero) { throw 'No se pudo iniciar el juego.' }
            if ($iteration -eq 1 -and -not $Village -and -not $Families -and -not $Trades -and -not $Routes -and -not $Realms -and -not $Wars -and -not $Tech -and -not $Culture -and -not $River -and -not $Districts -and -not $Mills -and -not $Pioneers -and -not $Walls -and -not $Territory -and -not $Army -and -not $Strategy) {
                Send-GameKey $window 32
                Send-GameKey $window 116
                Start-Sleep -Seconds 1
            }
        } finally {
            if (-not $game.HasExited -and $window -ne [IntPtr]::Zero) {
                [void][GameWindowTest]::PostMessage($window,16,0,0)
                if (-not $game.WaitForExit(15000)) { throw 'Tiempo de cierre agotado.' }
            }
        }
        if ($game.ExitCode -ne 0) { throw 'El ejecutable devolvió un error.' }
        $manual=@(Get-ChildItem -LiteralPath $lab -Recurse -File -Filter manual.sav)
        $auto=@(Get-ChildItem -LiteralPath $lab -Recurse -File -Filter auto.sav)
        if ($manual.Count -ne 1 -or $auto.Count -ne 1) { throw 'Falta un guardado en el perfil de prueba.' }
        if ((Read-GameBody $manual[0].FullName) -cne (Read-GameBody $auto[0].FullName)) { throw 'El estado del mundo en pausa ha cambiado.' }
        Write-Output "Inicio $iteration y cierre normal de Windows. Estados manual y automático idénticos."
    }
    if (-not (Test-Path -LiteralPath (Join-Path $auto[0].DirectoryName 'auto.bak'))) { throw 'Falta el respaldo al reiniciar.' }
    Write-Output 'Reapertura en un segundo proceso, pausa, rotación y continuidad correctas.'
} finally {
    $env:APPDATA=$previous
}
