# Cuenca del Ámbar · 16.5.1

## El incendio y la respuesta del pueblo

[Ver la intervención de Alma en el juego](pruebas/1651/cubeta.mp4) · [Fotograma del lanzamiento](pruebas/1651/cubeta.png)

En **Mundo → Prender fuego**, haz clic en un árbol. También pueden saltar chispas desde un edificio en llamas durante un asedio. La vegetación, los claros, la humedad y las orillas condicionan la propagación. Un árbol puede contagiar a sus vecinos antes de consumirse, a los 26 segundos de simulación. Al quemarse libera la casilla y se pierde la fruta. El incendio utiliza la pista de audio existente, según distancia y zoom.

La brigada da prioridad a los edificios. Busca adultos disponibles en un radio de 28 casillas y atiende también árboles a 12 casillas de una vivienda periférica. Quienes llevan cargas, están en combate, se refugian o tienen un compromiso de viaje mantienen sus tareas. Cada vecino reserva un foco, llena su cubeta en un pozo, un manantial o la orilla y corre hacia una posición desde la que puede lanzar el agua. Si la alarma militar exige evacuar, la evacuación tiene prioridad.

El agua apaga los focos a dos casillas del impacto. Los árboles mojados quedan protegidos de las chispas durante 18 segundos de simulación. Los aldeanos vuelven a sus tareas o acuden al siguiente foco. En una zona remota sin vecinos disponibles, el incendio puede seguir propagándose. **Mundo → Apagar incendio** apaga los focos en cinco casillas. Repite la opción del menú o pulsa Esc para salir.

**Mundo → Ecosistema** indica los focos activos, árboles consumidos, cubetas en servicio e incendios apagados por los vecinos. El guardado conserva las órdenes en su orden de salida, así como la ruta, la fase del gesto y los árboles mojados. Las partidas previas a la 16.5.1 se abren sin focos forestales activos.

[Prueba con dos árboles y un edificio](pruebas/1651/brigade.txt) · [Propagación y guardado](pruebas/1651/wilderness.txt) · [Ver el bosque](pruebas/1651/incendio.png)

## Construcción y vestimenta

| Época | Cambios visibles |
|---|---|
| Fundación | Refugios, paja y ropa sencilla. |
| Sílex | Refuerzos de madera, chimeneas, prendas de cuero y primera antorcha de la plaza. |
| Artesanía | Porches, toldos, aleros, tejas, capas y calles de piedra entre los edificios de servicio. |
| Fortificación | Zócalos de piedra, adornos y bordados. Las calles y antorchas se extienden a las viviendas. |

El menú **Aldea → Molino, establo y mansión** muestra el coste, el avance de la obra y los accesos para visitar cada estructura. El establo sigue al silo y requiere siete unidades de madera y dos de piedra. Reduce el desgaste al transportar cargas. La mansión necesita Fortificación, once de madera y cinco de piedra. Suma cuatro puntos al componente de influencia de la corte. Ambos beneficios dependen del estado de los edificios. Se respetan las entradas y el espacio entre solares, y las viviendas pendientes tienen prioridad.

[Establo](pruebas/1651/stable.png) · [Mansión](pruebas/1651/manor.png) · [Calles](pruebas/1651/calles.png) · [Antorchas](pruebas/1651/noche.png) · [Prueba de construcción y continuidad](pruebas/1651/estates.txt)

## Fauna y caza

Los lobos hambrientos persiguen a adultos expuestos. Los jabalíes embisten a corta distancia. La mordida daña la salud y la moral, y el vecino intenta escapar. Los guardias en condiciones de defenderse pueden abatir al atacante. Las heridas de fauna por sí solas no matan a los vecinos. Los civiles adultos con hambre y energía pueden perseguir presas pequeñas o cazar a corta distancia al dominar Ensamblaje. La presa satisface directamente el hambre. Las capturas liberan las reservas de navegación y fruta del animal y respetan la repoblación natural.

## Lectura del mapa

En una vista con más de cuatro sedes, los rótulos lejanos se abrevían y se mantienen cerca de su capital. Los puntos de color permiten consultar el nombre completo y la población. Se da prioridad a la selección y a los reinos en guerra. Los ejércitos cercanos de la misma corona se agrupan y usan banderines pequeños. Los rótulos y banderas comprueban el espacio libre antes de dibujarse.

[Vista con diez capitales](pruebas/1651/mapa.png) · [Prueba con el menú y la cámara](pruebas/1651/visual.txt)

## Rendimiento

Comparación local de la etiqueta `fase-16.5` con esta versión. Se usaron los mismos scripts en ambas revisiones. Los tiempos son muestras de Godot 4.6.3 en Windows y varían con la carga del equipo. La cifra histórica de 209 ms correspondía al primer paso de una simulación con una guerra activa.

| Prueba | 16.5 | 16.5.1 |
|---|---:|---:|
| 3.000 altas en una plaza, sin renderizado | 2.601 ms | 85,8 ms |
| Primer paso en esa plaza | 237,0 ms | 20,2 ms |
| Máximo de los primeros 60 pasos | 237,0 ms | 37,1 ms |
| Registro de 1.049 nuevos habitantes en diez poblados con guerra activa | 553 ms | 37 ms |
| Primer paso con 2.200 habitantes y 1.023 soldados desplegados | 144,4 ms | 71,8 ms |
| Percentil 95 de 380 pasos de guerra | 44,5 ms | 45,1 ms |
| Sincronización gráfica inicial con 3.006 habitantes visibles | 98,8 ms | 21,6 ms |
| Mediana de sincronización gráfica durante 30 pasos | 24,8 ms | 16,4 ms |
| Llamadas de dibujo en la escena de 3.006 habitantes | 6.881 | 1.243 |

El registro de nombres se comparte entre aldeas. El censo incorpora todas las llegadas en el acto. Los recién llegados sin cama escalonan sus primeras búsquedas durante dos segundos de simulación. Las multitudes comparten grupos de dibujo por imagen de animación y conservan su escala, orientación, respiración, identidad y selección. Las antorchas comparten hasta seis luces próximas y los incendios usan una malla de instancias. Se mantienen las texturas y el detalle original de los personajes. No se fijó un máximo de población.

El primer paso de guerra todavía puede superar el tiempo de un fotograma. La mediana y el percentil 95 de las guerras prolongadas siguen siendo similares. La sincronización gráfica mide la preparación de la escena en CPU, no el tiempo total de presentación de cada fotograma.

| Registros de las pruebas | Antes | Después |
|---|---|---|
| Una plaza | [16.5](pruebas/1651/altas-antes.txt) | [16.5.1](pruebas/1651/altas-despues.txt) |
| Guerra | [16.5](pruebas/1651/corte-antes.txt) | [16.5.1](pruebas/1651/corte-despues.txt) |
| Dibujo de multitudes | [16.5](pruebas/1651/grafica-antes.txt) | [16.5.1](pruebas/1651/grafica-despues.txt) |

### Ejecutable de Windows

Se ejecutó `tests/medir_mundo.ps1` con los dos ejecutables, perfiles aislados, una RTX 2050 y una ventana de 1536 × 864. Cada medición abarca diez segundos después de la preparación de la escena.

| Escenario | Versión | FPS medios | Tiempo por fotograma, p95 | RAM máxima de la ventana de prueba |
|---|---|---:|---:|---:|
| Dos frentes | [16.5](pruebas/1651/antes-frentes.json) | 260,9 | 7,64 ms | 760 MiB |
| Dos frentes | [16.5.1](pruebas/1651/despues-frentes.json) | 260,7 | 8,16 ms | 937 MiB |
| 1.025 combatientes | [16.5](pruebas/1651/antes-mil.json) | 56,4 | 51,95 ms | 870 MiB |
| 1.025 combatientes | [16.5.1](pruebas/1651/despues-mil.json) | 55,5 | 51,36 ms | 926 MiB |

Con 1.025 combatientes, el reloj avanzó 49,52 pasos por segundo sobre los 50 de ×5. La RAM observada aumentó en ambas escenas. Las cifras proceden de una ejecución comparativa y no garantizan tiempos idénticos en otras sesiones.

## Reproducción de las pruebas

Desde la raíz del proyecto, con Godot 4.6.3 en el PATH, ejecuta primero las pruebas de simulación. Las de brigada y edificios generan las partidas que usan las escenas de cámara. Los perfiles de prueba se escriben en `build/lab/1651`.

```powershell
godot --headless --path . --script res://tests/arrivals.gd
godot --headless --path . --script res://tests/court_stress.gd
godot --headless --path . --script res://tests/wilderness.gd
godot --headless --path . --script res://tests/brigade.gd
godot --headless --path . --script res://tests/estates.gd
godot --resolution 1536x864 --path . --script res://tests/arrival_scene.gd -- --sin-audio
godot --resolution 1536x864 --path . --script res://tests/valley_scene.gd
godot --resolution 1536x864 --path . --script res://tests/water_scene.gd -- --sin-audio
```

El [generador de Blender](../tools/blender/bucket.py) modela las duelas, los aros, los pernos, el asa y el agua. Ejecuta `blender -b --factory-startup --python tools/blender/bucket.py` para generar el archivo editable, el atlas de 45 poses y las coordenadas de la animación. Godot proyecta las manos y la trayectoria del agua hacia el foco real. El vídeo de demostración se compuso con los fotogramas del juego, sin pista de audio. En la [prueba de lanzamiento a ×5](pruebas/1651/agua.txt), con pasos de cámara de 1/60 s, se distinguieron diez fotogramas de chorro y diez de salpicadura.

[Guardados anteriores](pruebas/1651/mill_saves.txt) · [Pioneros](pruebas/1651/pioneers.txt) · [Mil soldados](pruebas/1651/legion.txt) · [Velocidades ×1 a ×5](pruebas/1651/strategy_speed.txt) · [Defensa civil](pruebas/1651/civilians.txt) · [Invasión](pruebas/1651/invasion.txt)
