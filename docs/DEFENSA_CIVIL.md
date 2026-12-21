# Defensa civil y mapa de alianzas · 16.4.3

## Durante una invasión

Abre **Partida → Dos guerras**, reanuda y selecciona a un adulto de Sauceda. En la ficha aparecen su carácter, su reacción y, bajo alarma, la salud. El carácter depende de la semilla del mundo y de la identidad del vecino. Se conserva al mudarse y al cargar partidas anteriores.

![Un vecino de Sauceda lanza una piedra durante la evacuación](pruebas/civiles/piedras.png)

| Carácter | Frecuencia aproximada | Reacción de un adulto en condiciones de defenderse |
| --- | ---: | --- |
| Valiente | 25 % | Vigila durante la aproximación. Cuando empieza la batalla, defiende su zona a menos de 12 m, con piedras o con una herramienta a corta distancia. |
| Normal | 50 % | Busca refugio. Puede responder con piedras a 4 m o si ha recibido un golpe reciente y el enemigo sigue cerca. |
| Temeroso | 25 % | Prioriza la huida y busca lugares más lejanos. Si queda acorralado sin salida, puede rendirse. |

La alarma se comprueba cada tres pasos. Cuando la columna entra en la demarcación de su objetivo, se aproxima a su centro o comienza la batalla, los vecinos de la localidad interrumpen el trabajo. Si la columna aún está lejos, reaccionan los que la encuentran a menos de 12 m. El personal que navega y las expediciones con compromisos entre aldeas conservan sus trayectos. En el astillero queda guardado el trabajo ya pagado.

Los menores tienen prioridad para reservar plaza. Se consideran la capacidad de las casas, la proximidad de la familia y los refugios aliados. Si falta una ruta segura a una casa, los vecinos buscan terreno transitable apartado de los atacantes, con preferencia por las zonas arboladas. Un incendio o la pérdida de capacidad puede obligarles a evacuar otra vez.

Los invasores pueden atacar a adultos expuestos, incluso si están huyendo. Dan prioridad a los defensores cercanos. Los menores, los rendidos y quienes ya entraron en una casa quedan protegidos. Ocultarse al aire libre da distancia, pero el invasor puede encontrar al vecino. Las piedras tienen un alcance de 6 m, siguen una parábola y pueden fallar o chocar con una puerta cerrada. Una piedra causa 6 puntos de daño base al impactar, antes de aplicar defensas.

Tras la retirada del último frente de combate local, los vecinos salen de forma escalonada. Vuelven andando a su casa o al centro si carecen de vivienda y retoman su actividad. Una nueva alarma puede interrumpir el regreso.

## Cómo distinguir a los aliados

Marca **Reinos → Mostrar alianzas** para activar la vista territorial. Los territorios, las etiquetas y **Atlas → Territorios** usan el mismo color para cada bloque. Al desmarcarla, el mapa sigue visible y recupera los colores propios. Para ocultar el relleno, desmarca **Mostrar territorios**.

| Alianzas activadas | Colores originales |
| --- | --- |
| ![Dos bloques, dorado y violeta](pruebas/civiles/alianzas.png) | ![Cuatro colores fundacionales](pruebas/civiles/reinos.png) |
| ![Atlas agrupado](pruebas/civiles/atlas-alianzas.png) | ![Atlas por reino](pruebas/civiles/atlas-reinos.png) |

Las capturas usan dos alianzas de prueba. El mapa agrupa alianzas formales desde 36 puntos. Un pacto defensivo de 28 puntos por sí solo deja los territorios separados. Si dos rivales comparten un aliado, prevalece el vínculo de mayor puntuación y, en empate, el orden de fundación. Las líneas conservan los vínculos directos. El mapa busca tonos distintos para que ningún grupo comparta color con sus enemigos. La vista respeta la ocupación militar y conserva la propiedad y los colores guardados.

## Comprobaciones en Godot 4.6.3

- [Defensa civil](pruebas/civiles/civilians.txt). Durante 580 pasos en el ejemplo de dos guerras se observaron 19 vecinos bajo techo, 4 alejados al aire libre, 3 lanzadores y 21 regresos a pie. Son recuentos de personas por actividad y pueden solaparse. Al reabrir con una piedra en vuelo, el estado final coincidió byte por byte. También se probaron los tres caracteres bajo la misma amenaza y las alianzas cruzadas.
- [Escena interactiva](pruebas/civiles/escena.txt). Se comprobó el cambio de color desde el menú y el Atlas, y que el mundo en pausa siguiera idéntico. [Reinicio en Windows](pruebas/civiles/reinicio.txt) con dos procesos, guardado manual, autoguardado y rotación del respaldo.
- [Velocidades de ×1 a ×5](pruebas/civiles/strategy_speed.txt), [movimiento](pruebas/civiles/field_motion.txt), [ejército](pruebas/civiles/army.txt), [batalla masiva](pruebas/civiles/legion.txt), [conquista](pruebas/civiles/strategic_war.txt), [ocupación](pruebas/civiles/invasion.txt) y [diplomacia](pruebas/civiles/diplomacy.txt).
- [Tres semillas](pruebas/civiles/continuity.txt) y [evacuación del astillero](pruebas/civiles/river_rules.txt). El barco se terminó después de reabrir sin descontar dos veces los materiales.

Para reproducir las pruebas principales, usa `godot --headless --path . --script res://tests/civilians.gd` y `godot --path . --script res://tests/civil_scene.gd`. La segunda requiere renderizado y genera el guardado para `tests/restart.ps1 -Strategy`. La prueba fluvial usa los casos que genera `tests/river_save.gd` en modo normal y con `-- --natural --seed=31416 --size=192`.

## Rendimiento medido

Exportación Windows x64, Vulkan Forward+, RTX 2050, ventana de 1536 × 864, lienzo de 768 × 432 y simulación a ×5. El modo de medición libera el límite habitual de 60 FPS. La población y el detalle gráfico permanecen sin recortes.

| Ensayo | FPS medios | Fotograma p95 | Pico de participantes | Pasos/s |
| --- | ---: | ---: | ---: | ---: |
| [Dos guerras, 6 s](pruebas/civiles/regular.json) | 339,98 | 6,08 ms | 24 | Sin registro |
| [1.000 refuerzos iniciales, 8 s](pruebas/civiles/masivo.json) | 41,58 | 45,36 ms | 1.028 | 49,75 |
| [1.130 refuerzos iniciales, 2 s](pruebas/civiles/sostenido.json) | 15,86 | 78,52 ms | 1.158 | 43,31 |

En la primera prueba se midieron 227,34 FPS durante el combate. En la segunda quedaron 584 refuerzos vivos al final. La tercera mantuvo al menos 1.027 vivos durante el intervalo medido. En esa concentración persisten tirones y el reloj queda por debajo de los 50 pasos/s previstos. Las mediciones son puntuales y las bajas varían entre versiones.
