# Cuenca del Ámbar · IA y gestión de aldeanos en C++

En una partida de **4.000 humanos por reino** con ×5 seleccionado, la versión con IA nativa avanzó **108,3 segundos de juego en 60 segundos reales** con la cámara cerca. La anterior avanzó 90,9 segundos. La mejora del ritmo fue del **19,1 %**. El resultado de ×1,80 aún queda por debajo de ×5.

La pantalla promedió 59,21 FPS. El estado visible del mundo se renovó 6,02 veces por segundo. Los fotogramas que repiten el estado anterior cuentan para los FPS. Por eso la animación de la población puede seguir viéndose entrecortada.

## Medición en Windows

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 60,0 s | 59,58 | 47,14 | 51,28 | 59,52 | 5,05 | 90,9 s | ×1,51 |
| Cerca · IA en C++ | 60,0 s | 59,21 | 48,15 | 55,01 | 77,81 | 6,02 | 108,3 s | ×1,80 |
| Zoom · Anterior | 5,0 s | 58,81 | 47,92 | 61,27 | 74,73 | 4,98 | 7,5 s | ×1,50 |
| Zoom · IA en C++ | 5,0 s | 57,66 | 52,08 | 67,07 | 79,30 | 5,39 | 8,1 s | ×1,62 |
| Lejos · Anterior | 5,0 s | 60,00 | 18,54 | 20,47 | 21,36 | 5,78 | 8,7 s | ×1,73 |
| Lejos · IA en C++ | 5,0 s | 60,00 | 18,37 | 19,79 | 23,55 | 6,58 | 9,9 s | ×1,97 |
| Desplazar en pausa · Anterior | 2,0 s | 60,00 | 17,22 | 17,74 | 19,41 | 60,00 | 0,0 s | ×0,00 |
| Desplazar en pausa · IA en C++ | 2,0 s | 60,01 | 16,88 | 16,92 | 17,08 | 60,01 | 0,0 s | ×0,00 |

**Lectura de la tabla.** El ritmo divide tiempo simulado entre tiempo real. El p95 indica cuánto tardó, como máximo, el 95 % de los fotogramas. Las vistas por segundo cuentan las llamadas a `_sync_visuals`. El valor de ×5 se mantuvo durante los tramos activos. Las pausas detuvieron el reloj.

Con la cámara cerca, los fotogramas de más de 50 ms pasaron del 2,01 % al 3,55 %. La sincronización de una vista costó 29,52 ms de media, frente a 28,77 ms en la versión anterior. El p95 durante el zoom subió de 47,92 a 52,08 ms. La mejora comprobada está en el avance de la simulación. Persisten pausas breves al renovar la vista y hacer zoom.

### Segundos simulados por cada diez segundos de cámara cercana

| Versión | 0–10 | 10–20 | 20–30 | 30–40 | 40–50 | 50–60 |
|---|---:|---:|---:|---:|---:|---:|
| Anterior | 17,4 | 16,8 | 14,7 | 13,5 | 13,8 | 14,7 |
| IA en C++ | 21,0 | 19,2 | 17,4 | 17,1 | 17,4 | 16,2 |

### Control con 500 humanos iniciales por reino

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 15,0 s | 60,00 | 27,16 | 28,51 | 31,39 | 45,87 | 74,9 s | ×4,99 |
| Cerca · IA en C++ | 15,0 s | 59,99 | 27,78 | 30,04 | 31,73 | 45,14 | 75,0 s | ×4,99 |

La población creció hasta 714 y 719 en ambos recorridos de control. Los recorridos de 8.000 mantuvieron los 4.000 por reino y el balance de recursos hasta el final.

## Qué se trasladó a la extensión

- `native/decision.hpp` calcula las prioridades de necesidades, carga, compromisos militares, descanso, infancia, producción, construcción, abastecimiento, oficios y ocio. Cada decisión se toma con las reservas disponibles en ese momento.
- `native/population.hpp` agrupa destinos, transportistas, entrenamiento, gestaciones y turnos de recuperación. También suma entregas y pedidos pendientes para cada obra y la despensa. Las asignaciones, entregas y cancelaciones invalidan el recuento antes de la siguiente consulta.
- Los trabajadores del calendario preparan por separado los datos de residentes en reinos grandes. El hilo de simulación reúne los resultados en el orden original. El cálculo paralelo de trayectos también cubre las salidas a beber y comer.
- El motor sigue aplicando las reservas, rutas, interacciones familiares, construcción y cambios del mundo en GDScript. Esto mantiene la secuencia de decisiones y del generador aleatorio. Se conserva la ruta de referencia para cuando la extensión o el censo no estén disponibles.

Durante el recorrido completo de 8.000 habitantes, los dos reinos registraron 51.578 decisiones, 2.544 censos y 3.358 recuentos de suministros en C++. Se calcularon 1.013.158 tramos de movimiento, incluidos 182.512 para necesidades. Hubo 2.544 lotes paralelos de 2.544, con hasta cuatro tareas por lote.

## Condiciones y comprobaciones

- Godot 4.6.3 para Windows x86-64, exportación de producción, Vulkan Forward+, GeForce RTX 2050, ventana de 1.536 × 864 y vista interna de 768 × 432. Tope de 60 FPS, sombras y oclusión activadas. Audio de prueba con controlador Dummy.
- Dos reinos insulares aliados con datos generados por `tests/kingdom_fixture.gd`. La cámara parte de la plaza y el mundo se carga desde los mismos ficheros. La referencia es la compilación inmediatamente anterior, que ya incluía el movimiento en C++. Se hizo una pasada por versión y tamaño. El equipo puede variar con la carga. Los tramos cortos de cinco segundos son orientativos. No hubo una guerra de 8.000 personas ni autoguardado en la medición.
- El ejecutable de medición incluye la escena de control `tests/kingdom_load.gd`. Se cotejaron 138 archivos de código, configuración y extensión con los del proyecto. El ejecutable normal se abrió por separado y se comprobó que Windows cargó la misma DLL.
- La captura inicial de ambas versiones fue idéntica byte a byte. Se verificaron sin cambios 162 archivos de representación, mundo, persistencia y audio. La captura comprueba un instante concreto.
- Las 61 comparaciones de decisiones coincidieron. Las 20 comprobaciones de partida compararon el estado serializado y las posiciones anteriores y actuales hasta el paso 680. Se repitió el recorrido largo con el mismo resultado.
- Se probaron las reservas y su cancelación, calendario paralelo, objetivos fuera del distrito, caminos y terreno, herramientas, agricultura, límite de población, campañas en dos frentes, pausas, recuperación de 8.000 habitantes y daño de la Zar.
- El ensayo familiar anterior no alcanzaba una llegada ni un fallecimiento dentro de sus 18.000 pasos. Se usaron partidas independientes para poner a un fundador en vísperas de los 84 años y disponer de una cama y comida para admitir a un nuevo vecino. Las siete situaciones comprueban 180 pasos tras la recarga. Las pruebas preparan las condiciones de esos dos eventos sin acelerar el envejecimiento del juego.

## Repetir la comparación

Compilar la extensión con `tools/build_motion.ps1 -Godot <ejecutable> -Zig <zig>`. Para comparar versiones, generar los dos escenarios una sola vez con `tests/kingdom_fixture.gd`. Conservar las líneas CHECK de la versión de referencia y pasar su registro a la versión nueva. El modo largo atraviesa los grupos de viajes a beber y comer.

~~~powershell
& $godot --headless --path . -s res://tests/ai_decisions.gd
& $godot --headless --path . -s res://tests/ai_population.gd
& $godot --headless --path . -s res://tests/native_parity.gd -- res://build/lab/kingdom_load res://build/lab/native_qa/baseline.log
& $godot --headless --path . -s res://tests/native_parity.gd -- res://build/lab/kingdom_load res://build/lab/native/long_extension.log long
& $godot --path . --resolution 1536x864 --audio-driver Dummy res://tests/kingdom_load.tscn -- res://build/lab/kingdom_load 4000 ensayo 60 image native ai
~~~

El último comando permite comprobar el escenario en el editor. Para reproducir las medidas de producción hay que exportar una copia con la escena de control como entrada y ejecutar el mismo escenario con el binario exportado. Los registros y las capturas están en `build/lab/ia/mediciones_ia.zip`. El juego de Windows se distribuye con `CuencaDelAmbar.exe` y `amber_motion.dll` en la misma carpeta.
