# Cuenca del Ámbar · Rendimiento de dos reinos a ×5

**Con 4.000 humanos por reino y ×5 seleccionado, la prueba final de un minuto dio 56,41 FPS y ×0,935 de avance real.** Se completaron 56,1 de los 300 segundos del mundo que habría exigido mantener ×5. Se actualizó la vista completa 3,12 veces por segundo. El 5,52 % de los cuadros duró más de 50 ms.

## Repetición final con 8.000 habitantes

Los controles al inicio, entre ejecuciones y al final no detectaron otras instancias de Godot ni del juego. Esta medición también se hizo con el portátil en uso. Para comparar intervalos equivalentes se toma el primer cuadro que llega a 24 s o los supera en cada versión.

| Versión | Intervalo | FPS | Vistas/s | Mundo | Ritmo |
|---|---:|---:|---:|---:|---:|
| Anterior | 24,28 s | 2,72 | 2,72 | 19,80 s | ×0,82 |
| Optimizada | 24,06 s | 57,39 | 3,70 | 26,70 s | ×1,11 |

En la versión optimizada se extendió el recorrido hasta un minuto para observar si el avance se sostenía. Las duraciones completas y los tiempos por cuadro aparecen a continuación.

| Versión y recorrido | s reales | Cuadros | FPS | p95 ms | p99 ms | Peor ms | Vistas/s | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Anterior · cerca | 24,3 | 66 | 2,72 | 461,12 | 477,88 | 477,88 | 2,72 | ×0,82 |
| Optimizada · cerca | 60,0 | 3385 | 56,41 | 56,30 | 75,79 | 112,16 | 3,12 | ×0,93 |

## Dos reinos de 4.000 habitantes con otra instancia del proyecto abierta

Con otra instancia de Godot abierta, la cámara alcanzó 55,28 FPS con 8.000 humanos. El mundo avanzó a ×0,59 real. En 60,01 segundos de cámara cercana se completaron 35,4 segundos del mundo. A ×5 habrían hecho falta unos 300. Queda trabajo para alcanzar esa velocidad sostenida.

Se midieron consecutivamente la versión de partida y la nueva, con la misma instantánea, el mismo equipo y el mismo recorrido. En ambas se conservan los 4.000 habitantes por reino hasta el final. La prueba de cámara cercana dura al menos un minuto en cada versión. Los demás tramos esperan un mínimo de 15 fotogramas y pueden durar más en la versión lenta.

| Versión y recorrido | s reales | Cuadros | FPS | p95 ms | p99 ms | Peor ms | Vistas/s | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Anterior · cerca | 60,2 | 83 | 1,38 | 969,95 | 1067,21 | 1067,21 | 1,38 | ×0,41 |
| Optimizada · cerca | 60,0 | 3317 | 55,28 | 18,73 | 93,05 | 165,89 | 1,97 | ×0,59 |
| Anterior · zoom | 11,3 | 15 | 1,33 | 1053,03 | 1053,03 | 1053,03 | 1,33 | ×0,40 |
| Optimizada · zoom | 5,0 | 270 | 53,90 | 18,88 | 154,29 | 159,30 | 1,80 | ×0,54 |
| Anterior · lejos | 10,5 | 15 | 1,42 | 1005,17 | 1005,17 | 1005,17 | 1,42 | ×0,43 |
| Optimizada · lejos | 5,0 | 301 | 60,08 | 17,78 | 23,56 | 30,65 | 1,80 | ×0,54 |
| Anterior · desplazar en pausa | 2,0 | 42 | 20,87 | 59,63 | 64,99 | 64,99 | 20,87 | ×0,00 |
| Optimizada · desplazar en pausa | 2,0 | 121 | 60,01 | 17,45 | 17,71 | 18,06 | 60,01 | ×0,00 |

**Cómo leer la tabla.** Los FPS cuentan cuadros presentados por el motor, incluidos los que reutilizan posiciones e interpolan movimientos. Vistas/s cuenta llamadas a la sincronización visual completa. El ritmo es el tiempo procesado por el mundo dividido por el tiempo real, medido con el reloj monotónico. Cada paso del mundo tiene cinco fases de 20 ms. El ensayo nuevo verifica el avance del reloj con el número de pasos y la fase. El p95 y el p99 son los límites que cubren al 95 % y al 99 % de los cuadros, respectivamente.

El 3,56 % de los cuadros cercanos superó 50 ms en la nueva versión. La espera media registrada al final del dibujo pasó de 662,32 a 0,015 ms por cuadro. Sigue habiendo picos al publicar nuevos estados. La simulación exige 50 pasos completos por segundo real para sostener ×5. En la vista cercana se completó el equivalente a 5,90 pasos por segundo.

### Segundos de mundo confirmados por tramo de 10 segundos reales

| Prueba | 0–10 | 10–20 | 20–30 | 30–40 | 40–50 | 50–60 y cierre |
|---|---:|---:|---:|---:|---:|---:|
| Anterior | 3,6 | 5,1 | 4,5 | 3,9 | 3,6 | 4,2 |
| Optimizada | 6,9 | 5,4 | 6,0 | 6,3 | 6,0 | 4,8 |
| Optimizada en otra ejecución | 9,3 | 6,3 | 4,8 | 5,1 | 5,4 | 5,4 |
| Optimizada en la repetición final | 11,1 | 11,4 | 9,6 | 9,3 | 6,9 | 7,8 |

Los pasos se cuentan al publicar cada lote. La velocidad varía dentro de cada sesión y entre sesiones. Durante la pareja de mediciones largas había otra instancia de Godot ejecutando el proyecto. Se desconoce el peso de esa carga y de la frecuencia de la CPU en cada resultado. La vista con zoom y la panorámica se ejecutan después de la cámara cercana y llegan a momentos del mundo distintos según cuánto avanzó cada versión.

## Control con 1.000 habitantes iniciales

| Versión y recorrido | s reales | Cuadros | FPS | p95 ms | p99 ms | Peor ms | Vistas/s | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Anterior · 500 + 500 | 12,0 | 202 | 16,80 | 98,38 | 112,67 | 118,46 | 16,80 | ×4,13 |
| Optimizada · 500 + 500 | 12,0 | 721 | 60,04 | 32,58 | 35,41 | 40,81 | 23,32 | ×4,78 |

El crecimiento natural sigue activo. Los recuentos finales fueron 672 + 675 en la versión anterior y 710 + 713 en la nueva. Una prueba separada con fundadores también verificó la pausa, la reanudación y los cambios de velocidad con el reloj solar y las familias.

## Otras pasadas con cámara cercana

| Versión y recorrido | s reales | Cuadros | FPS | p95 ms | p99 ms | Peor ms | Vistas/s | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Anterior · anterior8 | 12,1 | 39 | 3,21 | 455,42 | 523,25 | 523,25 | 3,21 | ×0,96 |
| Anterior · control8 | 18,2 | 30 | 1,65 | 803,87 | 827,30 | 827,30 | 1,65 | ×0,50 |
| Optimizada · final8 | 60,0 | 3339 | 55,64 | 18,81 | 87,88 | 163,92 | 2,02 | ×0,60 |
| Anterior · anterior1 | 12,0 | 294 | 24,50 | 83,93 | 96,59 | 128,71 | 24,50 | ×4,69 |
| Optimizada · final1 | 12,0 | 719 | 59,83 | 38,88 | 44,87 | 48,91 | 11,15 | ×3,35 |

Se incluyen para mostrar la variación de carga. Las pasadas cortas no predicen el rendimiento sostenido. La velocidad lógica con 1.000 habitantes varió entre pasadas incluso con una cámara fluida. Los archivos CSV llevan el nombre de cada ejecución. La repetición final usa `baseLibre` y `nuevaLibre`. La comparación de un minuto por versión usa `base60` y `repeticion60`. Para el control pequeño se usaron `antes500` y `despues500`.

## Qué cambió

- **Cámara y turnos.** Godot conserva el último estado enviado a la GPU mientras el trabajador procesa el mundo. Cuando se acumula trabajo puede completar hasta tres pasos por lote respetando el orden de las decisiones. Pausa, guardado, edición, cierre y órdenes que modifican el mundo esperan un punto seguro. El usuario todavía puede notar esa espera.
- **Población.** Se indexan los habitantes en sectores de 16 × 16 con límites que incluyen ambos extremos del movimiento. Los pueblos grandes pueden preparar índices a la vez. Se reutilizan poses, texturas y lotes de instancias. La GPU interpola los desplazamientos de civiles y se mantienen los datos de selección. Los habitantes fuera de cámara continúan viviendo.
- **Simulación.** Se redujeron cálculos en desplazamientos, llegadas, necesidades, evaluación de terrenos y búsquedas de pareja. Se conserva el desempate original. Las reservas compartidas y las decisiones de las aldeas mantienen su orden. No se rebajaron las frecuencias de hambre, nacimientos, trabajo o combate.
- **Navegación y terreno.** Se conservan hasta 512 rutas exactas, se actualiza la conectividad al abrir y cerrar pasos y se reutilizan alturas en terreno editado. Cambios de puentes, relieve y agua invalidan los datos afectados.

## Comprobaciones

- La captura serializada del mundo dio el mismo SHA-256 antes y después en ocho controles. Con 8.000 humanos se comprobaron los pasos 1, 5, 15 y 35. Con 1.000 se comprobaron los pasos 1, 40, 90 y 150. Los controles de reservas se mantuvieron equilibrados.
- Se contrastaron 1.500 rutas con A*. También se verificaron restauración de habitantes, cosecha y recursos, y el resultado de la Zar con 4.000 personas en dos cadencias de actualización.
- Durante una tarea en curso se pausó, se reanudó y se guardó en una carpeta aislada. Se recuperaron los 8.000 humanos, el paso guardado y el balance de recursos.
- **Imagen.** Misma resolución, texturas, sombras, oclusión ambiental y regla de panorámica del juego. En una vista fija en pausa, 2 de 331.776 píxeles difieren entre `base60.png` y `repeticion60.png` (0,001 %). En el otro par cambiaron 2 píxeles. Se trata de una comparación puntual. La interpolación cambia los fotogramas intermedios y puede dejar pausas visibles cuando tarda en llegar un estado nuevo.

## Límites de la comparación

La prueba verifica una vista fija y ocho estados concretos. En una ciudad densa, las animaciones entre dos estados pueden verse distintas. El combate, los poderes y la edición de terreno usan puntos de sincronización adicionales. Sus picos de tiempo quedan fuera de las cifras de la tabla.

## Método y reproducción

Windows, i5-12450H, GeForce RTX 2050, Godot 4.6.3 de exportación, Vulkan Forward+, ventana de 1.536 × 864, lienzo de 768 × 432 y tope de 60 FPS. VSync desactivado. Se usó salida de audio Dummy y se mantuvo la luz fija, con autoguardado desactivado durante las mediciones. Se descartaron ocho cuadros de calentamiento por tramo. El escenario de carga usa dos islas aliadas, un puente y semilla 54421. Se añaden residentes adultos con las reglas del juego y se estabiliza el mundo 40 pasos antes de capturarlo. No hay batalla activa ni fauna en esta medición. Las pruebas se hicieron en un perfil aislado. Una partida con ciudades más complejas, fauna, tropas o poderes activos puede dar otros tiempos.

La prueba optimizada usa los mismos 130 archivos de código y shaders del juego y la misma configuración de proyecto. Solo se cambia la escena de entrada para controlar el recorrido y recoger tiempos. Para reproducirla desde la raíz, generar primero las islas y luego lanzar la escena de prueba. Conservar los mismos archivos de islas para las dos versiones. La ejecución directa con el editor sirve para diagnóstico y tiene un coste distinto al de una exportación de lanzamiento.

```powershell
godot --headless --path . -s res://tests/kingdom_fixture.gd
godot --path . -s res://tests/kingdom_handoff.gd
godot --path . --resolution 1536x864 --audio-driver Dummy res://tests/kingdom_load.tscn -- res://build/lab/kingdom_load 4000 prueba 60 image
```

El principal límite pendiente es el coste por paso de la simulación y la preparación de la siguiente vista. El índice de sectores ya se puede preparar en paralelo. Dividir entre hilos los turnos completos de las aldeas afectaría a las reservas compartidas, los cruces y el orden de resolución. El siguiente paso técnico es aislar los cálculos de movimiento y planificación con entradas de solo lectura, distribuirlos por lotes y verificar sus resultados en el orden original. La extensión nativa de C++ queda pendiente.

SHA-256 del ejecutable de juego probado en el arranque

`b51a526ee8859992739eaf195e080d6add05f15fdd2b896118ea8ac61c38618f`
