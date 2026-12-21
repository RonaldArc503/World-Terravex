# El primer asentamiento

Este informe describe los dos refugios iniciales. Consulta [Construcción y agricultura](AGRICULTURA.md) para seguir la expansión posterior del grupo.

En una partida normal el valle comienza con seis adultos. El observador puede seguir a cada persona y explorar el entorno sin dirigir al grupo. La tecla **B** devuelve la cámara al campamento. Las teclas **1–6** siguen a sus integrantes. El panel de **F4** y la ficha de cada edificio permiten comprobar cómo se distribuye el trabajo.

## De la parcela al refugio

El grupo busca dos huellas libres de 2 × 2 metros, con desnivel limitado, entrada transitable y suministros cercanos. Antes de aceptar las parcelas comprueba cómo quedarían conectados los accesos después de construir. Elige también una zona baja de la orilla y un punto compartido para los alimentos. Si el generador no encuentra una combinación apta tras ampliar la búsqueda, conserva el valle sin asentamiento.

Las parcelas se señalan con cuerdas y estacas. Las siguientes etapas necesitan materiales entregados en la obra y trabajo presencial. El tiempo de la tabla es el trabajo directo de una persona a velocidad normal. Hay que sumar viajes, extracción y atención de necesidades.

| Resultado | Madera consumida | Piedra consumida | Trabajo |
|---|---:|---:|---:|
| Cimientos | 0 | 3 | 3,2 s |
| Armazón | 5 | 0 | 4,0 s |
| Paredes | 4 | 0 | 4,6 s |
| Cubierta y entrega | 5 | 0 | 5,2 s |
| **Total por refugio** | **14** | **3** | **17 s** |

El trabajador reserva el recurso, se desplaza hasta una celda contigua, recolecta y se encamina al destino con la carga visible. El saldo de la obra aumenta al descargar. La siguiente etapa queda disponible cuando hay existencias suficientes. Solo un constructor trabaja a la vez en cada refugio. Las dos obras pueden avanzar a la vez. El excedente permanece en la obra. La cubierta de paja es una representación visual y por ahora se paga con madera.

## Necesidades e intervención

Cada persona tiene un nombre, una edad inicial, un ritmo de marcha y niveles propios de hambre, sed y energía. Una carga en tránsito tiene prioridad. Entre tareas se evalúan el agua, las raciones y el descanso. El grupo prioriza una reserva mínima de fruta, intenta construir y después repone la despensa. Los frutales se conservan como fuentes de alimento. La recolección respeta las unidades reservadas para animales y personas.

La sed se atiende junto al río. Mientras se construye, los adultos pueden descansar al aire libre. Cada refugio terminado se asigna a tres personas. El indicador sobre el techo señala cuántas están descansando dentro. Los trayectos recorridos desgastan el suelo. Se mantienen abiertos los pasos utilizados para evitar que una semilla bloquee la vuelta.

El observador tiene una bolsa independiente. Si retira una roca o tala un árbol que un trabajador había elegido, este abandona la reserva y vuelve a decidir. Si se agota la piedra accesible, la obra se detiene. En esta versión no se comparten los recursos de la bolsa ni se reasignan excedentes de otra obra.

Esta fase no incluye muerte por privación, envejecimiento, familias, nuevas generaciones, construcción de más edificios ni nuevos oficios. La fase posterior de [persistencia](PARTIDAS.md) conserva las tareas, materiales y obras en curso. Los habitantes pueden coincidir en una misma posición. La capacidad de carga equivale al rendimiento de un árbol o una roca por viaje, o a tres frutas como máximo. La IA trabaja con los recursos alcanzables de su entorno cercano.

## Validación en Godot 4.6.3

Se probaron tres semillas durante 240 segundos simulados cada una, con 120 animales y seis habitantes. Se midieron las entregas de fruta, madera y piedra. Los contadores de materiales se comprobaron en cada actualización frente a las cargas de los seis adultos y las entregas en destino. Los tiempos son desde el inicio de cada partida a velocidad normal.

| Semilla | Refugio 1 listo | Refugio 2 listo | Entregas totales | Comidas | Bebidas | Descansos |
|---|---:|---:|---:|---:|---:|---:|
| 31415 | 35,0 s | 56,1 s | 28 | 25 | 26 | 12 |
| 31416 | 33,2 s | 69,8 s | 19 | 23 | 24 | 12 |
| 414 | 30,3 s | 60,7 s | 23 | 26 | 27 | 12 |

[Pruebas de los habitantes y la escasez](pruebas/aldea/fundadores.txt). En la segunda semilla se retiró un árbol que ya tenía un leñador asignado. El trabajador abandonó el objetivo y la construcción continuó. En otra partida se extrajeron todos los depósitos antes de empezar. La bolsa del observador contenía 4831 unidades de piedra y ninguna obra superó la fase de parcela durante 70 segundos simulados.

[Pruebas de interfaz](pruebas/aldea/escena.txt). Se verificaron el seguimiento por clic y teclado, el regreso al campamento, la selección de un edificio, el cambio de panel, la pausa, el estado visual de las dos construcciones y el reinicio de la partida. También se repitieron las [pruebas anteriores del terreno](pruebas/aldea/regresion.txt) y las [pruebas aisladas del ecosistema](pruebas/aldea/ecologia.txt).

[Cadencia con el límite de 60 FPS](pruebas/aldea/cadencia.txt). El proyecto en Godot con dos mil animales y seis humanos procesó 4501 cuadros durante 75,01 s con giro y zoom. La media fue de 60,01 FPS, el p99 de 16,81 ms y el máximo de 18,07 ms. Ambos refugios se completaron. Estas cifras corresponden a un grupo de seis adultos, con la carga adicional de fauna indicada.

[Selección de parcelas](pruebas/aldea/parcelas.txt). Las 25 semillas probadas produjeron dos parcelas, una toma de agua y seis puntos de partida. El seguimiento completo del ciclo de necesidades y construcción se realizó en las tres semillas de la tabla.

[Ejecutable de Windows](pruebas/aldea/bench-120.json) con los seis adultos y 120 animales, 768 × 432 internos, RTX 2050 de 4 GB e i5-12450H. Se midieron sesenta segundos después de dos de calentamiento, sin límite de FPS y con giro y zoom. Hubo 37 384 cuadros, 623,04 FPS de media, p99 de 3,00 ms y máximo de 9,86 ms. Se terminaron ambos refugios. La [telemetría](pruebas/aldea/hardware-120.csv) incluye el arranque. CPU media del proceso del 11,53 %, máximo de RAM residente de 728,9 MiB, uso medio global de la GPU del 85,11 %, máximo de VRAM global de 579 MiB y temperatura máxima de GPU de 67 °C. No se obtuvo temperatura de CPU. El juego normal conserva el límite de 60 FPS.

## Repetir las pruebas

Desde PowerShell en la raíz del proyecto, con el motor y las plantillas locales instalados. Las pruebas gráficas guardan capturas en `docs/pruebas/aldea/` y el script de telemetría actualiza los JSON y CSV de ese directorio.

```powershell
$godot = "$HOME\Desktop\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe"
& $godot --headless --path . --script res://tests/plots.gd | Out-String
& $godot --headless --path . --script res://tests/founders.gd | Out-String
& $godot --path . --script res://tests/camp_scene.gd | Out-String
& $godot --path . --script res://tests/cadence.gd -- --count=2000 --seconds=75 | Out-String
& .\tests\medir.ps1 -Seconds 60 -Counts 120
```
