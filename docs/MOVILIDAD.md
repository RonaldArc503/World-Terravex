# Movilidad y grandes contingentes en C++

## Dos reinos de 4.000 habitantes con el selector en ×5

Con la cámara cerca, el avance efectivo medio pasó de **×2,89 a ×3,38** (17,0 % de variación). En los 60,0 segundos medidos se simularon 203,1 segundos del mundo. Para sostener ×5 hacen falta 300 segundos de simulación por minuto real. Los dos reinos terminaron los recorridos de las islas con sus 4.000 habitantes.

El tiempo entre fotogramas en el percentil 95 pasó de 27,57 a 29,08 ms. Superaron los 33,3 ms el 0,47 % de los fotogramas antes y el 1,94 % después. En ambas versiones, todos los fotogramas de este tramo quedaron por debajo de 50 ms. Se midieron 3.601 fotogramas de la versión anterior y 3.599 de la nueva en la vista cercana.

El avance durante el zoom pasó de ×2,52 a ×2,31 (-8,5 % de variación). El avance con la vista lejana pasó de ×2,27 a ×2,49 (9,3 % de variación). Son tramos de cinco segundos por recorrido, más sensibles a fluctuaciones que los dos tramos de 30 segundos de cámara cercana.

| Cámara y versión | Tiempo real (s) | FPS | p95 (ms) | p99 (ms) | Máx. (ms) | Sincronizar vista (ms) | Vistas/s | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 60,0 | 59,99 | 27,57 | 31,58 | 40,95 | 7,55 | 9,65 | ×2,89 |
| Cerca · Actual | 60,0 | 59,98 | 29,08 | 35,89 | 41,88 | 8,38 | 11,28 | ×3,38 |
| Zoom · Anterior | 10,0 | 60,08 | 33,88 | 39,59 | 46,32 | 11,34 | 8,40 | ×2,52 |
| Zoom · Actual | 10,0 | 59,68 | 38,00 | 48,93 | 54,92 | 14,85 | 7,78 | ×2,31 |
| Lejos · Anterior | 10,0 | 59,97 | 19,91 | 22,36 | 24,94 | 2,40 | 7,58 | ×2,27 |
| Lejos · Actual | 10,0 | 60,01 | 19,80 | 22,82 | 26,06 | 2,27 | 8,29 | ×2,49 |
| Desplazar en pausa · Anterior | 4,0 | 60,04 | 18,41 | 19,63 | 20,28 | 0,31 | 60,04 | ×0,00 |
| Desplazar en pausa · Actual | 4,0 | 60,02 | 18,86 | 19,54 | 20,79 | 0,39 | 60,02 | ×0,00 |

La velocidad del mundo se obtiene dividiendo los segundos publicados por la simulación entre los segundos reales. Los FPS cuentan los fotogramas dibujados, incluidos los interpolados. Las vistas por segundo cuentan las sincronizaciones de la escena. El p95 indica cuánto tardó como máximo el 95 % de los fotogramas. Los percentiles se calcularon sobre todos los fotogramas de cada tramo conjunto.

La sincronización media de la vista cercana pasó de 7,55 a 8,38 ms, con 11,28 actualizaciones por segundo frente a 9,65. Durante el zoom, la sincronización pasó de 11,34 a 14,85 ms. El p95 del fotograma durante el zoom pasó de 33,88 a 38,00 ms. Esta comparación mide el coste observado al jugar durante el mismo tiempo real. La versión que avanza más deprisa alcanza etapas posteriores de la partida.

### Recorridos de cámara cercana

| Recorrido | FPS | p95 (ms) | Sincronizar vista (ms) | Vistas/s | Avance (s) | Ritmo |
|---|---:|---:|---:|---:|---:|---:|
| Anterior 1 | 59,98 | 27,57 | 7,48 | 9,66 | 87,0 | ×2,90 |
| Anterior 2 | 60,00 | 27,57 | 7,63 | 9,63 | 86,7 | ×2,89 |
| Actual 1 | 59,95 | 28,86 | 8,39 | 11,16 | 100,5 | ×3,35 |
| Actual 2 | 60,00 | 29,25 | 8,38 | 11,40 | 102,6 | ×3,42 |

Como control adicional, se conservaron los dos recorridos de 60 segundos con la DLL final en la carpeta prolongada del ZIP. El ritmo de cerca fue ×3,49 y ×2,80. Una comprobación de diagnóstico exigía que ambas islas pacíficas hubieran reorganizado la guardia al terminar el recorrido, aunque la construcción de la sede depende del avance de cada aldea. Esa condición marcó ambos recorridos como fallidos aunque conservaron los 4.000 habitantes de cada reino. Se corrigió el diagnóstico y se repitió la comparación completa en el orden indicado. Los recorridos prolongados se excluyeron de las tablas comparativas.

### Batalla activa a ×5

Se restauró el ejemplo de estrategia, se desplegaron 1.000 refuerzos y se completaron los dos reinos combatientes hasta 4.000 habitantes cada uno, contando a sus soldados. Se mantuvo la población inicial de los demás reinos. El censo inicial del mundo fue de 8.068. Se enfocó el punto de combate a zoom 51, con 24 fotogramas iniciales en pausa y un segundo de calentamiento activo. Se midieron dos recorridos de 15 segundos por versión, invirtiendo el orden en la segunda pareja. Las cuatro imágenes iniciales del asedio coinciden byte por byte. Las bajas y heridas están en los JSON. El combate evoluciona mientras se mide, por lo que dos recorridos de igual duración real pueden terminar en turnos distintos.

| Versión | Tiempo real (s) | FPS | p95 (ms) | p99 (ms) | Vistas/s | Pico de formación | Avance (s) | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Anterior | 30,07 | 49,25 | 30,02 | 209,29 | 1,13 | 1020 | 9,60 | ×0,32 |
| Actual | 30,01 | 44,95 | 22,27 | 221,70 | 1,40 | 1020 | 12,00 | ×0,40 |

La variación del ritmo medio en batalla fue del 25,3 %. El planificador nativo procesó 382.012 registros de combatientes entre los dos controles del reloj. El recuento incluye al mismo soldado en varios turnos. El trabajo pendiente al final se sincronizó para comprobar el balance y el reloj, excluyendo ese cierre del ritmo publicado.

En el asedio, el p99 pasó de 209,29 a 221,70 ms. El peor fotograma pasó de 323,66 a 327,84 ms. Sincronizar la escena costó una media de 129,06 ms por vista, con una mediana de 9.098 llamadas de dibujo por fotograma. Este asedio sigue lejos de ×5 y aún presenta tirones. Es una prueba de estrés con 1.000 refuerzos, movilización de vecinos, huidas y bajas al mismo tiempo.

En la primera pareja, el ritmo pasó de ×0,38 a ×0,40. En la segunda, con el orden invertido, fue de ×0,26 en la versión anterior y ×0,40 en la nueva. Hay variación entre recorridos. La versión final publicó más estados del mundo y dibujó menos fotogramas por segundo en esta escena. Se registraron 34 fotogramas por encima de 50 ms en la anterior y 42 en la actual.

El perfil de diagnóstico previo a compartir la exploración registró 1.541.176 visitas a casillas en 36 pasos. En ese tramo la búsqueda local de recursos empleó 2.046.175 µs, unos 56,84 ms por paso. Las mediciones de ese perfil instrumentado se usaron para localizar el trabajo repetido. Las tablas se midieron por separado con el juego sin instrumentación interna.

### Control con 500 habitantes por reino

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 15,0 s | 59,94 | 34,84 | 41,17 | 48,88 | 15,32 | 68,1 s | ×4,53 |
| Cerca · Versión nueva | 15,0 s | 59,73 | 40,78 | 48,85 | 57,11 | 17,53 | 70,1 s | ×4,67 |

La ruta de estado contiguo se activa desde 768 residentes por aldea. Ambas pruebas comenzaron con 500 + 500. La anterior terminó con 712 + 717 y la nueva con 712 + 717. En este control no se activaron las llegadas en lote ni el registro militar nativo.

## Cambios en el juego

- **Llegadas.** Los trabajadores calculan la posición anterior, la altura de destino y el final del desplazamiento en las columnas de residentes. El hilo de simulación libera casillas y esquinas en el orden original. Para los trayectos compatibles, una llamada por lote prepara la siguiente casilla con los costes de los caminos, las pendientes modificadas y los puentes. En los dos recorridos completos de las islas, el juego procesó 1.973.611 llegadas y preparó 1.873.366 salidas en lotes nativos.
- **Navegación.** C++ identifica las regiones conectadas y prepara las cuadrículas globales y locales. Godot conserva A*, los pesos, las diagonales y los desempates. Se comprueban los dos extremos de cada ruta antes de reutilizarla.
- **Búsqueda de recursos.** Ante varias órdenes desde un mismo almacén, C++ comparte la exploración en anchura de los puntos de trabajo accesibles. El recorrido caduca al cambiar de turno o modificar la navegación. Cada aldeano vuelve a comprobar el rendimiento, la reserva y el coste desde su posición. Durante la prueba de asedio se construyeron 92 recorridos, incluido el calentamiento.
- **Guardia.** C++ calcula cupos, retiros, reclutas, rangos, especialidad y asignación de armas y armaduras. El juego aplica las diferencias y conserva el historial. En las islas pacíficas de la comparación final aún no se había llamado a la guardia. En paz, la guardia se organiza al disponer de una sede. La prueba de 2.994 soldados lo activa de forma explícita. Ante un cambio de población con el registro pendiente de actualizar se usa la secuencia original.
- **Combate.** Desde 160 participantes en frentes sin coalición, C++ organiza los dos bandos en una cuadrícula espacial y calcula objetivos, separación y vecinos que influyen en la moral. A partir de 513 combatientes puede distribuir los bloques entre un máximo de cuatro trabajadores. El movimiento, los impactos, la retirada y el azar se resuelven en el orden de combate. Los frentes con coalición mantienen su lógica anterior.

## Coste de operaciones aisladas

| Operación | GDScript (ms) | Con C++ (ms) | Reducción |
|---|---:|---:|---:|
| Identificar regiones | 59,373 | 0,485 | 99,2 % |
| Preparar la cuadrícula de A* | 6,235 | 1,225 | 80,4 % |
| Explorar los bordes accesibles, 12 recorridos | 71,287 | 4,257 | 94,0 % |
| Gestionar la guardia de 2.994 soldados, siete rondas | 151,124 | 48,360 | 68,0 % |
| Planificar 1.000 soldados, media de 24 turnos | 3,465 | 1,136 | 67,2 % |

Estas mediciones específicas se hicieron en Godot sin pantalla. La prueba de guardia suma seis rondas nativas y una ronda deliberada con el registro en actualización. La planificación incluye preparar los datos de los dos bandos. Las cifras de navegación corresponden a reconstruir las estructuras, que después se reutilizan.

## Comprobaciones

- 128.000 comparaciones de residentes con el cálculo de referencia. Se verificaron cambios de velocidad, pavimento, bloqueos, compactación, guardado y restauración. Se compararon además todos los bytes de 64 pronósticos de movimiento, incluidos 58 preparados en lote.
- 1.500 consultas de rutas frente a A*, 4.000 cambios de conectividad y comparación de pesos, obstáculos y ventanas locales.
- Tres series de 10 controles sobre el estado de los mundos de 8.000 y 1.000 habitantes, incluida una repetición de 3.000 pasos para el mundo grande. Otros 10 controles compararon las dos versiones de la simulación en los escenarios de refuerzos y valle durante 500 pasos por escenario.
- Nueve estados idénticos al simular el asedio combinado en los pasos 1, 3, 10, 20, 30, 45, 60, 75 y 90. Ambas versiones terminaron el paso 90 con 7.760 habitantes en el mapa y el mismo balance de recursos. Se verificaron además doce recorridos de exploración, su reutilización, la invalidación por cambio de altura u obstáculo y la liberación de reservas.
- 78.774 registros de combate en 80 pasos y 121 heridos. Coincidieron los estados de campaña cada 20 pasos y las decisiones individuales en los casos de empate, arqueros, retirada y posiciones compartidas. También se comprobaron el combate paralelo, las bajas, los bloqueos, los proyectiles y la activación de los efectos de sonido.
- 15 vistas y 51.521 instancias de multitud verificadas. Las cuatro capturas de la plaza inicial en pausa son idénticas byte por byte. Se conservaron el renderizado, el audio, el formato de guardado y el código principal. La prueba de pausa y recarga recuperó a los 8.000 habitantes.
- A lo largo de la fase se comprobaron crecimiento, familias, cultivos, reservas, IA, límite de población, continuidad de partidas, respuesta al terreno y destrucción con la Zar. Se verificó el arranque del ejecutable instalado y la carga de su DLL.

## Qué sigue costando tiempo

El asedio activa muchas más poses individuales que la plaza en paz. En el perfil de diagnóstico, más de 2.000 civiles estaban participando en la defensa. La formación agrupada admite soldados con equipo compatible. Quedan fuera los civiles que empuñan herramientas, huyen o se repliegan. Conviene probar si esas poses se pueden agrupar conservando el color, la herramienta, el impacto, el desplazamiento y las sombras de cada persona. Para aceptar ese cambio hay que comparar las poses en el mismo turno y vigilar el p99 además del ritmo efectivo.

## Condiciones y reproducción

Godot 4.6.3 estándar de 64 bits, Windows, Vulkan Forward+, NVIDIA GeForce RTX 2050. Ventana de 1.536 × 864, lienzo interno de 768 × 432, límite de 60 FPS, sincronización vertical desactivada, sombras y oclusión activadas. Se usó el controlador de audio Dummy, sin salida audible. Las mediciones se hicieron con exportaciones de lanzamiento del juego y una escena de prueba para recoger métricas, en perfiles aislados. Se comprobó la coincidencia de los archivos fuente y de la biblioteca nativa entre la prueba y la entrega nueva.

Se excluyeron los dos recorridos preliminares de referencia que se hicieron mientras estaba abierta otra partida. Para controlar la variación observada se midieron dos tramos de 30 segundos de cerca por versión, además del zoom y la vista lejana. El orden fue anterior, nueva, controles de 1.000 habitantes, nueva y anterior. El registro de las mediciones finales empieza en «ISLAS FINALES». El asedio también se midió en los dos órdenes. El archivo carga.log recoge los procesos de Godot y del juego observados al inicio de cada recorrido. Los resultados dependen del equipo y del estado de la partida.

Las escenas de prueba son tests/kingdom_load.tscn y tests/kingdom_battle.tscn. Para las islas se usó el mismo estado generado con tests/kingdom_fixture.gd en las dos versiones. El paquete de mediciones incluye los CSV por fotograma, las comparaciones de estado, capturas, sumas SHA-256 y los registros de prueba. Tras extraerlo, ejecutar Python 3 con resumen.py recalcula las tablas principales. La versión anterior del juego se conservó en build/CuencaDelAmbar_pre_movilidad.zip.

- Ejecutable de Windows SHA-256 `0d469fe71d24bb782ec6d02938a0df433f857fdeea5a3c681c7960d7693eb630`
- Extensión SHA-256 `99879b272578877088541471e7cace30ffdd063355f7b4dfcc35d0961c6b075c`
- ZIP SHA-256 `36b4b4fe62dfd171552d12eadd1514d73fd5515e2aeb9163337ad4d0a86ee747`
