# Fase 16.4 · Guerras estratégicas

La [fase 16.4.1](MUROS-Y-TROPAS.md) actualiza la marcha, el asedio, la ocupación, la retirada y el trazado de las murallas. Las mediciones de este documento corresponden a la fase 16.4 original.

En el [ensayo de campaña](pruebas/estrategia/campana-validada.txt), Olmeda reunió diez soldados en el paso 116052. Sauceda resistió el primer ataque. Hubo varias expediciones, dos combates simultáneos y refuerzos. Sauceda capituló en el paso 120691. El cambio de soberanía ocurrió en el 120771, tras sostener el control. Cinco militares se incorporaron con su identidad y el segundo conflicto siguió abierto.

Para ver las dos guerras en el juego, abre **Partida → Dos guerras** y quita la pausa. En **Reinos → Guerras**, selecciona una columna o una ciudad. Usa **Diplomacia** para cambiar de gobierno y **Crónica** para recorrer acuerdos y conquistas. Las capas de alianzas, enemigos, conflictos, áreas disputadas y ejércitos son opcionales. Los nombres y las espadas de guerra siguen disponibles sin dibujar rutas.

![Guerras activas en Sauceda](pruebas/estrategia/guerras.png)

## Qué cambió

| Problema observado | Causa | Solución |
|---|---|---|
| Una sola campaña y pocas tropas | Guerra, viaje y comercio compartían un grupo. Había máximos de seis expedicionarios y doce militares locales. | Cada guerra conserva sus propios objetivos y parejas hostiles. Las columnas usan listas independientes. La leva y la producción de armas crecen con la población. |
| Terminar una batalla cerraba la guerra | El reloj de combate también resolvía la campaña. | El combate táctico conserva ventanas de 200 pasos. El resultado alimenta nuevos ataques, retirada, asedio, ocupación o paz. El agotamiento depende de bajas, retiradas y capacidad de abastecimiento. |
| Un aliado podía confundirse con un enemigo | Un bando único no expresa conflictos cruzados. | Las hostilidades se comprueban por pareja de capitales. Se puede intervenir, abandonar una guerra, negociar una paz parcial o cerrar todo el conflicto. Un acuerdo protege a su pareja durante ocho años, primero con tregua. |
| Poses de marcha en reposo | La ruta pendiente se interpretaba como movimiento. | La postura compara las dos últimas posiciones. Una respiración leve actúa sobre la altura con los pies anclados. La mano conserva el agarre al correr. |
| Los cambios de bandera invalidaban geometría | Los colores estaban horneados en cada pieza. | La pintura usa una marca por vértice y un parámetro por instancia. El mismo edificio cambia de color sin perder identidad, reservas, daño ni arquitectura. |
| Reservas incompatibles tras un incendio | Un refugio perdía capacidad con plazas aún asignadas. | La evacuación suma las reservas de todas las aldeas. Un cierre o siniestro vuelve a buscar alojamiento antes de guardar. |

### Decisiones militares y consecuencias

La evaluación trimestral comparte un recuento por aldea. Cada año se revisan alianzas, presiones, suministros, desgaste y tratados. Las órdenes consideran reservas, equipo, tecnología, moral, experiencia, distancia, defensas y frentes ya asignados. La guarnición conserva una reserva en las salidas autónomas. El grupo llega al punto de reunión, consume grano de la aldea y utiliza el camino regional. Los defensores llamados como refuerzos deben llegar antes de luchar. El rango se calcula a partir de experiencia. Un arquero puede dirigir sin cambiar de arma.

La simulación existente de combate sigue decidiendo a quién alcanza un golpe. Los defensores y combatientes tienen prioridad sobre los civiles expuestos. Los menores se evacuan primero. Las herramientas de defensa son temporales. La rendición cambia el ejército y el uniforme de los supervivientes de la ciudad. Si cae la capital, la corte puede trasladarse a otra sede. Si no queda ninguna, se cierran sus hostilidades y queda la crónica. Durante el primer año de ocupación la ciudad se concentra en defenderse. El abastecimiento, la guarnición, el daño y la autonomía determinan su integración o rebelión.

Una ciudad tiene un solo asedio en curso. Distintos objetivos sí admiten operaciones simultáneas, incluso del mismo reino. Los aliados pueden combatir en otros frentes o por relevos. El control se atribuye al ocupante que sostiene el objetivo. Una herida, un repliegue o el final de una orden conservan el equipo personal. El retiro por edad y las bajas mantienen su contabilidad anterior.

### Daño y reconstrucción

El índice de integridad distingue edificios, cultivos, molino y dependencias, torres, patio de armas, puentes y defensas. Hay estados de daño leve, grave, incendio, ruina, reparación y reconstrucción. Una parcela inutilizada deja de crecer y de producir. El almacén alberga la fabricación y entrega de equipo. Un granero inutilizado impide abastecer una salida. Un puente inutilizado interrumpe el despacho de columnas por ese acceso. Las casas dañadas afectan al descanso y a la protección civil. Las reservas y las familias conservan sus referencias.

El fuego dura hasta 90 pasos. Con seguridad y adultos disponibles puede extinguirse antes. Las reparaciones esperan al menos 180 pasos desde el último golpe, descuentan materiales libres y avanzan por intervalos de 60 pasos. El ensayo de ruina de una parcela consumió tres unidades de madera y dos de piedra. La contabilidad regional siguió cuadrando.

| Antes de la transferencia controlada | Después, en la misma posición |
|---|---|
| ![Bandera azul](pruebas/estrategia/antes-bandera.png) | ![Bandera roja](pruebas/estrategia/despues-bandera.png) |

La transición del tinte del suelo se interpola durante varios fotogramas. La prueba de la transferencia en pausa comprueba la sede, la corona territorial, el parámetro de material y la referencia de la malla. El [mapa regional](pruebas/estrategia/mapa.png) se actualiza por sectores aunque se oculten las capas.

### Arte, sonido y rendimiento

Blender 5.3 preparó un esqueleto con torso, hombro, mano, hoja y dos apoyos. [El generador](../tools/blender/poses.py) crea un archivo editable con marcadores y exporta 110 muestras para once gestos. Godot compone los personajes de 32 × 32 píxeles y reutiliza texturas. La muestra 5 marca el contacto o la liberación de la cuerda. La trayectoria conserva el asta sencilla, la punta corta y las colisiones con terreno y puertas. El audio incorpora incendio y rotura al grupo de ocho voces existente. Los efectos lejanos se omiten sin detener la simulación.

[Once gestos](pruebas/estrategia/poses.png) · [Proyectil](pruebas/estrategia/vuelo.png) · [Impacto](pruebas/estrategia/impacto.png) · [Bloqueo](pruebas/estrategia/bloqueo.png) · [Diplomacia](pruebas/estrategia/diplomacia.png)

## Pruebas y evidencia

| Prueba | Resultado |
|---|---|
| [Diplomacia y conquista](pruebas/estrategia/diplomacia.txt) | Seis gobiernos, intervención de tres aliados, uno contra tres independientes, triángulo, dos alianzas, incorporación neutral, dos guerras por reino, paz parcial y colectiva. Se rechazó una doble asignación. Se verificaron el equipo y la especialización de los incorporados. |
| [Campaña completa](pruebas/estrategia/campana-validada.txt) | Se compararon reunión, marcha, combate, proyectil, retirada, asedio, ocupación y transferencia. Cada copia coincidió al cargar y tras avanzar otros 640 pasos. |
| [Ejército](pruebas/estrategia/ejercito.txt) y [poses](pruebas/estrategia/poses.txt) | Trece vecinos protegidos, seis menores, defensa espontánea, herramientas, heridos, ascensos, mantenimiento del equipo y control de poses. |
| [Interfaz](pruebas/estrategia/interfaz-final.txt) y [escena de combate](pruebas/estrategia/escena.txt) | Prueba con Vulkan, menús por clic, pausa, cambio de frente, seguimiento, archivo, banderas y ejemplo. La escena anterior registró 21 pasos con flecha, 26 con bloqueo y 32 impactos con daño. |
| [Velocidades](pruebas/estrategia/velocidades-final.txt) y [reinicio](pruebas/estrategia/reinicio.txt) | Las cinco velocidades llegaron al mismo estado binario tras 180 pasos. El ejecutable abrió el guardado con dos guerras en dos procesos independientes y rotó la copia automática. |
| [Semilla 31415](pruebas/estrategia/valle-31415-175.txt) y [semilla 31416](pruebas/estrategia/valle-31416.txt) | Durante el desarrollo se simularon 175 y 145 años en valles de 192 m. El primer corte a 150 años detectó una colonia fundada en el paso 52534 sin cosecha aún. Al ampliar el horizonte llegó a cosechar. El primer valle registró 23 trueques, dos conquistas y dos independencias. El segundo registró 21 trueques. |
| [Recursos](pruebas/estrategia/rendimiento.txt) | Recuperación de 1.000 llegadas adicionales, identidades, captura incremental y reservas. |

Los ensayos controlados permiten forzar relaciones o una transferencia para aislar sus efectos. El ensayo de campaña declara el conflicto inicial y deja las siguientes operaciones y el resultado a la simulación. Las pruebas de los valles parten de una semilla sin imponer una conquista.

## Rendimiento de Windows

Se usaron Godot 4.6.3, Vulkan Forward+, Core i5-12450H con 12 procesadores lógicos y GeForce RTX 2050. La ventana medía 1536 × 864 y el lienzo interno 768 × 432. Se midieron cinco segundos después de dos segundos de preparación, sin sincronización vertical. Las dos primeras columnas de resultados usan la misma batalla de la fase 16.3. La tercera usa el [ejemplo nuevo](../examples/estrategia.sav) con dos guerras.

| Velocidad | 16.3 FPS | 16.3 p99 ms | 16.4 FPS | 16.4 p99 ms | Dos guerras FPS | Dos guerras p99 ms | Fotogramas > 16,67 ms con dos guerras |
|---|---:|---:|---:|---:|---:|---:|---:|
| ×1 | 219,7 | 16,82 | 397,1 | 5,77 | 337,1 | 6,89 | 0 |
| ×2 | 384,4 | 6,33 | 396,5 | 5,92 | 309,7 | 7,29 | 2 |
| ×3 | 364,3 | 6,72 | 379,9 | 6,65 | 299,3 | 7,59 | 6 |
| ×4 | 335,2 | 8,22 | 358,2 | 7,05 | 303,4 | 8,10 | 9 |
| ×5 | 340,8 | 8,25 | 354,8 | 7,74 | 293,4 | 8,26 | 10 |

El percentil 99 indica el tiempo que no superó el 99 % de los fotogramas. La referencia de 16.3 a ×1 contiene un fotograma atípico de 2.683,84 ms y avanzó menos pasos. Esa diferencia impide atribuir la mejora a una sola optimización. En una pasada preliminar de 16.4 con dos guerras, ×5 dio 247,9 FPS y p99 de 13,51 ms. En la compilación final, el máximo de esa velocidad fue 20,98 ms. Estas corridas breves superan el objetivo medio de 60 FPS, con picos ocasionales.

| Dos guerras | CPU media del proceso | GPU media total | RAM máxima MiB | VRAM máxima total MiB | GPU máxima °C | IA estratégica ms | Frentes ms | Búsqueda de rutas ms | Animación de combate ms/fotograma |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| ×1 | 9,28 % | 43,00 % | 643 | 627 | 59 | 0,108 | 26,41 | 14,58 | 0,279 |
| ×2 | 9,17 % | 32,14 % | 648 | 627 | 60 | 0,265 | 47,16 | 25,00 | 0,286 |
| ×3 | 9,68 % | 35,50 % | 648 | 627 | 60 | 0,279 | 68,34 | 32,60 | 0,285 |
| ×4 | 9,32 % | 33,43 % | 648 | 627 | 60 | 0,409 | 82,20 | 37,32 | 0,262 |
| ×5 | 9,26 % | 36,83 % | 650 | 627 | 60 | 0,396 | 98,75 | 41,34 | 0,265 |

La escena registró 145 habitantes, entre 57 y 58 animales vivos, 38 militares, 22 combatientes visibles como máximo, tres proyectiles simultáneos y un pico de 40 indicadores y partículas. A ×5 se iniciaron 140 sonidos. Los tiempos de IA, frentes y búsquedas se acumulan durante la ventana. Pueden solaparse. La preparación de poses y efectos se mide en CPU y excluye el tiempo de ejecución del shader. Los contadores de rutas cubren las búsquedas locales y de expedición.

El [registro de hardware](pruebas/estrategia/hardware.csv) cruza los procesos de las pasadas con muestras de Windows y `nvidia-smi`. Hay entre seis y ocho muestras por proceso, incluido el arranque. La CPU se normaliza a 12 procesadores lógicos y la RAM es el conjunto de trabajo. La GPU y la VRAM incluyen el resto del escritorio. La zona ACPI TZ01 se conserva por separado. La temperatura de los núcleos de la CPU no estuvo disponible. La medición de hardware sirve como referencia aproximada.

### Escala táctica

El primer ensayo mostró que buscar rivales y separar combatientes en cada paso resultaba caro. Se agrupan posiciones en celdas de cuatro metros y se comparten consultas vecinales. En formaciones de más de 40 combatientes se escalonan las decisiones. El contacto del arma, el vuelo y los impactos conservan el reloj de 10 Hz.

| Soldados | Media inicial ms/paso | Media optimizada ms/paso | p95 optimizado ms | Proyectiles simultáneos |
|---:|---:|---:|---:|---:|
| 20 | 0,48 | 0,49 | 0,91 | 3 |
| 50 | 2,52 | 1,57 | 2,64 | 8 |
| 100 | 7,08 | 3,86 | 5,78 | 11 |
| 250 | 28,08 | 9,42 | 13,55 | 18 |
| 500 | 64,90 | 20,04 | 31,17 | 20 |
| 1.000 | 113,79 | 37,28 | 49,53 | 24 |

[Primera pasada](pruebas/estrategia/formaciones-base.txt) · [Pasada optimizada](pruebas/estrategia/formaciones.txt). El ensayo sintético ejecutó 80 pasos por tamaño con 60 pasos medidos después de la aproximación. Aisló el combate sin renderizado, economía ni transporte. A ×5 hay 20 ms de tiempo real por paso de 100 ms simulado. Con 500 o 1.000 soldados simultáneos el presupuesto se agota o se supera con la táctica sola. Queda pendiente medir y optimizar esas escalas en una partida completa y prolongada.

## Límites y continuación

- Cada ciudad admite una fuerza asaltante a la vez. Queda pendiente reunir varias columnas de distintas banderas en una única batalla por la misma puerta. Las campañas usan caminos terrestres disponibles. El modelo actual no incluye desembarcos militares, caballería montada, castillos independientes ni máquinas de asedio.
- El taller y el depósito representan la herrería y el arsenal. La fortificación comparte el daño de puerta y muralla. El puente inutilizado impide despachar columnas por el acceso, pero los peatones aún pueden cruzar. La reconstrucción usa disponibilidad de vecinos y materiales sin asignar un albañil individual a cada ruina.
- El retiro de una columna, la rendición y la integración tienen efectos reales. Los prisioneros y los campos de custodia quedan para una ampliación. Las guerras de versiones antiguas ya en marcha concluyen con las reglas con las que se guardaron.
- El panel registra daños como incidentes. Su barra resume la fase más avanzada y el control de ocupación. El recuento histórico de efectivos en pie refleja la población actual. Conviene separar las instantáneas históricas y perfilar el tamaño del archivo en partidas de muchas generaciones.

## Código y reproducción

Se añadieron `simulation/conflicts.gd`, `strategy.gd`, `damage.gd`, `render/strategy_panel.gd`, `rig.gd`, `tools/blender/poses.py` y `examples/estrategia.sav`. Se ampliaron los módulos existentes de rutas, política, guarnición, tecnología, distritos, molienda, defensa, evacuación, escaramuzas, población, seguimiento, arte de edificios, shaders, sonido y persistencia. Se reutilizan el registro regional, las identidades de los habitantes, el terreno, la economía, la navegación, el Atlas y el escritor incremental. [Arquitectura y hoja de ruta](ARQUITECTURA.md) · [Formato de partida](PARTIDAS.md).

Con Godot en el PATH, desde la raíz del proyecto, se pueden repetir las pruebas principales. El ensayo de campaña genera los archivos de trabajo que utiliza la prueba visual. La opción `--example` de esa prueba se reserva para regenerar la copia de demostración.

```powershell
godot --headless --path . --script res://tests/poses.gd
godot --headless --path . --script res://tests/army.gd
godot --headless --path . --script res://tests/diplomacy.gd
godot --headless --path . --script res://tests/strategic_war.gd
godot --headless --path . --script res://tests/strategy_speed.gd
godot --headless --path . --script res://tests/formations.gd
godot --path . --script res://tests/strategy_scene.gd
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
& .\tests\restart.ps1 -Strategy
& .\build\CuencaDelAmbar.exe -- --benchmark=5 --benchmark-strategy=5
```

Para repetir el escenario anterior se usa `--benchmark-army=5`. Los sufijos del 1 al 5 corresponden a las cinco velocidades. El hash SHA-256 de la exportación final de Windows es `5E10E5AE44D46EB022D336E59FFB708B9C13B12F0877BE098F1B49CE9FD1CE81`.
