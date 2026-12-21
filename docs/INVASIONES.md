# Invasiones y rendimiento · 16.4.2

## Qué se ve en el juego

En **Partida → Dos guerras**, reanuda la simulación y observa Sauceda. La etiqueta muestra el color de su propietario, la conquista, la dirección del cambio y la corona con más influencia. Las banderas indican posiciones tomadas. Las franjas doradas en la vista territorial señalan distritos en disputa. El porcentaje desaparece al expulsar a los invasores o al concluir la transferencia.

![Defensa de Sauceda](pruebas/legion/barrios.png)

## Cómo se decide una conquista

- El mando reparte las fuerzas disponibles entre destinos conectados por carretera. Tiene en cuenta la distancia, los suministros, la fuerza disponible, las fortificaciones y el desgaste. Puede llamar a la reserva local o preparar una contraofensiva. Los refuerzos recorren la ruta antes de intervenir.
- Las columnas que coinciden en una ciudad comparten una defensa y un ciclo de proyectiles. Los aliados pueden sumar fuerzas. Las coronas enfrentadas también se atacan entre sí. Cada corona mantiene su puntuación y su lista de objetivos.
- El plan de una ciudad incluye la plaza, el acceso fortificado, el cuartel, edificios de abasto, torres y barrios exteriores. Los grupos buscan contactos cercanos y se reparten los objetivos que faltan. Cada diez pasos se contabilizan las tropas efectivas a menos de siete metros de su posición de control más próxima. Cuentan las heridas, la moral, la experiencia, el equipo y la resistencia de los civiles.
- El control pondera los sectores asegurados en coalición (61 puntos), los que domina la propia corona (15), la proporción de fuerza efectiva aliada (18) y la propia (5). Un sector en disputa no puntúa como asegurado. Se mantienen las posiciones ocupadas hasta la recuperación o la expulsión. La misma distribución de fuerzas conserva el mismo porcentaje.
- Para llegar al 100 % hace falta asegurar la plaza y al menos dos tercios del peso de los sectores, franquear la puerta y vencer o hacer replegarse a la guarnición. Los defensores en camino impiden capitular. La población puede huir, rendirse o resistir. Una superioridad de más de tres a uno permite forzar la rendición de la última resistencia civil. En caso de empate decide el control propio y la fuerza local.
- La ocupación modifica el mapa militar por sectores. El registro civil de habitantes, edificios y recursos persiste. Al vencer, una única corona recibe la localidad y el mapa político actualiza el dominio. Si cae una capital con posesiones, la corte puede desplazarse y continuar la guerra.
- Los ataques a edificios dependen de dónde se encuentran los combatientes. Los incendios, daños, ruinas y reparaciones usan los edificios originales. Tras el asedio, la reparación exige tiempo, trabajadores y materiales.

## Rendimiento observado

Godot 4.6.3, Windows x64, exportación de distribución, Vulkan Forward+, RTX 2050, ventana de 1536 × 864 y lienzo habitual de 768 × 432. Semilla 31415, cuatro aldeas, dos guerras y velocidad ×5. El banco de pruebas deja dos segundos de preparación y gira la cámara. Los FPS se miden sin el límite habitual del juego.

| Escenario | FPS medios | Tiempo p95 | Pasos por segundo | Pico de dibujos |
| --- | ---: | ---: | ---: | ---: |
| [16.4.1 con instrumentación](pruebas/legion/anterior.json), 1.000 refuerzos | 2,58 | 428,39 ms | 21,13 | 4.531 |
| [16.4.2](pruebas/legion/masivo.json), 1.000 refuerzos | 45,80 | 40,12 ms | 49,97 | 1.937 |
| [16.4.2 con 1.130 refuerzos](pruebas/legion/test1130.json), al menos 1.007 vivos | 20,35 | 64,18 ms | 48,35 | 1.866 |

El primer ensayo usa el código de `07e3a68` con la opción de medición y el mismo despliegue inicial. Las dos primeras pruebas pidieron ocho segundos. La anterior registró 26 fotogramas en 10,08 s por un fotograma largo que abarcó el final de la preparación. La nueva registró 367 en 8,01 s y avanzó 400 pasos. El reloj de pasos se mide desde la primera muestra. La simulación y las bajas evolucionan de manera distinta en ambas versiones.

La partida de estrés incorpora 500 residentes por bando, con equipo y heridas individuales. Se prolonga el primer turno de suministros para mantener el combate. La prueba alcanzó 1.022 participantes y 67 proyectiles simultáneos. Sobrevivieron 574 de los refuerzos al final. Por eso se incluye además la prueba corta de dos segundos con más de mil vivos durante todo el intervalo. En esa carga quedan tirones y se pierde parte de la velocidad objetivo de 50 pasos/s. Los resultados dependen del equipo y de la concentración de tropas.

La [partida de dos frentes sin refuerzos sintéticos](pruebas/legion/dos-frentes.json) alcanzó 22 combatientes, con 235 FPS durante el combate y 5,86 ms de p95 en el ensayo completo.

![Tropas en Sauceda](pruebas/legion/mil.png)

## Implementación y comprobaciones

La simulación agrupa vecinos por posición, consulta datos compactos y comparte rutas de una misma orden. Las alas grandes preparan sus intenciones en paralelo con una instantánea de posiciones. Los movimientos, golpes y bajas se aplican en orden. En partidas grandes el mundo puede avanzar durante el dibujo de la escena anterior. La tarea termina antes de devolver el control a la interfaz y a los guardados.

La malla de formación usa las poses originales y conserva los tintes, armas, giros, reacciones, sombras y selección individual. El archivo `render/formation.res` se regenera con `godot --headless --path . --script res://tools/bake_formation.gd` si cambia el arte. Las instancias crecen según la demanda. No hay un límite nuevo de población o de combatientes.

- [Control y reconstrucción](pruebas/legion/invasion.txt) comprueba 55 % → 30 % → 0 %, tres candidaturas, alianza, fuego y reconstrucción.
- [Guerra autónoma](pruebas/legion/strategic_war.txt) registra marchas, contraofensivas, relevos, conquistas y guardados con 640 pasos adicionales.
- [Velocidades](pruebas/legion/strategy_speed.txt) compara el estado completo tras 180 pasos a ×1, ×2, ×3, ×4 y ×5. [Ejecución paralela](pruebas/legion/legion.txt) compara 80 pasos de dos simulaciones de mil soldados byte por byte.
- [Movimiento](pruebas/legion/field_motion.txt), [ejército](pruebas/legion/army.txt), [formaciones](pruebas/legion/formations.txt), [continuidad](pruebas/legion/continuity.txt), [escena gráfica](pruebas/legion/escena.txt) y [reinicio de Windows](pruebas/legion/reinicio.txt).

Para repetir las pruebas con una copia del proyecto y la plantilla de Windows instalada, ejecuta los siguientes comandos en PowerShell desde la raíz.

```powershell
godot --headless --path . --script res://tests/invasion.gd
godot --headless --path . --script res://tests/strategic_war.gd
godot --headless --path . --script res://tests/legion.gd
godot --path . --script res://tests/legion_scene.gd
New-Item -ItemType Directory -Force -Path build | Out-Null
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
.\tests\restart.ps1 -Strategy
.\build\CuencaDelAmbar.exe --resolution 1536x864 -- --benchmark=8 --benchmark-legion=1000
.\build\CuencaDelAmbar.exe --resolution 1536x864 -- --benchmark=2 --benchmark-legion=1130
```

Los ensayos de carga usan una copia en memoria de `examples/estrategia.sav`. Los refuerzos de prueba no se incorporan a las partidas del jugador.
