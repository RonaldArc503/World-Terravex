# Impactos y Eclipse mundial · etapa 7d

En **Armas → Poderes**, elige el poder, señala el punto del mapa y haz clic. **Esc** suelta la herramienta. Puedes ver la caída y la onda en pausa. Para que el terreno se regenere, deja avanzar el calendario.

[Ver la Zar anterior de 112 casillas](pruebas/cuenca/reino.mp4) · [Ver cómo se llenan los cráteres](pruebas/cuenca/agua.mp4) · [Zar en vuelo](pruebas/impacto/zar.png) · [Nuclear en vuelo](pruebas/impacto/nuclear.png) · [Expansión imperial](PODERES.md)

| Poder | Alcance | Secuencia |
|---|---:|---|
| Bomba Zar | 77 casillas | El anillo dorado indica el cráter de hasta 22 casillas de radio. La onda llega al borde a los 4 s y la nube se disipa a los 8 s. |
| Bomba nuclear | 12 casillas | Cuerpo azul y dorado de 1,32 casillas. El fuego se concentra alrededor del impacto. La onda alcanza el borde en 0,91 s y allí también derriba estructuras. |
| Agujero negro | 14 casillas | Disco de acreción, giro y arrastre de las figuras hacia el centro. |
| Guantelete del Eclipse | Mundial | Acumulación de energía, chasquido, destello y desintegración escalonada. |

[Apuntado de 77 casillas](pruebas/adoquin/alcance.png) · [Onda junto a la ribera](pruebas/adoquin/onda.png) · [Cráter inundado](pruebas/adoquin/huella.png)

## Explosiones en pixel art 2.5D

La llamarada se abre en puntas, levanta una nube de humo y lanza chispas en arcos. El polvo queda cerca del suelo mientras el humo asciende y se dispersa. El fuego y el humo tienen una paleta limitada y contornos escalonados. Las capas ocupan posiciones en el mundo 3D y respetan la profundidad de los edificios.

La Zar forma una copa ancha sobre una columna de fuego. El halo dorado se abre en el aire y se deshace en arcos. El anillo que avanza por el suelo marca el daño. A los 1,72 s ha recorrido 45 de las 77 casillas. La [prueba de sincronización](pruebas/adoquin/destruccion.txt) comprueba que la onda alcanza la casilla 77 y deja intacta la 78. Al recargar una partida antigua, los lanzamientos en curso conservan su radio original de 38 o 112 casillas.

En la prueba de Asedio, el impacto derribó las 143 estructuras que tocaban el círculo y dejó en pie las dos exteriores. En la [prueba de recuperación en Molinos](pruebas/adoquin/recuperacion.txt), de las 18.605 casillas con ceniza quedaban 6.321 tras 1.350 pasos. A los 2.100 pasos se habían recuperado todas.

## Cráteres, ríos y lagos

Al llegar al borde del cráter, el impacto hunde el centro y levanta un reborde irregular. La onda genera espuma en ríos y lagos dentro de su alcance. El cambio permanente del cauce se limita a las depresiones comunicadas con una orilla. El agua avanza desde allí a través de las casillas que quedaron por debajo del nivel local. En [Molinos](pruebas/cuenca/molinos.png), el río ganó 484 casillas. En el [lago interior](pruebas/cuenca/lago.png) se inundaron 591. El [cráter aislado](pruebas/cuenca/seco.png) quedó seco.

La [prueba de cráteres con el radio de 77 casillas](pruebas/adoquin/crateres.txt) verifica el llenado, la unión de impactos, el bloqueo de rutas, la recuperación pasados 2.100 pasos y la recarga desde disco. Se conserva la forma de las orillas incluso cuando desaparece la ceniza. El modelo utiliza el agua superficial del mapa.

## Referencias de la versión de 112 casillas

En la [vista de alcance anterior](pruebas/cuenca/radio.png), el anillo exterior indica la distancia máxima de destrucción. Al lanzar la Zar [en pleno cauce](pruebas/cuenca/onda.png), la onda alcanzó ambas orillas y [el río se ensanchó](pruebas/cuenca/cauce.png) en [398 casillas](pruebas/cuenca/cauce.txt).

| Misma cámara y partida de Molinos | Versión anterior | Nueva animación |
|---|---|---|
| Bomba Zar | [Versión de 38 casillas](pruebas/zar/zar.mp4) | [Vista del reino](pruebas/cuenca/reino.mp4) · [Entrada del agua](pruebas/cuenca/agua.mp4) |
| Bomba nuclear | [Antes](pruebas/estallido/nuclear-antes.png) | [Fuego](pruebas/estallido/nuclear.png) |

En la [partida de asedio](pruebas/cuenca/escena.txt), un impacto cerca del centro alcanzó las cuatro ciudades y destruyó sus 145 estructuras. La onda se detiene en el límite de su radio aunque el reino tenga otros asentamientos más lejanos. También se probó el [lanzamiento desde el menú](pruebas/cuenca/menu.txt), la [recuperación del terreno](pruebas/cuenca/recuperacion.txt) y la [carga con tres poderes simultáneos](pruebas/cuenca/carga.txt).

## Destrucción de ciudades

Las siguientes capturas documentan la versión de 38 casillas. También puedes comparar la [ciudad antes del impacto](pruebas/cuenca/reino-antes.png) y [las cuatro ciudades tras la onda de 112 casillas](pruebas/cuenca/reino.png).

[Ver el impacto con sonido](pruebas/ruinas/ciudad.mp4) · [Ciudad inicial](pruebas/ruinas/despues-ciudad.png) · [Restos de la versión anterior](pruebas/ruinas/antes-impacto.png) · [Resultado actual](pruebas/ruinas/despues-impacto.png)

La onda derriba las obras y los edificios que toca. Tras el derrumbe se ven pequeños restos de madera y piedra, y desaparecen los cimientos, los surcos, las cercas y los faroles. El contador recoge los edificios destruidos durante cada impacto. Una segunda explosión sobre las mismas ruinas puede marcar cero.

En la [prueba visual de Molinos](pruebas/ruinas/escena.txt), la Zar alcanzó 35 estructuras. Quedaron 12 fragmentos dispersos. Se revisaron [el detalle](pruebas/ruinas/despues-detalle.png), [la vista lejana](pruebas/ruinas/despues-lejos.png), [la noche](pruebas/ruinas/despues-noche.png), [la partida recargada](pruebas/ruinas/despues-recarga.png) y [el terreno tras 2.100 pasos](pruebas/ruinas/despues-regeneracion.png). El suelo vuelve a cubrirse de hierba y las construcciones necesitan una reconstrucción financiada por la aldea.

En la [prueba con cuatro ciudades](pruebas/ruinas/simulacion.txt) quedaron 96 estructuras intactas fuera de la onda y ninguna en pie dentro. En otro escenario, la nuclear alcanzó 12 estructuras y dejó 23 fuera de su radio.

## Escala y movimiento

Los modelos de Blender se reconstruyen con `tools/blender/powers.py`. Los perfiles escalonados, los paneles de color y las aletas se proyectan a la resolución interna del juego. El zoom cambia la altura de entrada, con un máximo de 18 casillas. La longitud de cada bomba permanece fija respecto a las casas. El descenso dura 2,10 s, empieza casi horizontal y gana velocidad e inclinación. La sombra sigue el relieve y se concentra al acercarse al suelo. La estela se orienta con el vuelo.

La onda se calcula desde el contacto. Los arcos de luz, el polvo y los daños por franjas comparten la progresión de la onda. La cámara vibra menos lejos del impacto. Los edificios sueltan fragmentos de madera y piedra. Los árboles se inclinan, caen y dejan restos carbonizados. El terreno recuerda los plazos de recuperación y las especies de árbol. Las zonas de suelo apto vuelven a poblarse gradualmente.

Las reacciones parten del aspecto de cada personaje. Hay empuje por explosión, sacudida por rayo, brasas por incendio, pérdida de equilibrio en combate, absorción y desintegración en píxeles. La representación es estilizada. Las bajas actualizan la simulación aunque el jugador mire otra región. También se corrigió la devolución de la captura cuando se pierde un pescador de regreso al puerto.

## Población, carga y continuidad

El Eclipse toma una sola muestra aleatoria sin reemplazo de todos los habitantes vivos al chasquear. Se redondea hacia abajo la cantidad que desaparece. Cada reino puede perder una proporción diferente. Se conservan fauna, viviendas, suelo y vegetación. Los supervivientes cercanos pueden mostrar una señal de sobresalto. El guardado conserva la selección y el progreso de aplicación.

Los efectos comparten un presupuesto de 24 bajas humanas por actualización. Con mucha población concentrada, el procesamiento de bajas puede prolongarse más que el frente visual. Las formaciones se actualizan por grupos. Las figuras próximas reutilizan hasta 144 planos texturizados y los escombros comparten 2.304 instancias. Se reduce el detalle con la distancia y con varios efectos. La cámara y el estado de las aldeas determinan cuándo se pueden reutilizar los grupos de personajes en pausa. En aglomeraciones se muestra una selección de reacciones.

## Sonido

Se escucharon los dos originales MP3 a 48 kHz. De **cayendo bomba.mp3** (2,48 s) se conservó el tramo 0,135–2,235 s, ajustando los silencios al vuelo. De **Bomba Zar sonido.mp3** (30 s), con varios estallidos, se utilizó el primer impacto hasta 7,63 s con salida gradual. Ambos se integraron en el juego como WAV mono de 48 kHz, en `audio/descenso.wav` y `audio/detonacion.wav`.

El sonido de impacto y el inicio del destello se disparan al cruzar el mismo instante de la secuencia. La Zar mantiene el tono de la grabación. La nuclear usa la misma toma con reproducción a ×1,28 y menor ganancia. Hay doce canales reutilizables, paneo según la cámara, atenuación por distancia, reducción de nivel al coincidir varias fuentes y limitador de mezcla. Se controlan en **Sonido → Combate** y mediante el volumen general.

## Pruebas históricas en Godot 4.6.3

- [Grabación desde el menú](pruebas/impacto/pelicula.txt) con `tests/powers_scene.gd -- --movie`. La aldea inicial se recupera antes de cada poder. La recuperación de la Zar avanza 20 pasos por fotograma. Se incluyen un rayo en primer plano y tres poderes simultáneos.
- [Eclipse en cuatro reinos](pruebas/impacto/eclipse3.txt) con `tests/eclipse.gd`. De 501 habitantes quedaron 251 y de 3.500 quedaron 1.750. Se comprobó la integridad del entorno, el guardado durante la desintegración y la continuación de cuatro campañas anteriores.
- [Regeneración](pruebas/impacto/onda2.txt) con `tests/power_recovery.gd`. La Zar afectó a 500 habitantes, 35 construcciones y 325 árboles. De las 4.513 casillas con ceniza quedaban 1.560 tras 1.350 pasos. A los 2.100 se habían recuperado todas. Se cargaron partidas durante el vuelo, la onda y la recuperación.
- [Carga gráfica](pruebas/impacto/stress3.txt) con `tests/shock_stress.gd`. En una RTX 2050 con Vulkan, ventana de 1.536 × 864 e imagen interna de 768 × 432, la escena en pausa con 3.000 habitantes registró 146,6 FPS de referencia. Se midieron 76,2 FPS de media durante el Eclipse y 91,0 FPS al lanzar tres poderes juntos sobre los 1.500 supervivientes. El percentil 95 fue de 30,32 y 23,32 ms respectivamente. Hubo fotogramas de hasta 76,85 y 48,26 ms. La prueba aísla los efectos en pausa y no mide 3.000 habitantes avanzando a ×5.
- [Muestreo durante la carga gráfica](pruebas/impacto/stress3.csv). Se registraron 37,56 s de CPU acumulados en 30,77 s de muestreo, hasta 1.091 MiB de RAM del proceso, 98 % de uso de GPU, 578 MiB de VRAM total y 45 °C. Godot registró hasta 115,66 MiB de memoria de vídeo propia en las dos muestras con efectos.
- [Campañas, bosques y migraciones](pruebas/impacto/impacto2.txt) con `tests/imperial_powers.gd`. En pleno asedio la Zar causó 61 bajas y dañó 52 edificios. La partida se recuperó y siguió avanzando. Se probó la regeneración de árboles tras cada uno de los tres poderes locales.
- Se escucharon las caídas y las detonaciones de la grabación final. En la primera caída, el primer fotograma del destello está en torno a 3,63 s y la detonación se oye a los 3,64 s. La mezcla del vídeo registró un máximo de −11,1 dBFS. [Ver la onda](pruebas/impacto/onda.png).

## Ejecutable de Windows

Se verificó que el paquete incluye las dos grabaciones y los modelos importados. La copia anterior se conserva como `build/CuencaDelAmbar_poderes.exe`.

La [prueba del ejecutable](pruebas/impacto/prueba-impacto.json) de 20 segundos a ×5, con dos guerras y 146 habitantes al terminar, registró 75,05 FPS de media, 40,17 ms en el percentil 95 y 130,05 ms de máximo. El [muestreo del proceso y la GPU](pruebas/impacto/mon-impacto.csv) registró 133,36 s de CPU acumulados incluyendo el arranque, hasta 1.065 MiB de RAM del proceso, 79 % de uso de GPU, 578 MiB de memoria de vídeo total y 42 °C. Godot indicó 99,26 MiB propios.

Se repitió la prueba por separado con las dos versiones, sin grabación ni muestreo externo. Las dos terminaron en el paso 117.816 con 158 habitantes. La medición corresponde al escenario de estrategia a ×5. El coste de los poderes se midió aparte en la escena en pausa.

| Versión | FPS medios | P95 por fotograma | P99 por fotograma |
|---|---:|---:|---:|
| [Anterior](pruebas/impacto/poderes-aislado.json) | 116,51 | 21,53 ms | 46,59 ms |
| [Actual](pruebas/impacto/impacto-aislado.json) | 124,67 | 22,05 ms | 46,05 ms |

Hubo variaciones entre ejecuciones. Las dos versiones superaron ocasionalmente el presupuesto de 16,67 ms para 60 FPS.
