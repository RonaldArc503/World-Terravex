# Fase 16.2 · Ejército permanente y defensa civil

## Ver una invasión

1. Abre **Partida → Batalla de arqueros**. Al reanudar a ×1, observa cómo se preparan los arcos. La flecha conserva su trayectoria aunque se mueva el objetivo. Un destello rojo indica daño, las chispas señalan una parada o un bloqueo.
2. En **Aldea → Habitantes**, selecciona Ámbar para ver a los vecinos que huyen o se defienden. Los rótulos **A salvo** aparecen sobre los refugios ocupados.
3. En **Reinos → Ejército**, elige una aldea. La lista agrupa las guarniciones de su corona. Pulsa una ficha para seguir a esa persona. **Parte de guerra** muestra la marcha, las treguas y el último desenlace. Las rutas siguen siendo opcionales.

![Ejército de Sauceda](pruebas/ejercito/ejercito.png)

[Segunda página](pruebas/ejercito/segunda.png) · [Seguir al soldado](pruebas/ejercito/seguimiento.png) · [Refugios de Ámbar](pruebas/ejercito/refugios.png) · [Tregua](pruebas/ejercito/tregua.png)

## Por qué se quitaban la armadura

Antes, el patio elegía adultos para entrenar y la campaña los reclutaba de forma temporal. Al terminar la práctica, la batalla o el regreso, se devolvían las armas y se liberaba la reserva de tarea. El siguiente turno de trabajo volvía a consultar los oficios civiles.

Ahora cada habitante conserva su aprendizaje civil. El servicio militar registra su unidad, corona, rango, experiencia, moral, salud, desgaste y puesto. La actividad, la reserva de una misión y el estado de combate se actualizan aparte. Comer, beber, descansar, cambiar de puesto o terminar una campaña conserva el equipo. El retiro ordinario se registra desde los 63 años, una vez libre de misiones.

- Cada aldea con casa comunal puede mantener hasta 12 efectivos. El reclutamiento ordinario empieza con 12 habitantes y reserva seis adultos para el trabajo civil. Una amenaza puede adelantar la movilización. Marchan entre tres y seis soldados, con una reserva en origen. Se conserva el límite regional de una campaña simultánea.
- Los arsenales registran cada arma y armadura por identificador. Una armadura incluye casco, coraza y escudo. Los arqueros mantienen el escudo guardado mientras usan el arco. El taller y las tecnologías existentes siguen limitando la dotación. Las mejoras se entregan al volver. El mantenimiento restaura la condición del equipo y las bajas descuentan las piezas perdidas.
- En paz se alternan las rondas de frontera, los caminos, los puentes, la custodia del líder, las entradas, el granero y el patio. Las patrullas cercanas pueden ahuyentar lobos que estén cazando. Se conserva el comportamiento de la fauna, que caza animales.
- La práctica proporciona hasta 21 puntos. El servicio distingue reclutas, soldados, veteranos, oficiales y generales. Los ascensos requieren 6, 22, 48 y 110 puntos. El atacante gana experiencia incluso si el rival bloquea el golpe.

| Unidad | Función |
| --- | --- |
| Espadachín | Mayor daño de contacto con espada. |
| Arquero | Mantiene distancia y puede disparar desde torres de una puerta reforzada. |
| Lancero | Estocadas con mayor alcance. |
| Escudero | Atrae ataques y tiene más posibilidades de bloquear con escudo. |
| Caballero | Veterano con espada que acorta distancias y golpea con más fuerza. |
| Guardia | Resiste mejor los golpes y cubre las rondas locales. |
| Comandante | Se sitúa algo más atrás y aporta hasta nueve puntos de moral cerca de su grupo. |
| General | Aporta hasta quince puntos de moral en su entorno. |

## Civiles y territorio

Durante la invasión se busca la columna hostil en la aldea atacada cada tres pasos. Los civiles expuestos a doce celdas o menos interrumpen su actividad, liberan reservas de trabajo y conservan las cargas. El puerto suspende nuevas salidas. Las tripulaciones ya embarcadas y las obras navales en curso mantienen sus tareas específicas.

Los menores eligen primero. La familia, la distancia, la dirección de huida y el peligro junto a la puerta influyen en el refugio. Cada plaza se reserva desde la salida. Un refugio inicial terminado admite dos personas, una vivienda tres y la casa comunal cinco. Las puertas intactas fuera de asedio añaden dos plazas por nivel a la casa comunal. Si falta espacio o hay peligro, se puede buscar un edificio del mismo reino o de un aliado conectado por camino. El regreso es gradual y conserva la residencia original.

Hasta cinco adultos pueden defenderse temporalmente según el peligro para su familia, la energía, la salud y su predisposición individual. Las categorías de herramienta que poseen determinan la animación de hoz, azadón, pala, hacha, pico o martillo. Pala y azadón son variantes visuales de transporte y agricultura. Sin ellas se recurre a un palo o una piedra. Esta defensa es más débil y mantiene el oficio.

Los atacantes priorizan combatientes y pueden herir a vecinos expuestos cuando no encuentran defensores al alcance. Un refugio ocupado protege a sus residentes. Los menores, las personas gestantes y sus parejas, los civiles que transportan recursos y quienes ya alcanzaron su límite de edad conservan al menos un punto de salud. Los demás adultos pueden morir por los impactos. Al cerrar la batalla se registran las bajas, los bienes y la sucesión.

La campaña consume raciones, interrumpe trabajos y aumenta el descontento, que puede retrasar investigaciones y favorecer la independencia. La moral tiene en cuenta salud, cansancio, experiencia, equipo, lealtad, número de efectivos, mandos cercanos, bajas y territorio. Se distingue entre zona propia, aliada, hostil, disputada y neutral. Las tropas pueden replegarse y reagruparse. La ocupación de paso conserva el color territorial. Una conquista cambia la corona mediante las reglas de la [fase 16.1](TERRITORIOS.md).

## Golpes, proyectiles y sonido

![Flecha en vuelo y reacción al daño](pruebas/ejercito/vuelo.png)

La simulación resuelve la preparación, el contacto y la recuperación de cada golpe. Hay cortes laterales y verticales, estocadas, retrocesos, esquivas, [bloqueos](pruebas/ejercito/bloqueo.png), [impactos](pruebas/ejercito/impacto.png) y caídas. Cada combate tiene una ventana de 200 pasos que incluye formación y retirada.

El arquero coloca la flecha, tensa, apunta, suelta y recupera la postura. Al soltarla se fija el destino y se comprueban el relieve, los obstáculos y el rastrillo. La trayectoria dura entre tres y seis pasos, de 0,3 a 0,6 segundos a ×1. El daño se decide al llegar. Al cesar las hostilidades se limpian los objetivos y proyectiles pendientes.

Los efectos de primer plano se omiten en la vista panorámica. Godot genera diez sonidos breves para arcos, vuelo, golpes, metal, escudo, armadura, pasos y reacciones. Se reutilizan ocho reproductores y se limita la repetición de cada sonido. Las pruebas verifican los eventos de reproducción. La mezcla queda pendiente de valoración auditiva.

## Pruebas en Godot 4.6.3

- [Reglas del ejército](pruebas/ejercito/army.txt). Se observaron 13 vecinos resguardados, seis menores en evacuación, dos defensores con palos, heridas civiles, repliegue y siete ascensos. Casos controlados comprueban la prioridad de los defensores, la elección de una aldea aliada, ocho variantes de defensa civil, la intercepción por puerta, ascensos, mantenimiento y rechazo de estados inválidos.
- [Escena militar](pruebas/ejercito/army_scene.txt) y [regresión de batalla](pruebas/ejercito/battle_scene.txt). Se registraron 21 pasos con flecha, 26 con chispas de bloqueo o parada y 32 impactos con daño sobre nueve personas. El menú, las páginas, el seguimiento, la pausa y el cambio de zoom conservaron el resultado de la simulación de control.
- [Persistencia](PARTIDAS.md). [Once ejemplos anteriores](pruebas/ejercito/mill_saves.txt) conservaron datos y balance durante 180 pasos. [Campaña](pruebas/ejercito/war_save.txt) cubre independencia, movilización, marcha, batalla, regreso y conquista con 640 pasos por copia. El [ejecutable de Windows](pruebas/ejercito/reinicio.txt) abrió una copia con flecha en vuelo dos veces en un perfil aislado. El guardado manual y el automático coincidieron.
- [Equipo y tecnología](pruebas/ejercito/tech_save.txt), [fortificaciones](pruebas/ejercito/fort_rules.txt) y [territorios](pruebas/ejercito/territories.txt) cubren fabricación, pérdidas, defensas y cambio de corona.
- Las pruebas de [asedio](pruebas/ejercito/fort_scene.txt), [tecnología](pruebas/ejercito/tech_scene.txt) y [guerra](pruebas/ejercito/war_scene.txt) recorren el menú y comprueban la apertura del rastrillo, la retirada de los caídos y el cambio de control después de la batalla.
- Una colonia de prueba tenía un campo maduro y carecía de sitio para el granero. Las colonias con dos construcciones y ocho años pueden guardar hasta doce unidades en casa antes de tener granero. La [prueba de Ribera](pruebas/ejercito/cosecha.txt) registró nueve unidades cosechadas y conservó el balance tras 640 pasos.

### Tres valles de 192 m tras 160 años

| Semilla | Aldeas | Habitantes | Trueques | Mudanzas | Guerras | Independencias | Conquistas |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [31415](pruebas/ejercito/valle-31415.txt) | 2 | 62 | 8 | 5 | 0 | 0 | 0 |
| [31416](pruebas/ejercito/valle-31416.txt) | 3 | 76 | 17 | 3 | 1 | 1 | 0 |
| [8765](pruebas/ejercito/valle-8765.txt) | 4 | 126 | 10 | 15 | 4 | 1 | 0 |

Las tres ejecuciones finalizaron sin errores. El caso de conquista se verificó por separado en la prueba de campaña.

## Rendimiento en Windows

El ejecutable de Windows recorrió **Batalla de arqueros** con cámara en movimiento, 4 aldeas, 60 animales y un pico de **13 participantes visibles**. Se usó una NVIDIA GeForce RTX 2050 con Forward+, ventana de 1536 × 864, resolución interna de 768 × 432 y sincronización vertical desactivada.

Cada pasada incluye 2 segundos de calentamiento en pausa y 16 segundos medidos. Las tres primeras columnas numéricas corresponden exclusivamente al combate. Las tres últimas cubren los 16 segundos completos, incluido el regreso. La columna de flechas cuenta fotogramas con al menos una flecha visible sobre el total de fotogramas en combate.

| Velocidad | FPS combate | p99 combate (ms) | Flechas | FPS globales | Máx. (ms) | Más de 16,67 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [×1](pruebas/ejercito/bench-31415-x1.json) | 359,4 | 6,21 | 737 / 5288 | 367,2 | 21,23 | 8 / 5876 |
| [×2](pruebas/ejercito/bench-31415-x2.json) | 337,9 | 7,35 | 336 / 2482 | 376,9 | 33,24 | 17 / 6031 |
| [×3](pruebas/ejercito/bench-31415-x3.json) | 312,9 | 7,79 | 216 / 1535 | 362,4 | 33,83 | 24 / 5799 |
| [×4](pruebas/ejercito/bench-31415-x4.json) | 268,9 | 10,28 | 148 / 988 | 328,6 | 33,17 | 33 / 5259 |
| [×5](pruebas/ejercito/bench-31415-x5.json) | 272,3 | 9,94 | 120 / 802 | 314,4 | 36,13 | 40 / 5031 |

En las cinco pasadas, Ámbar resiste a Sauceda · 27/68 · 1 baja. Hubo fotogramas por encima de 16,67 ms en todas las velocidades. Son mediciones de esta escena y este equipo. La fluidez de una batalla de mayor tamaño puede variar.

Las muestras de hardware cubren la vida del proceso, incluida la carga. Cada par indica **media / máximo**. La CPU y la RAM corresponden al proceso. La utilización de GPU y la VRAM corresponden al equipo completo. La última columna registra la memoria gráfica declarada por Godot al cierre. TZ01 es una zona térmica ACPI. La temperatura individual de los núcleos de CPU quedó sin medir.

| Velocidad | CPU (%) | RAM (MiB) | GPU (%) | VRAM (MiB) | GPU (°C) | TZ01 (°C) | Motor (MiB) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [×1](pruebas/ejercito/hardware-31415-x1.csv) | 9,7 / 11,7 | 660,5 / 688,4 | 55,6 / 86,0 | 629,1 / 642,0 | 51,3 / 55,0 | 54,5 / 57,1 | 98,0 |
| [×2](pruebas/ejercito/hardware-31415-x2.csv) | 9,7 / 11,3 | 602,1 / 640,7 | 55,8 / 84,0 | 623,9 / 641,0 | 55,4 / 57,0 | 70,3 / 74,1 | 100,5 |
| [×3](pruebas/ejercito/hardware-31415-x3.csv) | 9,6 / 11,3 | 608,2 / 646,1 | 56,1 / 94,0 | 623,8 / 641,0 | 57,0 / 59,0 | 75,7 / 77,1 | 102,5 |
| [×4](pruebas/ejercito/hardware-31415-x4.csv) | 9,4 / 11,2 | 608,1 / 653,4 | 50,6 / 93,0 | 623,8 / 641,0 | 57,7 / 59,0 | 77,0 / 77,1 | 104,9 |
| [×5](pruebas/ejercito/hardware-31415-x5.csv) | 9,5 / 11,4 | 607,8 / 653,6 | 50,3 / 85,0 | 621,3 / 641,0 | 58,4 / 60,0 | 76,5 / 77,1 | 106,1 |

## Repetir las pruebas

Ejecuta desde la raíz con Godot estándar en el PATH. La prueba de escena genera las capturas y la partida de laboratorio que utiliza el reinicio. Las dos pruebas de Windows requieren el ejecutable exportado en `build`. La medición utiliza los contadores de Windows y `nvidia-smi`.

```powershell
New-Item -ItemType Directory -Path build/lab -Force | Out-Null
godot --headless --path . --script res://tests/army.gd
godot --headless --path . --script res://tests/war_save.gd
godot --headless --path . --script res://tests/tech_save.gd
godot --headless --path . --script res://tests/mill_saves.gd
foreach ($seed in 31415,31416,8765) {
    godot --headless --path . --script res://tests/communities.gd -- --size=192 --years=160 --seed=$seed
}
godot --path . --resolution 1280x720 --script res://tests/army_scene.gd
.\tests\restart.ps1 -Army
foreach ($rate in 1..5) {
    .\tests\medir_geografia.ps1 -Army $rate -Seconds 16 -Seeds @(31415)
}
```
