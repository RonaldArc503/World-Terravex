# Validación de la primera escena

Informe histórico de la fase visual. La versión actual añade árboles vivos, recursos y rutas. Consulta la [medición del ecosistema](ECOSISTEMA.md) para los resultados actuales.

Equipo de prueba con Windows, i5-12450H de 12 hilos, 32 GB de RAM instalada y GeForce RTX 2050 de 4096 MiB. Godot 4.6.3, Vulkan Forward+, semilla 31415, 5598 árboles, 768 × 432 internos, ventana de 1536 × 864. Cámara en giro y zoom, día, 2 s de calentamiento previos a las mediciones de tiempos por cuadro.

## Juego limitado a 60 FPS

Se ejecutó el proyecto con el binario estándar de Godot y 2000 animales. En 20,005 s se procesaron 1201 cuadros, una media de **60,03 FPS**. El p95 fue 16,696 ms, el p99 fue 16,777 ms y el máximo fue 17,117 ms. Ningún cuadro tardó más de 20 ms. El límite produce pequeñas fluctuaciones alrededor de 16,67 ms. [Registro de cadencia](pruebas/cadencia.txt).

## Ejecutable de Windows sin límite ni VSync

Se midió el tiempo real entre llamadas consecutivas a la actualización del juego. Las tasas indican capacidad de procesamiento de la escena. La frecuencia física de la pantalla y la latencia de presentación se miden por separado.

| Animales | Cuadros en 20 s | FPS medios | p95 cuadro | p99 cuadro | Máximo | Cuadros >16,67 ms | p95 de simulación por tick |
|---|---:|---:|---:|---:|---:|---:|---:|
| [120](pruebas/bench-120.json) | 13 834 | 691,64 | 1,78 ms | 2,05 ms | 10,82 ms | 0 | 0,50 ms |
| [2000](pruebas/bench-2000.json) | 8620 | 430,99 | 2,91 ms | 8,63 ms | 12,12 ms | 0 | 7,14 ms |

La generación tardó 1,15 y 1,18 s respectivamente, fuera del intervalo medido. El p95 indica el tiempo dentro del cual se completó el 95 % de las muestras. El movimiento se calcula a 10 Hz y se interpola en cada cuadro. El p95 de 7,14 ms por tick de 2000 animales justifica perfilar las consultas de altura y escalonar el trabajo antes de añadir decisiones complejas. Próxima comparación propuesta con caché de alturas, consultas por sector y reparto de agentes en grupos.

## Telemetría de las dos pruebas sin límite

| Animales | CPU media del proceso | RAM máxima residente | GPU media global | VRAM máxima global | Vídeo informado por Godot al final | Temperatura máxima GPU |
|---|---:|---:|---:|---:|---:|---:|
| [120](pruebas/hardware-120.csv) | 7,82 % | 532 MiB | 83,06 % | 490 MiB | 61,53 MiB | 60 °C |
| [2000](pruebas/hardware-2000.csv) | 9,17 % | 494,9 MiB | 65,89 % | 489 MiB | 61,67 MiB | 61 °C |

Muestras cada 0,6–0,8 s desde el arranque, incluida la generación. CPU normalizada por los procesadores lógicos. NVIDIA-SMI mide la GPU completa, incluido el escritorio y otras aplicaciones. El contador de vídeo del motor cubre sus propias asignaciones contabilizadas. Windows denegó acceso a las zonas térmicas por WMI y no había proveedor LibreHardwareMonitor. No se obtuvo temperatura de CPU. Se mantienen los permisos y la configuración originales.

Las mediciones son cortas, con desplazamiento sencillo. Queda por comprobar carga térmica prolongada, varios mapas activos, IA social, economía, navegación con obstáculos y persistencia. Los resultados no permiten extrapolar la capacidad para 2000 habitantes completos.

## Repetir desde la carpeta del proyecto

En PowerShell con la ubicación local de Godot y las plantillas 4.6.3 ya instaladas, ejecutar los comandos siguientes. El script de medición actualiza los JSON y CSV en `pruebas/eco/` para la versión actual. La exportación se puede repetir también desde el preset Windows del editor.

```powershell
$godot = "$HOME\Desktop\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe"
& $godot --headless --path . --script res://tests/check.gd | Out-String
& $godot --path . --script res://tests/cadence.gd -- --count=2000 | Out-String
New-Item -ItemType Directory -Force build | Out-Null
& $godot --headless --path . --export-release Windows | Out-String
& .\tests\medir.ps1
```

[Pruebas funcionales](pruebas/check.txt) con cero errores en tres semillas. Se verificaron descenso y anchura del río, desniveles, repetibilidad, altura y permanencia de los agentes en tierra durante 200 ticks por semilla. También se probaron pausa, seguimiento, ocultamiento, noche, regreso al centro, regeneración y panel de ayuda mediante eventos programados. Las imágenes de día, noche y panorámica se capturaron en el ejecutable exportado.
