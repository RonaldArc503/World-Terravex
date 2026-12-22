param(
  [ValidateSet('antes','despues')][string]$Phase='despues',
  [string]$Before='16.4.6',
  [string]$After='16.4.7'
)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$lab=Join-Path $root ('build/lab/'+$After.Replace('.',''))
$version=if ($Phase -eq 'antes'){$Before}else{$After}
$bin=Join-Path $root "build/CuencaDelAmbar_fase$version.exe"
$profileRoot=Join-Path $lab ([guid]::NewGuid().ToString('N'))
$oldAppData=$env:APPDATA
try {
  foreach ($mode in 'frentes','mil'){
    $env:APPDATA=Join-Path $profileRoot "$Phase-$mode"
    New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
    $args2=@('--resolution','1536x864','--position','-5200,-5200','--','--benchmark=10')
    if ($mode -eq 'mil'){$args2+='--benchmark-legion=1000'}else{$args2+='--benchmark-strategy=5'}
    $p=Start-Process -FilePath $bin -ArgumentList $args2 -WindowStyle Hidden -PassThru
    $prev=0; $clock=[Diagnostics.Stopwatch]::StartNew();$time=0
    $sample=while(!$p.HasExited -and $clock.Elapsed.TotalSeconds -lt 240){
       Start-Sleep -Milliseconds 650
       $gpu=(nvidia-smi --query-gpu=temperature.gpu,utilization.gpu --format=csv,noheader,nounits) -split ','
       $p.Refresh()
       if(!$p.HasExited){
         $s=$clock.Elapsed.TotalSeconds
         [pscustomobject]@{seg=[math]::Round($s,2);cpu=[math]::Round(100*($p.CPU-$prev)/(($s-$time)*[Environment]::ProcessorCount),1);ramMiB=[int]($p.WorkingSet64/1MB);gpu=[int]$gpu[1];temp=[int]$gpu[0]}
         $prev=$p.CPU;$time=$s
       }
    }
    if (!$p.HasExited) { throw "Tiempo agotado en $mode" }
    if ($p.ExitCode -ne 0) { throw "Error en $mode, código $($p.ExitCode)" }
    $sample | Export-Csv "$lab/$Phase-$mode.csv"
    $json=Get-ChildItem $env:APPDATA -Recurse -Filter bench-60.json | Select-Object -First 1
    if(!$json){throw "sin datos de $mode"}
    Copy-Item -LiteralPath $json.FullName -Destination "$lab/$Phase-$mode.json"
    $data=Get-Content -Raw $json.FullName | ConvertFrom-Json
    $window=$sample | Where-Object { $_.seg -ge $sample[-1].seg-10 }
    [pscustomobject]@{
      fase=$version
      prueba=$mode
      fps=$data.fps
      p95_ms=$data.p95_ms
      pasos_s=$data.ticks_per_second
      combatientes=$data.combatants
      cpu=[math]::Round(($window | Measure-Object cpu -Average).Average,1)
      gpu=[math]::Round(($window | Measure-Object gpu -Average).Average,1)
      ramMiB=($window | Measure-Object ramMiB -Maximum).Maximum
      grados=($window | Measure-Object temp -Maximum).Maximum
    }
  }
} finally {
  $env:APPDATA=$oldAppData
}
