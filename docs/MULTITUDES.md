# Cuenca del Ámbar · Sincronización de multitudes y movimiento individual

## Dos reinos de 4.000 humanos con ×5 seleccionado

Con la cámara cerca, la simulación avanzó **127,7 segundos en 60,0 segundos reales**. La velocidad efectiva pasó de ×1,90 a **×2,13**, una ganancia del 12,1 %. Los dos reinos conservaron sus 4.000 habitantes. Queda distancia hasta los 300 segundos simulados que corresponderían a un minuto a ×5.

La sincronización de la vista pasó de 27,87 a **17,70 ms** por actualización, una reducción del 36,5 %. Los fotogramas que duraron más de 50 ms pasaron del 2,66 % al 0,03 %.

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 60,0 s | 59,42 | 46,66 | 54,10 | 60,94 | 6,33 | 113,9 s | ×1,90 |
| Cerca · Multitudes en C++ | 60,0 s | 60,00 | 36,70 | 40,40 | 51,65 | 7,10 | 127,7 s | ×2,13 |
| Zoom · Anterior | 5,0 s | 57,97 | 51,44 | 62,67 | 75,05 | 5,60 | 8,4 s | ×1,68 |
| Zoom · Multitudes en C++ | 5,0 s | 59,45 | 38,17 | 47,19 | 56,60 | 6,94 | 10,5 s | ×2,08 |
| Lejos · Anterior | 5,0 s | 59,98 | 19,08 | 21,35 | 22,22 | 7,20 | 10,8 s | ×2,16 |
| Lejos · Multitudes en C++ | 5,0 s | 60,02 | 20,24 | 21,76 | 23,30 | 8,18 | 12,3 s | ×2,45 |
| Desplazar en pausa · Anterior | 2,0 s | 60,00 | 17,20 | 17,41 | 17,52 | 60,00 | 0,0 s | ×0,00 |
| Desplazar en pausa · Multitudes en C++ | 2,0 s | 60,01 | 16,97 | 17,25 | 17,63 | 60,01 | 0,0 s | ×0,00 |

Los FPS incluyen los fotogramas en que la cámara y las animaciones continúan mientras la simulación calcula el siguiente estado. «Vistas/s» cuenta las llamadas completas a `_sync_visuals`. El ritmo divide el tiempo simulado por el tiempo real. p95 y p99 expresan el tiempo máximo del 95 % y del 99 % de los fotogramas más rápidos, respectivamente. Los tramos cortos de zoom y vista lejana son orientativos.

### Coste medio por actualización completa en milisegundos

| Cámara | Versión anterior | Multitudes en C++ |
|---|---:|---:|
| Cerca | 27,87 | 17,70 |
| Zoom | 27,74 | 16,04 |
| Lejos | 2,10 | 3,12 |

La vista lejana renovó el estado con más frecuencia, aunque el coste medio de cada actualización subió de 2,10 a 3,12 ms. En ese encuadre el juego ya ocultaba las figuras individuales. El cuello de botella principal sigue siendo avanzar el mundo. Cerca de la plaza se publicaron 7,10 estados por segundo y el motor interpoló el movimiento entre ellos.

### Avance del mundo en cada intervalo de 10 segundos de cámara cercana

| Segundos simulados | 0–10 | 10–20 | 20–30 | 30–40 | 40–50 | 50–60 |
|---|---:|---:|---:|---:|---:|---:|
| Anterior | 22,4 | 20,4 | 18,3 | 18,0 | 18,3 | 16,5 |
| Multitudes en C++ | 24,2 | 22,5 | 20,4 | 21,0 | 20,4 | 19,2 |

### Control con 500 personas iniciales por reino

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 15,0 s | 59,99 | 26,67 | 27,60 | 29,50 | 49,60 | 75,0 s | ×4,99 |
| Cerca · Multitudes en C++ | 15,0 s | 59,99 | 26,75 | 27,76 | 31,06 | 50,13 | 75,0 s | ×4,99 |

Población final del control anterior, 714 + 719. Población final del control actual, 714 + 719. El crecimiento sigue activo. Ningún grupo del control alcanzó el umbral de 768 candidatos para el nuevo cálculo gráfico, por lo que se usó la ruta anterior de dibujo. Sí se activó la predicción de trabajos en C++.

## Cambios comprobados

- Los trabajadores preparan coordenadas, edades, dirección y estado de cada civil en bloques de hasta 800 personas. C++ calcula el encuadre, los desplazamientos de los vecinos que comparten casilla, la orientación, la escala, la fase de respiración y la continuidad del movimiento. Un segundo paso agrupa los datos de cada textura para `MultiMesh`. Godot sigue creando y actualizando las texturas y los nodos en el hilo principal.
- Las idas al pozo y al comedor pueden compartir las poses de marcha. Se mantienen las animaciones de destino. Se conservan las figuras individuales y la representación específica de las formaciones militares. La ruta anterior sigue disponible para grupos pequeños, formaciones activas y equipos sin los métodos nativos.
- La extensión amplía las predicciones a tareas de campo, construcción, recolección, descanso y caminatas infantiles. Calcula el hambre, la sed, el gasto de energía y la altura según el trayecto. En los mapas editados, varios trabajadores pueden aplicar muestras interiores de tramos ya reservados. El hilo de simulación conserva el orden de las reservas, llegadas y decisiones. Las muestras que dependen de una altura procedural se resuelven en el hilo de simulación.
- En el recorrido de 8.000 personas hubo 773 envíos de grupos al cálculo nativo, que procesó 1.978.336 instancias acumuladas. Se aplicaron 6.735.338 pasos interiores en paralelo. De 1.299.907 tramos previstos, 81.483 correspondieron a trabajos y descanso. 3.406 fueron de menores de 13 años. Estas cifras contabilizan actividad a lo largo del recorrido, con repeticiones por habitante.

## Pruebas de equivalencia

- 11 vistas y 39.463 instancias comparadas. Se contrastaron las texturas, el orden de los identificadores, los 16 canales de transformación y animación y los puntos de selección interpolados. Se usó una tolerancia de 0,00003 para los números de punto flotante. Los casos incluyen zoom, giro, saltos de dos y tres turnos, cambio de isla, vecinos reunidos, consumo de alimentos, bebida y una baja en pausa.
- Las capturas iniciales de la cámara cercana coincidieron byte a byte. Se cotejaron 140 archivos de la compilación de prueba con el proyecto. Se conservaron los recursos artísticos, materiales, sombreadores, reglas de guardado y configuración de resolución.
- La comprobación de 112 combinaciones de edad y tarea cubrió 912 pasos y un cambio de edad. Los 20 controles de estado serializado y posiciones coincidieron hasta el paso 680. También pasaron las pruebas de pausa y recarga con 8.000 habitantes, cambios en caminos y terreno, límite de población, decisiones de IA, campañas, cámara y daño de la Zar.
- Se corrigió el registro de capturas de los mapas sin aldea. En la prueba que asigna edades y oficios artificialmente se avanzó el turno de las aldeas para que ambas versiones refrescasen las poses. Los controles de pausa usan el mismo turno sin cambios de edad.

## Condiciones y reproducción

Se usó Godot 4.6.3 para Windows x86-64, Vulkan Forward+ y una GeForce RTX 2050. La ventana de 1.536 × 864 mantuvo la resolución interna de 768 × 432, el límite de 60 FPS, sombras y oclusión del juego. Se utilizó audio Dummy y se desactivó el autoguardado para medir dos reinos aliados en islas. Una partida con guerra activa, sonido o guardado simultáneo puede dar resultados distintos.

La referencia corresponde al ejecutable de medición de la fase de IA anterior. Ambas pruebas usaron los mismos estados iniciales y la escena `tests/kingdom_load.gd` en una copia exportada en modo de producción. La prueba principal consta de una pasada por versión con la misma instancia externa del editor. Hubo un ensayo preliminar con otra partida abierta y una implementación intermedia. Sus datos se conservan aparte y quedan fuera de la comparación principal. Se verificó el arranque del ejecutable normal y la carga de su DLL por separado.

Para generar los escenarios, ejecutar `tests/kingdom_fixture.gd` una vez y reutilizar sus archivos en ambas versiones. Mantener `amber_motion.dll` junto al ejecutable de Windows. Los siguientes comandos comprueban el proyecto fuente usando la ruta local de Godot en `$godot`.

~~~powershell
& $godot --headless --path . -s res://tests/stride.gd
& $godot --headless --path . -s res://tests/native_motion.gd
& $godot --headless --path . -s res://tests/native_parity.gd -- res://build/lab/kingdom_load res://build/lab/native_qa/baseline.log
& $godot --headless --path . -s res://tests/native_parity.gd -- res://build/lab/kingdom_load res://build/lab/ia/long_replay.log long
& $godot --path . --resolution 1536x864 --audio-driver Dummy -s res://tests/crowd_parity.gd
& $godot --path . --resolution 1536x864 --audio-driver Dummy res://tests/kingdom_load.tscn -- res://build/lab/kingdom_load 4000 ensayo 60 image native ai crowd
~~~

Los tiempos por fotograma, capturas, registros de prueba y sumas de verificación de los binarios se encuentran en `build/lab/multitud/mediciones_multitudes.zip`.
