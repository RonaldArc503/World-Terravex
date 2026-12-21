# Ecosistema del valle

Este informe corresponde a la fase del ecosistema. Para observar el valle sin humanos, usa `--wild`. Consulta también el [informe de la fase de asentamiento](ASENTAMIENTO.md).

## Ciclo vital y recursos

Se simulan siete especies arbóreas. Pinos y abetos crecen más despacio y dan más madera por metro. Manzanos, perales y ciruelos producen frutos. Arces y abedules aportan madera y semillas silvestres. Las semillas durante los primeros cuatro segundos se representan mediante una plántula pequeña. A mitad del tiempo de maduración, los brotes pasan a árboles jóvenes. La maduración tarda entre 38 y 71 segundos de simulación según especie y humedad. Es una escala acelerada de prototipo. Las copas crecen con la edad y su sombra de contacto cambia de tamaño.

Cada frutal adulto mantiene un máximo de cinco unidades. Tras la primera producción repone una cada doce segundos hasta alcanzar ese límite. Los árboles adultos intentan dispersar semillas cerca de su posición. La humedad, la ocupación, la pendiente y la densidad local condicionan la germinación. La muerte natural entre 520 y 960 segundos libera la parcela y retira la fruta restante. La madera solo entra en la bolsa al talar. Las rocas sueltas tienen reservas finitas y los cantiles estructurales se conservan.

La bolsa pertenece al observador de esta escena. La cosecha de manzanas repone semillas para siembra manual. La flora menor se mantiene decorativa. La desaparición de un árbol libera el obstáculo y retira la instancia visual. El espacio del lote se reutiliza y una roca extraída solo obliga a reconstruir las piedras de su zona. El terreno sigue siendo una superficie tridimensional continua.

## Navegación

La rejilla interna usa intervalos de un metro. La altura y la pendiente dan el coste de cada celda seca. Se descartan las orillas peligrosas y las pendientes que superan el límite. Los caminos se calculan con A* en ventanas locales superpuestas de hasta 42 × 42 metros. El movimiento diagonal exige ambos pasos laterales libres. Se actualizan las regiones conectadas al cerrar o abrir una celda. Cada animal comprueba el siguiente tramo antes de avanzar y protege el espacio que recorre para evitar que nazca un árbol sobre él.

Los animales exploran, descansan y buscan alimento cuando su hambre alcanza el 53 %. Buscan frutos dentro de las zonas vecinas, comprueban una ruta hasta un punto adyacente y reservan una unidad hasta comer o desistir. La recolección manual respeta esas reservas. Al seguir un animal se muestran su estado, el hambre, la energía y la ruta. Las copas que ocultan al animal se recortan localmente.

Los dos tipos de fauna se alimentan de fruta en esta fase. No se simula depredación, hambre letal ni colisión entre animales. Una región sin alimento accesible puede mantener a un individuo hambriento. Los senderos permanentes por tránsito, las estaciones y el transporte de recursos por trabajadores siguen pendientes.

## Pruebas funcionales

- [Tres semillas](pruebas/eco/ecologia.txt). Se verificaron cosecha, tala y extracción sin duplicados, reservas de alimento, siembra, crecimiento, muerte, rutas bloqueadas, cambio de objetivo, descanso y conservación de los recursos. Se revisaron 120 posiciones por cada uno de los 1150 ticks en las semillas 31415, 31416 y 414.
- [Prueba de 1800 segundos simulados](pruebas/eco/largo.txt). Se ejecutaron 18 000 ticks de 120 animales sin renderizar. De 6254 árboles iniciales se pasó a 6034, tras 15 100 nacimientos y 15 320 muertes. Se contabilizaron 5150 comidas y 611 cambios de plan. De 25 990 consultas locales de ruta, 46 no encontraron camino dentro de la ventana. La prueba evalúa el equilibrio de la simulación. No cubre 30 minutos de temperatura ni consumo real del ejecutable.
- [Interacciones en Godot](pruebas/eco/escena.txt). Eventos de ratón y teclado programados en la escena, con verificación de los cambios en los lotes de árboles, la bolsa y las fichas. Las capturas muestran el mismo ejemplar desde la [siembra](pruebas/eco/semilla.png) hasta su [primer fruto](pruebas/eco/adulto.png).

## Rendimiento

Con el límite normal de 60 FPS, el [ensayo con 5000 animales](pruebas/eco/cadencia.txt) en el proyecto de Godot dio **60,03 FPS** durante 20,007 s. Se midieron 1201 cuadros, p99 de 16,84 ms y máximo de 17,12 ms. También pasaron las [pruebas anteriores de terreno, controles y generación](pruebas/eco/check.txt).

Se midió el ejecutable de Windows x64 en un i5-12450H, NVIDIA RTX 2050 de 4 GB y 32 GB de RAM. Godot 4.6.3 estándar con Forward+, resolución interna de 768 × 432 y ventana de 1536 × 864. La cámara gira y cambia de zoom. Cada prueba de tiempo entre cuadros dura veinte segundos tras dos de calentamiento. Se desactivaron VSync y el límite de FPS para medir el margen de procesamiento. La simulación corre a velocidad normal.

| Animales | Media sin límite | p99 por cuadro | Máximo | Cuadros sobre 16,67 ms | p95 por grupo |
|---|---:|---:|---:|---:|---:|
| [120](pruebas/eco/bench-120.json) | 656,27 FPS | 2,80 ms | 4,46 ms | 0 / 13 126 | 0,94 ms |
| [2000](pruebas/eco/bench-2000.json) | 316,61 FPS | 5,98 ms | 9,57 ms | 0 / 6333 | 2,60 ms |
| [5000](pruebas/eco/bench-5000.json) | 153,20 FPS | 11,29 ms | 17,64 ms | 2 / 3066 | 5,23 ms |

El p99 corresponde al tiempo que no superó el 99 % de las muestras. Los animales se dividen en cinco grupos deterministas. Se actualiza un grupo cada 20 ms y cada animal recibe diez actualizaciones por segundo. El indicador de grupo mide una fracción del trabajo del tick. El prototipo anterior registraba el tick completo, así que no se deben comparar las dos columnas directamente.

| Animales | CPU media del proceso | RAM residente máxima | Uso medio GPU | VRAM global máxima | Temperatura máxima GPU |
|---|---:|---:|---:|---:|---:|
| [120](pruebas/eco/hardware-120.csv) | 9,99 % | 592 MiB | 80,14 % | 519 MiB | 61 °C |
| [2000](pruebas/eco/hardware-2000.csv) | 9,17 % | 536,1 MiB | 48,86 % | 519 MiB | 60 °C |
| [5000](pruebas/eco/hardware-5000.csv) | 8,71 % | 538 MiB | 33,81 % | 519 MiB | 57 °C |

El muestreo de hardware incluye la carga inicial. CPU normalizada por todos los procesadores lógicos. GPU y VRAM se refieren a la tarjeta completa. No se dispone de temperatura de CPU. La generación inicial tardó entre 1,31 y 1,35 segundos. Estas pruebas representan agentes con hambre, energía y rutas locales. La IA de habitantes y la economía aún están fuera del ensayo. Los resultados tampoco garantizan el mismo margen con la simulación acelerada a ×4.

## Repetir en PowerShell

Desde la raíz del proyecto, con el ejecutable ya exportado y el motor en su ruta de este equipo, se pueden reproducir las pruebas. El último comando se ha actualizado para medir también a los fundadores y guardar los datos en `docs/pruebas/aldea/`.

```powershell
$godot = "$HOME\Desktop\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe"
& $godot --headless --path . --script res://tests/check.gd | Out-String
& $godot --headless --path . --script res://tests/ecology.gd | Out-String
& $godot --headless --path . --script res://tests/eco_profile.gd -- 120 18000 | Out-String
& $godot --path . --script res://tests/eco_scene.gd -- --wild | Out-String
& $godot --path . --script res://tests/cadence.gd -- --count=5000 | Out-String
& .\tests\medir.ps1
```
