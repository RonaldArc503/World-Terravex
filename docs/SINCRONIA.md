# Sincronización gráfica y decisiones compartidas en C++

## Resultado con 4.000 habitantes por reino

En dos recorridos de un minuto con la cámara cerca, el coste medio de sincronizar una vista bajó de **21,07 a 6,59 ms** (68,7 % menos). La simulación pasó de **×2,52 a ×3,79** con el selector a ×5, una mejora del 50,4 %. Se conservaron los 8.000 habitantes.

El p95 del tiempo entre fotogramas pasó de 41,36 a 26,87 ms. La proporción de fotogramas que superaron los 33,3 ms pasó del 13,83 % al 0,36 %. Hubo 18 fotogramas de más de 50 ms antes y 2 después. El p95 medido solo dentro de la sincronización gráfica pasó de 27,08 a 10,39 ms.

El mundo avanzó de media 227,5 segundos por minuto real. Sostener ×5 requeriría 300. La cámara y las animaciones siguen funcionando entre actualizaciones de la simulación, por lo que los FPS y el avance del mundo miden cosas distintas.

### Cada repetición con cámara cercana

| Prueba | FPS | p95 de fotograma (ms) | ms por vista | Vistas/s | Avance (s) | Ritmo |
|---|---:|---:|---:|---:|---:|---:|
| Anterior 1 | 59,87 | 43,70 | 22,80 | 7,35 | 132,3 | ×2,20 |
| Anterior 2 | 60,00 | 40,39 | 19,74 | 9,47 | 170,3 | ×2,84 |
| Actual 1 | 59,99 | 26,74 | 6,52 | 13,03 | 231,4 | ×3,86 |
| Actual 2 | 59,97 | 26,99 | 6,67 | 12,68 | 223,7 | ×3,73 |

### Resultados conjuntos por tramo

| Tramo | Tiempo (s) | FPS | p95 (ms) | p99 (ms) | Máx. (ms) | ms por vista | Vistas/s | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 120,0 | 59,93 | 41,36 | 46,70 | 60,87 | 21,07 | 8,41 | ×2,52 |
| Cerca · Actual | 120,0 | 59,98 | 26,87 | 29,58 | 57,62 | 6,59 | 12,85 | ×3,79 |
| Zoom · Anterior | 10,0 | 59,85 | 39,54 | 47,56 | 59,94 | 15,56 | 9,68 | ×2,90 |
| Zoom · Actual | 10,0 | 59,91 | 31,21 | 41,68 | 49,78 | 8,61 | 10,28 | ×3,09 |
| Lejos · Anterior | 10,0 | 60,00 | 19,40 | 21,69 | 23,55 | 2,02 | 11,36 | ×3,41 |
| Lejos · Actual | 10,0 | 60,08 | 25,84 | 30,21 | 34,25 | 2,23 | 10,88 | ×3,26 |
| Desplazar en pausa · Anterior | 4,0 | 59,99 | 17,94 | 18,86 | 19,33 | 0,28 | 59,99 | ×0,00 |
| Desplazar en pausa · Actual | 4,0 | 60,01 | 17,24 | 17,62 | 18,21 | 0,23 | 60,01 | ×0,00 |

La vista lejana mostró una regresión en los tramos de cinco segundos. El ritmo conjunto pasó de ×3,41 a ×3,26. Los dos recorridos nuevos dieron ×4,31 y ×2,22, por lo que no se puede atribuir el cambio exclusivamente a la distancia de cámara. El reclutamiento de guardias ocurre hacia el final del recorrido nuevo. El control anterior avanza menos turnos en el mismo minuto.

Los tiempos se calcularon con todos los fotogramas de las dos repeticiones por versión. El p95 y el p99 son los tiempos que no superó el 95 % y el 99 % de los fotogramas. La columna «ms por vista» divide el tiempo total en `_sync_visuals` por el número de sincronizaciones completas. El ritmo divide el tiempo simulado total por el tiempo real. Las pruebas breves de zoom y vista lejana son orientativas.

### Control con 500 habitantes iniciales por reino

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 15,0 s | 59,99 | 27,69 | 29,10 | 30,89 | 38,95 | 75,0 s | ×4,99 |
| Cerca · Versión nueva | 15,0 s | 60,00 | 27,24 | 28,38 | 29,99 | 43,08 | 75,0 s | ×4,99 |

En este control de 15 segundos por versión, las poblaciones finales fueron 714 + 719 y 714 + 719. Las aldeas pequeñas mantienen la preparación gráfica anterior. Las decisiones nativas pueden activarse ya desde 384 habitantes por aldea.

## Cambios que se midieron

- **Preparación gráfica.** `native/visible.hpp` lee las posiciones, orientaciones, celdas y estados de los habitantes almacenados por columnas. Conserva el orden de aparición de los sectores de 16 × 16 y el orden interno de cada grupo para que los vecinos se coloquen igual al compartir una celda. En esta ruta se evita reconstruir el índice en el trabajador y recorrer de nuevo los personajes desde el hilo de presentación. La marca de actividad junto al agua se calcula en la misma pasada.
- **Poses.** Las claves de los adultos sin carga ni oficio que comparten una pose incluyen la era, la apariencia, la actividad, el uniforme y el fotograma de animación. Se reutiliza el grupo de dibujo mientras siga vigente. Al quedar vacío se oculta y puede reactivarse. Las poses individuales conservan su actualización por turno. Los guardias de patrulla o que van a comer, beber o descansar pueden compartir el dibujo. Los que llevan equipo conservan una clave de pose propia. El entrenamiento, las heridas, el embarque y las formaciones de combate mantienen su tratamiento específico.
- **Destinos.** `native/sites.hpp` selecciona adónde pasear, comer o ir por agua. Usa la ocupación y las reservas vigentes del turno, el orden de desempate y el generador aleatorio de Godot.
- **Trabajos.** `native/jobs.hpp` forma listas ordenadas de obras, suministros, depósitos y cultivos. Los habitantes las comparten mientras no cambien las reservas, existencias, daños o turno que afectan a la decisión. Se siguen comprobando las rutas y confirmando las reservas en el orden de los habitantes. Las relaciones familiares, el control de las rutas y la aplicación de las órdenes siguen en GDScript.
- **Compatibilidad.** El formato de guardado, los recursos gráficos, los sombreadores y la configuración del proyecto se conservaron. Si las columnas están pendientes de reordenar, hay una formación activa o falta la extensión, se usa la ruta anterior de presentación.

En los dos recorridos completos de 8.000 habitantes, incluidos los tramos de zoom y pausa, se prepararon 3.248 lotes gráficos desde las columnas. Se calcularon 14.565 listas compartidas de trabajo y se consultaron 115.434 destinos de paseo, 481 de comida y 56.230 de agua en C++.

### Reclutamiento y regreso desde la vista lejana

En una ejecución preliminar, la formación de las guardias convirtió casi 6.000 habitantes en figuras individuales. Al volver a la vista cercana, Godot agotó los parámetros de sombreado por instancia. Se descartaron esas mediciones y se cambió la representación de las patrullas. Las figuras individuales se crean directamente con su material definitivo, evitando que se les asigne temporalmente el material de los edificios. Los guardias en tareas ordinarias pueden usar las predicciones de movimiento por columnas. La última acción del turno conserva la lógica de la guardia.

El ensayo específico de 6.000 guardias verificó los uniformes, las poses, el regreso tras alejar la cámara y el paso de un guardia herido a su figura individual. En las dos mediciones definitivas se comprobó el registro del motor, también durante la pausa final. Se mantuvo el tamaño original del búfer de sombreado.

## Controles de equivalencia

- Los 20 puntos de control de las pruebas corta y larga coincidieron con la versión anterior. Otros 10 puntos de control extendieron la comparación hasta 3.000 turnos con 8.000 habitantes y 1.200 turnos con 1.000 habitantes iniciales. Se comprobaron los datos serializados y las posiciones anterior y actual.
- Se compararon 128.000 estados individuales, 768 consultas de destino, 19 registros de trabajos y 5 situaciones adicionales de una colonia sin almacén ni granero. Se verificaron reservas simultáneas, disponibilidad de semillas, límites de cereal, importaciones y estado aleatorio.
- Coincidieron los 5.400 registros gráficos de la prueba de visibilidad y las 51.521 instancias de 15 vistas, incluidas poses, orden de dibujo, interpolación, selección y bajas en pausa. Las cuatro capturas iniciales del escenario de 8.000 habitantes son idénticas byte a byte.
- El guardado en pausa recuperó los 8.000 habitantes. También pasaron pruebas de movimiento, IA, límite de población, rutas, terreno, crecimiento, campaña, familias, agricultura y destrucción. La escena militar comprobó proyectiles, bloqueos, heridas, seguimiento y tregua. Los dos controles específicos de guardado familiar y agrícola se ejecutaron antes del ajuste de patrullas. La paridad de 3.000 turnos y la recuperación de 8.000 habitantes se repitieron después. Estos controles cubren los escenarios indicados.
- Se cotejaron 145 archivos entre el proyecto y la exportación de pruebas. Se verificó el contenido del ZIP y se arrancó la versión distribuible con la DLL instalada.

## Condiciones y reproducción

Godot 4.6.3 para Windows x86-64, Vulkan Forward+, NVIDIA GeForce RTX 2050, ventana de 1.536 × 864, resolución interna de 768 × 432, sombras y oclusión activas, límite de 60 FPS. Se usó la misma partida de dos islas aliadas, reloj de luz fijo, audio Dummy y autoguardado desactivado. Las dos versiones se midieron en esta sesión. Las partidas comenzaron en el mismo turno. La versión más rápida llega a fases posteriores de la partida durante el mismo tiempo de reloj, de modo que las dos versiones pueden afrontar cantidades de trabajo diferentes. La carga del equipo y otros escenarios, como batallas o guardados en curso, pueden cambiar los resultados.

La extensión se recompila con `tools/build_motion.ps1 -Godot <ejecutable> -Zig <zig>`. Se requieren los escenarios de `tests/kingdom_fixture.gd` en `build/lab/kingdom_load`. Los comandos siguientes sirven para comprobar la funcionalidad con el motor local. La medición de distribución usó copias de prueba con la escena de carga como entrada y exportación Windows en modo release.

~~~powershell
& $godot --headless --path . -s res://tests/native_sites.gd
& $godot --headless --path . -s res://tests/native_jobs.gd
& $godot --headless --path . -s res://tests/visible_residents.gd
& $godot --headless --path . -s res://tests/resident_state.gd
& $godot --path . --resolution 1536x864 --audio-driver Dummy -s res://tests/crowd_parity.gd
& $godot --path . --resolution 1536x864 --audio-driver Dummy res://tests/kingdom_load.tscn -- res://build/lab/kingdom_load 4000 ensayo 60 image native ai crowd state shared
~~~

El archivo `build/lab/sincronia/mediciones_sincronia.zip` contiene las capturas, las seis series por fotograma, los registros, el ensayo extendido y las sumas de verificación. Al extraerlo, `metricas.py` calcula los resultados individuales y `resumen.py` los resultados conjuntos.
