# Estado contiguo de los aldeanos en C++

Con dos reinos aliados de **4.000 habitantes cada uno**, la cámara cercana y el selector a ×5, el mundo avanzó **175,7 segundos en 60,0 segundos reales**. La velocidad efectiva pasó de ×2,13 a **×2,93** (37,3 % de mejora en esta comparación). Para alcanzar ×5, el mundo tendría que avanzar 300 segundos por minuto.

La pantalla presentó 59,98 FPS de media. La simulación entregó 9,77 actualizaciones completas de la vista por segundo, frente a 7,11 antes. La cámara y las animaciones pueden seguir dibujándose entre dos actualizaciones de los habitantes. Esta diferencia explica por qué se sigue percibiendo lentitud aun con 60 FPS.

## Medición de la versión de Windows

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 60,0 s | 60,00 | 35,90 | 39,81 | 43,36 | 7,11 | 128,0 s | ×2,13 |
| Cerca · Estado contiguo | 60,0 s | 59,98 | 38,27 | 41,36 | 52,77 | 9,77 | 175,7 s | ×2,93 |
| Zoom · Anterior | 5,0 s | 59,84 | 37,42 | 44,62 | 55,69 | 6,58 | 9,9 s | ×1,97 |
| Zoom · Estado contiguo | 5,0 s | 59,95 | 36,27 | 42,80 | 54,50 | 10,19 | 15,3 s | ×3,06 |
| Lejos · Anterior | 5,0 s | 60,02 | 20,57 | 22,22 | 23,68 | 7,98 | 12,0 s | ×2,39 |
| Lejos · Estado contiguo | 5,0 s | 60,00 | 18,86 | 20,34 | 22,32 | 9,77 | 14,7 s | ×2,93 |
| Desplazar en pausa · Anterior | 2,0 s | 60,00 | 17,10 | 17,16 | 17,34 | 60,00 | 0,0 s | ×0,00 |
| Desplazar en pausa · Estado contiguo | 2,0 s | 60,00 | 16,96 | 17,17 | 17,18 | 60,00 | 0,0 s | ×0,00 |

El ritmo se calcula con el tiempo de juego que avanzó el reloj dividido por el tiempo real. Los percentiles p95 y p99 indican el tiempo que tardó como máximo el 95 % y el 99 % de los fotogramas. Los tramos cortos de zoom y vista lejana sirven como orientación. Ambas pruebas comenzaron y terminaron con 4.000 habitantes por reino.

| Coste en la cámara cercana | Versión anterior | Estado contiguo |
|---|---:|---:|
| Sincronización por vista completa | 16,78 ms | 17,30 ms |
| Espera entre vistas en promedio | 140,55 ms | 102,39 ms |
| Fotogramas de más de 33,3 ms | 8,89 % | 11,64 % |
| Fotogramas de más de 50 ms | 0,00 % | 0,03 % |

La vista se actualiza con más frecuencia y su coste individual subió de 16,78 a 17,30 ms. El p95 de los fotogramas cercanos también subió de 35,90 a 38,27 ms. Por tanto, la mejora del reloj de simulación todavía deja tirones visibles. Conviene medir por separado el coste de preparar las poses, subirlas a la GPU y entregar el turno siguiente antes de cambiar el dibujo.

### Segundos de juego por cada diez segundos reales con cámara cercana

| Versión | 0–10 | 10–20 | 20–30 | 30–40 | 40–50 | 50–60 |
|---|---:|---:|---:|---:|---:|---:|
| Anterior | 23,9 | 22,2 | 20,7 | 21,6 | 20,7 | 18,9 |
| Estado contiguo | 36,2 | 30,6 | 29,7 | 25,5 | 24,6 | 29,1 |

### Control con 500 habitantes iniciales por reino

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 15,0 s | 60,03 | 26,76 | 28,09 | 30,56 | 49,57 | 74,9 s | ×4,99 |
| Cerca · Estado contiguo | 15,0 s | 59,96 | 27,51 | 28,75 | 30,40 | 39,93 | 75,2 s | ×5,00 |

La población terminó en 714 + 719 antes y en 714 + 719 con esta versión. En este recorrido los dos pueblos se mantuvieron por debajo de las 768 personas necesarias para activar el almacenamiento por columnas. Así se comprueba también la ruta de las aldeas pequeñas.

## Organización del estado

- Cada aldea grande tiene su propio bloque de datos en `simulation/resident_page.gd`. Las columnas de posición actual y anterior usan la precisión de los vectores de Godot. El progreso de marcha, el hambre, la sed, la energía, el tiempo restante y el índice de predicción conservan 64 bits. Las propiedades de los personajes leen y escriben estos mismos datos entre turnos.
- `native/residents.hpp` recorre las columnas desde la GDExtension. Mantiene por separado los datos de órdenes, edad, calendario, destino y servicio. El censo reúne en una pasada los eventos familiares, las reservas de destino, los transportistas, las recuperaciones y los entrenamientos.
- Los trabajadores procesan bloques independientes de hasta 1.024 personas. La cola conserva el orden de los habitantes para reservar casillas, completar llegadas o resolver tareas que compiten por recursos. Ante una puerta cerrada o un obstáculo, se revierte el desplazamiento y se conserva el consumo del turno.
- Las bajas y los traslados se compactan en conjunto. El índice local puede cambiar y la identidad histórica permanece estable. Se conservan los itinerarios de los supervivientes. El terreno editado, un cráter o un cambio en la velocidad de un camino invalidan las predicciones afectadas.
- La búsqueda de vecinos visibles y el dibujo por lotes leen directamente las dos columnas de posición durante la sincronización. Los personajes que cambian de aldea y las aldeas pequeñas conservan el acceso por personaje.
- Godot gestiona la memoria de los arreglos y C++ la toma durante la llamada. Los vínculos familiares, inventarios, rutas de longitud variable y decisiones que modifican recursos compartidos siguen en GDScript. El formato de guardado sigue siendo el mismo. La ruta sin extensión permanece disponible.

En el recorrido completo con 8.000 habitantes, se registraron 4.132 turnos de aldea con columnas activas, 4.132 censos, 9.237.118 pasos intermedios y 2.861.006 esperas procesadas por C++. Se programaron hasta 4 trabajadores por lote. La cifra de pasos intermedios excluye reservas y llegadas.

## Controles de equivalencia

- `tests/resident_state.gd` comparó 128.000 estados individuales con la ejecución sin extensión en 16 pasos. Se comprobaron identidad, posición, consumo, tareas, ocupación, cambios de terreno, bloqueo de reservas, sustitución de un habitante, recarga y cambio de almacenamiento.
- Los 20 puntos de control de las dos reproducciones deterministas coincidieron con las referencias previas. Las pruebas largas llegaron a 680 pasos en ambos tamaños de partida.
- La captura inicial cercana coincidió byte a byte entre versiones. En 11 vistas se verificaron 39.463 instancias de personajes, incluidas poses, cambios de oficio y edad, desplazamiento entre islas y una baja durante la pausa. La prueba de cámara comprueba la proyección y el estado al navegar.
- La prueba de pausa y guardado recuperó los 8.000 habitantes. También pasaron las pruebas de límite de población, movimiento, IA, rutas, crecimiento, familias, agricultura, campaña, combate, terreno y destrucción. Son controles de escenarios concretos y no cubren todas las partidas posibles.

## Condiciones y reproducción

Se compararon dos exportaciones de prueba de Godot 4.6.3 para Windows x86-64, Vulkan Forward+, GeForce RTX 2050, ventana de 1.536 × 864, resolución interna de 768 × 432, límite de 60 FPS, sombras y oclusión activas. Se usó audio Dummy con autoguardado desactivado y dos islas aliadas. Los tiempos pueden variar con guerras, sonido, guardado y carga del equipo. Se verificaron 142 archivos entre la exportación del ensayo y el proyecto, así como el arranque del ejecutable distribuible con su DLL.

Para recompilar la extensión se puede usar `tools/build_motion.ps1 -Godot <ejecutable> -Zig <zig>`. Para repetir los controles en el proyecto se necesitan la DLL de Windows y los dos escenarios de `tests/kingdom_fixture.gd` en `build/lab/kingdom_load`. Las referencias se incluyen en `build/lab/residentes/mediciones_estado.zip`, junto con las capturas, los registros, los tiempos por fotograma, el cálculo de métricas y las sumas de verificación. El siguiente ejemplo presupone los registros de referencia en `build/lab/residentes` y la ruta al motor en `$godot`.

~~~powershell
& $godot --headless --path . -s res://tests/resident_state.gd
& $godot --headless --path . -s res://tests/native_parity.gd -- res://build/lab/kingdom_load res://build/lab/residentes/multitud_parity_short.log
& $godot --headless --path . -s res://tests/native_parity.gd -- res://build/lab/kingdom_load res://build/lab/residentes/multitud_parity_long.log long
& $godot --path . --resolution 1536x864 --audio-driver Dummy -s res://tests/crowd_parity.gd
& $godot --path . --resolution 1536x864 --audio-driver Dummy res://tests/kingdom_load.tscn -- res://build/lab/kingdom_load 4000 ensayo 60 image native ai crowd state
~~~

El último comando ejecuta el escenario en el motor local. Para comparar tiempos de distribución se exporta una copia de prueba con la escena de carga como escena principal, como en esta medición.
