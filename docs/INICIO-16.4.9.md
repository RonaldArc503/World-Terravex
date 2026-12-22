# Fase 16.4.9 · Arranque y defensa territorial

## Cómo reconocer una invasión

Activa **Reinos → Mostrar territorios** y **Mostrar regiones disputadas**. Una franja ocupada muestra el color del invasor y marcas de disputa. El municipio conserva la titularidad y sus edificaciones. **Reinos → Guerras** indica la causa, la aldea afectada y las coordenadas de la primera incursión. En **Anales del mundo** quedan la declaración y la recuperación de la frontera.

La influencia de casas, cultivos y centros de producción ya podía cambiar el dueño de una celda. Ese cambio eliminaba las marcas militares sin consultar a la diplomacia. Ahora, antes de reasignar suelo de otra corona, se comprueba si sigue habiendo apoyo local.

- Una construcción extranjera que supera la influencia local en la propia parcela desencadena la disputa. Para una expansión desde fuera se exige una ventaja equivalente al coste de avanzar una celda en ese terreno. Así, los pequeños cambios de reservas dejan la frontera intacta.
- El terreno libre, el abandono efectivo y los cambios entre aldeas de una misma corona conservan las reglas civiles. Los empates, alianzas, pactos defensivos y treguas impiden la toma. Se guarda la última presión rival para evitar que una simple revisión vuelva a activar una incursión.
- Ante una toma válida se abre una guerra entre las coronas o se aprovecha la ya abierta. La aldea llama a su guardia. El ejército puede preparar una contraofensiva si hay camino y recursos. La patrulla local también funciona sin ruta comercial.
- Al completar la ronda, un guardia recupera las celdas del municipio a tres metros o menos. El control de un asedio tiene prioridad. La paz retira las ocupaciones provisionales entre los firmantes. Una conquista o cambio de soberanía limpia las reclamaciones afectadas.

La [prueba de frontera](../tests/border_war.gd) combina una vivienda añadida en el lado propio de una frontera y un puesto agrícola controlado en suelo ajeno. Comprueba la declaración única, las alianzas, la tregua y la recuperación. En el [registro](pruebas/1649/frontera.txt), la guardia llegó al puesto a unos 31 m del centro y recuperó la zona en 375 pasos. La simulación recargada terminó con el mismo estado byte a byte.

## De dónde venía la pausa

El [ensayo de la 16.4.8](pruebas/sonido/1648/aldea-con.json) registró un intervalo de 3.145,875 ms. Para aislarlo se instrumentó la misma versión y se repitió la prueba con cinco segundos de medición y la misma aldea inicial.

La [primera ejecución](pruebas/1649/antes.json) dedicó 134,97 ms a preparar el primer fotograma y 3.283,40 ms al dibujo entre las señales de Godot. El segundo dibujo tardó 5,56 ms. En la [repetición con el mismo perfil](pruebas/1649/antes-repetido.json) el primer dibujo bajó a 149,82 ms. El primer envío coincidió con 32 compilaciones de superficie y 22 especializaciones. La traza localiza la espera en el primer renderizado, sin separar el coste exacto de cada operación del controlador. La preparación puede variar según el equipo y la caché, como explica la [guía de compilación de Godot](https://docs.godotengine.org/en/4.6/tutorials/performance/pipeline_compilations.html).

La pantalla de carga ahora se mantiene mientras se dibujan dos fotogramas con la cámara real. El mundo, el audio de la partida y el temporizador de autoguardado esperan. La primera actualización jugable recibe tiempo cero. Se conservan la resolución, los materiales, las sombras, la oclusión ambiental, la vegetación y las reglas de población. La preparación gráfica sigue costando tiempo de carga. En un [ensayo con la corrección](pruebas/1649/ensayo.json), el primer dibujo bajo la pantalla de carga tardó 2.770,71 ms y el primero jugable 14,63 ms. Los tres fotogramas de la transición estuvieron en el paso 4.900.

## Medición del ejecutable de Windows

Se usó Godot 4.6.3, una RTX 2050 con Vulkan Forward+, ventana de 1.536 × 864 y resolución interna de 768 × 432. Semilla 31415, mapa de 192 m, 60 animales iniciales, aldea en el paso 4.900, velocidad ×5. Cada ejecución usa su propio perfil de Godot. La caché del controlador puede reutilizarse. Otra instancia del juego permaneció abierta y coincidieron pruebas de guardado. Los resultados describen este equipo y este escenario.

| Mezcla | Preparación gráfica | Primer dibujo jugable | Pico desde el inicio jugable | P95 | Habitantes al final |
|---|---:|---:|---:|---:|---:|
| [Activa](pruebas/1649/con-audio.json) · [traza](pruebas/1649/inicio-con.json) | 676,29 ms | 3,19 ms | 21,92 ms | 6,03 ms | 11 |
| [Desactivada](pruebas/1649/sin-audio.json) · [traza](pruebas/1649/inicio-sin.json) | 668,13 ms | 4,15 ms | 23,29 ms | 5,97 ms | 11 |

El pico incluye los intervalos desde el primer fotograma jugable, también los dos segundos que se excluyen del percentil 95. `prepare_ms` mide la preparación en CPU antes de dibujar. `draw_ms` mide el intervalo entre las señales de dibujo del motor. `warmup_ms` incluye la presentación de la pantalla de carga y las dos vistas previas. Estos tiempos se miden después de generar o restaurar el mapa. El ensayo de aldea también adelanta 4.900 pasos para construir el escenario.

La prueba conserva la mezcla del juego y usa el controlador de salida ficticio de Godot. La segunda ejecución desactiva también la mezcla. Los tiempos pueden variar entre ejecuciones. En la [prueba del reloj](pruebas/1649/reloj.txt) la relación medida entre ×5 y ×1 fue 5,06 y la pausa mantuvo el mundo detenido.

Para repetir ambas mediciones desde la raíz del proyecto en PowerShell, con el ejecutable de Windows en `build`, usa estos comandos.

```powershell
.\tests\startup.ps1
.\tests\startup.ps1 -SinAudio
```

El script guarda las trazas en un perfil nuevo bajo `build/lab` y falla si el mundo avanza durante la preparación o si algún intervalo jugable dura un segundo o más. También se puede pasar `-- --trace-startup` al ejecutable para registrar los doce primeros fotogramas en `user://startup.json` al abrir una partida.

Para comprobar la defensa civil y militar se ejecutaron `border_war`, `territories`, `diplomacy`, `houses`, `world_war`, `invasion`, `strategic_war`, `pursuit`, `civilians`, `strategy_speed` y `legion`. La última compara el estado de 1.000 soldados durante 80 pasos en el hilo principal y en segundo plano. Las mediciones gráficas corresponden a la aldea pequeña de la prueba original.

También se abrieron dos partidas guardadas con el ejecutable. En la de [192 m](pruebas/1649/reanudar-192.json) se mantuvo el paso 194 al preparar la vista y en la de [384 m](pruebas/1649/reanudar-384.json) se mantuvo el 611. La prueba `save_session` comprobó autoguardado, rotación de copias, recuperación y las nueve capas del Atlas. Al iniciar sin mezclador ya se evita crear los dos reproductores que quedaban sin liberar al cerrar.
