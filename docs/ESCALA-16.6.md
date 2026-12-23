# Fase 16.6 · Escala y estabilidad

La simulación mantuvo el ritmo de ×1 durante una hora activa con más de dos mil personas. El percentil 99 superó el presupuesto de 16,67 ms por fotograma. La memoria creció más despacio durante la segunda media hora, aunque todavía no se puede afirmar que se haya estabilizado. El hito de escala queda abierto en esos dos puntos.

## Una hora con ocho aldeas

Se ejecutó la exportación de Windows en Godot 4.6.3, Vulkan Forward+, RTX 2050 e i5-12450H de 12 procesadores lógicos. Ventana de 1.536 × 864 fuera de pantalla, lienzo de 768 × 432 y límite normal de 60 FPS. Se mantuvieron audio, sombras, detalle, navegación y decisiones individuales. Se usó un perfil aislado y la semilla 31415 en un valle de 192 m.

El escenario de prueba funda aldeas y añade habitantes mediante la acción normal de colocación hasta empezar con 2.200. A partir de ahí no repone bajas ni inyecta alimentos o materiales. La cámara rota, recorre las aldeas y cruza el umbral de la panorámica. Cada 1.800 pasos se intenta incendiar 40 árboles y se activa una tormenta durante 180 pasos, tras los cuales vuelve el clima automático. Se registraron 121 rayos y 17.385 fotogramas con tormenta e incendio simultáneos. El Atlas se abrió 20 veces, alternando las nueve capas y verificando la pausa. No hubo tropas desplegadas en esta sesión. La batalla masiva se midió aparte.

- El reloj monotónico registró **3.600,002 s activos** y 3.640,333 s incluyendo el Atlas. Se excluyen carga, calentamiento y validación posterior.
- El mundo avanzó **36.000 pasos** y terminó con 2.194 habitantes vivos. El máximo de tiempo pendiente fue 0 ms en las 120 ventanas de 30 s. El recuento de pasos confirma el ritmo real incluso con la cola limitada del motor.
- Se registraron **212.230 fotogramas activos**, 58,95 FPS de media. De ellos, 4.116 tardaron más de 33,33 ms (1,94 %). El pico ocurrió en el intervalo entre 480 y 510 s activos.

| Medida en ms | Muestras | Media | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
| Intervalo entre fotogramas activos | 212.230 | 16,96 | 28,57 | 37,59 | 95,49 |
| Simulación en fotogramas con trabajo | 178.640 | 4,62 | 24,14 | 33,82 | 89,98 |
| Preparación visual y audio | 212.230 | 3,66 | 8,01 | 12,50 | 71,10 |
| Guardado en el hilo principal, incluidos fotogramas sin captura | 212.230 | 0,017 | 0,010 | 0,014 | 24,61 |
| Fotogramas con guardado en curso | 435 | 18,51 | 37,06 | 50,00 | 63,02 |
| Atlas en pausa | 2.420 | 16,67 | 16,68 | 16,77 | 17,32 |

El intervalo incluye esperas. El tiempo de preparación visual mide trabajo de CPU. La simulación puede coincidir con el dibujo en otro hilo, por lo que las filas no se suman. El p99 es el tiempo que no superó el 99 % de las muestras. [Registro por ventana y por guardado](pruebas/166/scale.jsonl).

## Memoria y equipo

[Monitor de Windows y NVIDIA](pruebas/166/hardware.csv) cada cinco segundos. El resumen usa las 715 muestras posteriores a los primeros 12 s de proceso. La CPU del juego promedió 5,96 % de la capacidad total del procesador. La GPU completa promedió 32,04 % y alcanzó 93 %. La RTX 2050 estuvo entre 45 y 50 °C. No se obtuvo una lectura fiable de temperatura de la CPU.

| Muestra aproximada | RAM residente del proceso, MiB | Vídeo informado por Godot, MiB |
|---|---:|---:|
| Inicio del recorrido | 882 | 84,0 |
| Minuto 15 | 1.103 | 161,1 |
| Minuto 30 | 1.182 | 209,4 |
| Minuto 45 | 1.223 | 228,6 |
| Minuto 60 | 1.254 | 241,6 |

Los bytes privados del proceso alcanzaron 1.738 MiB. NVIDIA indicó hasta 1.019 MiB de memoria ocupada en todo el dispositivo, incluidas otras aplicaciones. Godot mide únicamente sus recursos de vídeo. Crecieron tanto el mundo como los recursos de presentación. El propio medidor retiene las muestras para calcular percentiles. La prueba no separa una posible fuga de las cachés de poses, el historial y las construcciones. Para aislarlo conviene repetir una ruta fija sobre una partida ya desarrollada y registrar cuántas texturas y mallas quedan retenidas.

## Autoguardado y continuidad

Se produjeron 59 autoguardados periódicos. La sesión reinicia el contador tras cada minuto y descarta la fracción sobrante del último fotograma. El guardado 59 terminó a los 3.540,59 s, por lo que el siguiente no entró en la ventana. El ensayo no fuerza un guardado de salida. El archivo comprimido empezó en 489.362 bytes, llegó a 654.382 y terminó en 613.108. El mayor cuerpo sin comprimir ocupó 4.542.060 bytes. El tiempo desde el inicio de una captura hasta su confirmación promedió 131,90 ms con un máximo de 207,09 ms, repartido entre varios fotogramas y el escritor.

El ejecutable reabrió el último archivo. En otro proceso, [los 59 archivos](pruebas/166/restore.txt) pasaron la lectura, la validación de cámara y censo, la comparación byte por byte del mundo y un paso de simulación con balance de recursos. Se mantiene el [formato de partidas](PARTIDAS.md). La copia adicional de cada minuto pertenece al laboratorio. El juego conserva su rotación habitual.

## Cambios internos

- Las aldeas de 64 habitantes o más construyen una lista de personas con cargas o reservas solo si hay una consulta durante su turno. Las nuevas órdenes se incorporan al momento. La lista usa referencias vivas y se descarta al terminar. Las migraciones y convoyes entre turnos siguen consultando el censo completo.
- La búsqueda de pareja evita recorrer árboles genealógicos para candidatos que no mejorarían la elección o para dos fundadores sin ascendientes registrados.
- Los dos bandos cuentan vecinos activos en la instantánea de planificación paralela. Los oficiales siguen influyendo según su distancia. Las bajas del combate secuencial siguen evaluándose individualmente.
- Los soldados compatibles con la formación comparten la malla antes de crear figuras individuales. Se puede seleccionar al soldado por su posición en el lote. [La escena](pruebas/166/scale_scene.txt) mostró 1.020 figuras agrupadas sin malla individual y permitió seleccionar al integrante 253. [Panorámica](pruebas/166/mil.png) y [combate cercano](pruebas/166/contacto.png). La [prueba de llegadas](pruebas/166/arrival_scene.txt) mostró 3.006 personas tras añadir 3.000 a una plaza.
- El escritor comprueba los bytes que recupera del temporal contra los que acaba de serializar. Así evita crear otra población completa para verificar la escritura. El lector normal sigue restaurando y validando el modelo.

## Segunda semilla y comparación civil

Con la semilla 31416 se repitieron 70 s activos a ×1 con 2.200 habitantes en ocho aldeas. La referencia es la 16.5.3 con el medidor añadido antes de las optimizaciones. La 16.6 añade también el registro de los fotogramas que coinciden con la escritura. Las dos pruebas completaron 700 pasos, abrieron el Atlas, combinaron tormenta y fuego y reabrieron su autoguardado. Una ejecución por versión permite comparar este recorrido, sin garantizar la misma diferencia en otro equipo o con otras semillas.

| Versión | FPS | p95 ms | p99 ms | Máximo ms | Más de 33,33 ms | Simulación p95 ms |
|---|---:|---:|---:|---:|---:|---:|
| [16.5.3 instrumentada](pruebas/166/antes-31416.jsonl) | 59,80 | 26,89 | 32,63 | 52,28 | 34 | 22,95 |
| [16.6](pruebas/166/despues-31416.jsonl) | 59,98 | 23,66 | 28,58 | 37,78 | 7 | 19,48 |

En las 13 muestras posteriores al arranque, la CPU media pasó de 5,40 % a 4,94 %, la GPU de 29,85 % a 29,69 % y el máximo de RAM de 830 a 813 MiB. El autoguardado se confirmó en 177,56 y 148,24 ms respectivamente. El máximo de trabajo de guardado del hilo principal subió de 15,86 a 17,42 ms. [Muestras anteriores](pruebas/166/antes-31416.csv) y [actuales](pruebas/166/despues-31416.csv).

## Guerra a ×5

Dos exportaciones de Windows, una ejecución consecutiva por versión y escenario, dos segundos de preparación y diez segundos de medición sin límite de fotogramas ni sincronización vertical. La comparación usa el ejemplo de estrategia, primero con dos frentes y luego con mil refuerzos de laboratorio. Estos refuerzos solo pertenecen a la prueba de combate y nunca se guardan como partida. Las cifras pueden variar con la carga del equipo. En un primer diagnóstico aislado, la 16.5.3 registró 45,37 FPS en la batalla grande. La tabla usa la repetición inmediatamente anterior a la 16.6.

| Escenario | Versión | FPS | p95 ms | p99 ms | Máximo ms | Pasos/s |
|---|---|---:|---:|---:|---:|---:|
| Dos frentes | [16.5.3](pruebas/166/antes-frentes.json) | 255,61 | 7,75 | 12,17 | 59,70 | Sin contador |
| Dos frentes | [16.6](pruebas/166/despues-frentes.json) | 272,28 | 7,08 | 10,27 | 61,88 | Sin contador |
| Hasta 1.025 combatientes | [16.5.3](pruebas/166/antes-mil.json) | 54,04 | 58,82 | 73,57 | 108,49 | 48,79 |
| Hasta 1.025 combatientes | [16.6](pruebas/166/despues-mil.json) | 65,06 | 45,61 | 61,45 | 81,80 | 50,01 |

La batalla grande pasó de 488 a 500 pasos. La cola llegó al máximo configurado de 200 ms simulados al principio. Las muestras de los segundos 5 a 9 registraron cero. Las bajas redujeron el despliegue estratégico de 1.023 a 269 entre el inicio y el segundo 9. El número de figuras en combate incluye también a quienes se defienden fuera del ejército. El ritmo medio no equivale a mantener mil soldados simultáneos durante toda la prueba.

El p95 de trabajo de simulación por fotograma bajó de 47,49 a 34,38 ms y la preparación de las aldeas de 2,28 a 1,83 ms de media. La memoria de vídeo del motor al cierre pasó de 151,96 a 150,97 MiB. En las muestras de los últimos diez segundos, la RAM máxima subió de 893 a 925 MiB y el uso medio de GPU de 25,7 % a 29,4 %. [Equipo antes](pruebas/166/antes-mil.csv) y [después](pruebas/166/despues-mil.csv).

## Pruebas y reproducción

El [arranque normal durante 300 fotogramas](pruebas/166/release.txt) se verificó con un perfil limpio. La copia `build/CuencaDelAmbar_fase16.6.exe` conserva el archivo que completó la hora, anterior al rediseño del menú. Su SHA-256 es `9AF77AC2FD888E4475E8FEEC59286B3355F0BE02AECCEEFE9B25B70C783D20C7`. Se conservó la copia de la 16.5.3. Los binarios y los perfiles de laboratorio permanecen fuera de Git.

Se compararon diez resúmenes SHA-256 del mundo serializado, cada cien pasos durante 500 pasos con refuerzos y otros 500 con 2.100 llegadas civiles. Coincidieron los diez [estados de la 16.5.3](pruebas/166/estados-1653.txt) y [de la 16.6](pruebas/166/scale_parity.txt). Esto comprueba la equivalencia de los escenarios muestreados, sin extrapolarla a todas las partidas.

| Cobertura | Registros |
|---|---|
| Semillas 31415, 31416 y 414, once partidas anteriores y recuperación del respaldo | [Continuidad](pruebas/166/continuity.txt), [compatibilidad](pruebas/166/mill_saves.txt), [sesión](pruebas/166/save_session.txt) |
| Recursos, altas, censos y reloj | [Reservas](pruebas/166/performance_rules.txt), [3.000 llegadas](pruebas/166/arrivals.txt), [diez aldeas](pruebas/166/court_stress.txt), [ciclo y pausa](pruebas/166/world_clock.txt) |
| Combate con dos hilos y equipo conservado entre velocidades | [Legión](pruebas/166/legion.txt), [estrategia de ×1 a ×5](pruebas/166/strategy_speed.txt) |
| Clima y fuego | [Tormenta](pruebas/166/weather.txt), [riesgo](pruebas/166/fire_risk.txt), [cubetas](pruebas/166/brigade.txt), [bosque](pruebas/166/wilderness.txt) |

Desde la raíz, con los dos ejecutables de fase en `build/` y Godot 4.6.3 disponible en PowerShell, ejecuta los siguientes comandos. El primero imprime una carpeta única. Usa su nombre de 32 caracteres en `--run`. Los archivos de prueba se escriben en `build/lab/166/`, bajo un perfil independiente.

```powershell
.\tests\medir_escala.ps1 -Seconds 3600 -Seed 31415
godot --headless --path . --script res://tests/scale_restore.gd -- --run=ID_DEL_ENSAYO
godot --path . --script res://tests/scale_scene.gd
godot --headless --path . --script res://tests/scale_parity.gd
.\tests\medir_mundo.ps1 -Phase antes -Before 16.5.3 -After 16.6
.\tests\medir_mundo.ps1 -Phase despues -Before 16.5.3 -After 16.6
```
