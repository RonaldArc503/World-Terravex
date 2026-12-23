# El paisaje de Cuenca del Ámbar

[Comparador de 18 escenas](pruebas/paisaje/comparar.html) · [Recorrido con sonido, 46 segundos](pruebas/paisaje/recorrido.mp4)

Abre el comparador local y arrastra la línea sobre la imagen. Las dos mitades proceden de Godot 4.6.3 con la misma partida, hora y cámara. El vídeo recorre un **mundo recién generado** con la misma semilla. La Bomba Zar aparece en el segundo 23 y la recuperación acelerada empieza en el 33.

![La garganta, con dos saltos de agua y bosque mixto](pruebas/paisaje/nuevo/sierra.png)

## Cómo encontrar la garganta

En **F9 → Nueva partida**, introduce la semilla **421**. El ensayo usó 192 m de lado, un río, un lago, 60 animales, 45 de llanuras, 25 de ondulaciones, 20 de colinas y 18 de montañas. El segundo salto está cerca de X −3, Z −40. Las semillas mantienen sus opciones habituales, incluidas las llanuras sin montañas. La prueba automatizada admite valores intermedios aunque el formulario use saltos de cinco.

## Qué cambió

**A · La región de prueba.** La imagen de la Bomba Zar sirvió para localizar el exceso de manchas y humo opaco. Las dos vistas del río guiaron la forma de los bordes, las masas de hojas y las zonas de agua tranquila. En las capturas iniciales del juego, un umbral de distancia dibujaba una franja blanca a lo largo del cauce. La textura de hierba sumaba puntos amarillos a manchas de luz y el sombreado de las nubes reforzaba el contraste.

El nuevo material combina oliva, tierra y arena según humedad y distancia al agua. Proyecta la piedra según la orientación de cada cara. La luz solar, las sombras móviles y una oclusión ambiental más suave modelan el relieve. Los acantilados tienen secciones asimétricas con bisel y musgo. Los salientes siguen las pendientes sin escribir en alturas, navegación ni colisiones. Son elementos visuales y se distinguen de los depósitos extraíbles.

**B · Naturaleza.** Las copas y la vegetación baja siguen siendo ilustraciones procedurales orientadas hacia la cámara en el mundo 3D. Se trabajó en Godot, donde se generan las siluetas y las mallas. No se necesitaron modelos de Blender. Los frutos cambian con las existencias del árbol. La hierba, los helechos, las flores, las espadañas y las ramas comparten un atlas. El viento inclina los tallos y desprende hojas ocasionales. El mapa antiguo conserva sus 4.301 árboles. El nuevo agrupa especies según clima y proximidad al río y empezó con 4.383.

El agua usa la profundidad real de la escena para las transparencias y la espuma. A la superficie continua del cauce se suman láminas curvas de distinto alcance, salpicaduras y neblina. El sonido de cascada existente se mantiene con atenuación de 3 a 26 m y reducción al alejar la vista.

**C · Destrucción y recuperación.** El mapa de ceniza separa intensidad del impacto y tiempo restante. El sombreado recupera el perfil original a partir de la duración guardada. En huellas superpuestas la intensidad se aproxima a partir de celdas vecinas. El radio, los daños, las reservas y las fechas de rebrote siguen en la simulación. El humo usa transparencias con bordes irregulares y las llamas pierden altura y opacidad al agotarse el combustible.

| Mismo encuadre | Antes | Después |
|---|---|---|
| Bosque | [Original](pruebas/paisaje/antes/bosque.png) | [Actual](pruebas/paisaje/despues/bosque.png) |
| Pradera | [Original](pruebas/paisaje/antes/pradera.png) | [Actual](pruebas/paisaje/despues/pradera.png) |
| Manzano | [Original](pruebas/paisaje/antes/fruta.png) | [Actual](pruebas/paisaje/despues/fruta.png) |
| Cascada | [Original](pruebas/paisaje/antes/cascada.png) | [Actual](pruebas/paisaje/despues/cascada.png) |
| Ribera | [Original](pruebas/paisaje/antes/ribera.png) | [Actual](pruebas/paisaje/despues/ribera.png) |
| Sierra | [Original](pruebas/paisaje/antes/sierra.png) | [Actual](pruebas/paisaje/despues/sierra.png) |
| Vista lejana | [Original](pruebas/paisaje/antes/valle.png) | [Actual](pruebas/paisaje/despues/valle.png) |
| Lluvia | [Original](pruebas/paisaje/antes/lluvia.png) | [Actual](pruebas/paisaje/despues/lluvia.png) |
| Noche | [Original](pruebas/paisaje/antes/noche.png) | [Actual](pruebas/paisaje/despues/noche.png) |
| Humo | [Original](pruebas/paisaje/antes/humo.png) | [Actual](pruebas/paisaje/despues/humo.png) |
| Terreno devastado | [Original](pruebas/paisaje/antes/impacto.png) | [Actual](pruebas/paisaje/despues/impacto.png) |

![Cenizas localizadas, arena y suelo seco](pruebas/paisaje/despues/impacto.png)

En la partida testigo la Bomba Zar afectó a 723 árboles. Quedaban 4.513 celdas en recuperación en el [año 2](pruebas/paisaje/despues/recuperacion-2.png), 1.130 en el [año 4](pruebas/paisaje/despues/recuperacion-4.png) y ninguna en el [año 6](pruebas/paisaje/despues/recuperacion-6.png). Los árboles siguen creciendo después de recuperarse el suelo. [Bosque en el año 8](pruebas/paisaje/despues/recuperacion-8.png).

También se revisaron una [llanura sin río](pruebas/paisaje/biomas/llanura.png), un [lago independiente](pruebas/paisaje/biomas/lago.png), [tres cauces](pruebas/paisaje/biomas/tres-rios.png) y la [aldea de los molinos](pruebas/paisaje/biomas/aldea.png).

## D · Rendimiento y estabilidad

Godot 4.6.3, Forward+ con Vulkan, NVIDIA GeForce RTX 2050. Ventana de 1.536 × 864 y resolución interna de 768 × 432. Cada pasada restauró [la misma partida](pruebas/paisaje/421.bin) con 4.301 árboles, 60 animales y cero habitantes. Se mantuvo el mismo orden de escenas, cámara y simulación a ×1. Se dejaron 75 fotogramas de calentamiento y se midieron 600 por vista, 2.400 por versión. El reloj de la simulación avanza 1/60 s por fotograma. La prueba desactiva VSync y el límite de FPS. El juego conserva su límite de 60.

| Vista | FPS antes | FPS después | Media en ms antes → después | P95 en ms antes → después | Llamadas por cuadro antes → después |
|---|---:|---:|---:|---:|---:|
| Ribera | 388,27 | 402,49 | 2,58 → 2,48 | 4,25 → 4,68 | 819 → 474 |
| Bosque | 331,88 | 370,22 | 3,01 → 2,70 | 4,75 → 4,98 | 1.486 → 884 |
| Vista lejana | 699,66 | 661,11 | 1,43 → 1,51 | 3,00 → 3,44 | 48 → 74 |
| Bomba Zar | 235,14 | 236,61 | 4,25 → 4,23 | 6,78 → 7,91 | 1.891 → 1.150 |
| **Conjunto** | **354,90** | **366,15** | **2,82 → 2,73** | **5,40 → 5,38** | **1.061 → 645** |

El P95 es el tiempo que no superó el 95 % de los fotogramas. Los FPS del conjunto se calculan dividiendo el total de fotogramas por el tiempo acumulado. El P99 global subió de 9,92 a 13,97 ms. Durante la Bomba Zar el peor cuadro pasó de 25,70 a 35,32 ms. Hubo tirones puntuales. La lejanía conserva una malla simplificada de los salientes de roca, con algo más de geometría que antes.

| Contador | Media anterior | Media nueva | Pico anterior | Pico nuevo |
|---|---:|---:|---:|---:|
| CPU del proceso | 10,16 % | 9,52 % | 13,25 % | 10,97 % |
| RAM residente | 774 MiB | 791 MiB | 782 MiB | 800 MiB |
| GPU | 69,1 % | 55,6 % | 84 % | 71 % |
| VRAM del dispositivo | 1.027 MiB | 1.004 MiB | 1.027 MiB | 1.005 MiB |
| Temperatura GPU | 58,3 °C | 56,9 °C | 59 °C | 58 °C |

Hay 15 muestras de hardware por versión entre el comienzo de la primera escena y el fin de la cuarta, incluidas las transiciones. La CPU se divide entre los procesadores lógicos del equipo. NVIDIA mide toda la tarjeta. Esta prueba corta en el motor permite comparar la carga de dibujo. La temperatura no alcanzó necesariamente un régimen estable y las cifras pueden variar con otras aplicaciones. No se hizo una prueba térmica de larga duración.

- Datos anteriores de [fotogramas](pruebas/paisaje/perf-antes/frames.csv), [equipo](pruebas/paisaje/perf-antes/hardware.csv) y [reloj de simulación](pruebas/paisaje/perf-antes/godot.txt).
- Datos nuevos de [fotogramas](pruebas/paisaje/perf-despues/frames.csv), [equipo](pruebas/paisaje/perf-despues/hardware.csv) y [reloj de simulación](pruebas/paisaje/perf-despues/godot.txt).

### Pruebas adicionales

- [Guardado y Atlas](pruebas/paisaje/pruebas/qa-save_session.txt). Cero píxeles distintos tras recargar la escena. Los [13 ejemplos](pruebas/paisaje/pruebas/qa-art_compatibility.txt) conservaron el balance y avanzaron 60 pasos idénticos después de otra serialización. Se verificaron las intensidades en las 4.513 celdas de la Bomba Zar, las 441 de la nuclear y las 613 del agujero negro por separado.
- [Mapa de 384 m](pruebas/paisaje/pruebas/qa-world_lod.txt). Al comparar el mismo plano lejano, el nivel simplificado redujo las llamadas de 1.321 a 136 y las primitivas de 845.751 a 109.889. El cambio de zoom conservó el estado serializado.
- [Cosecha, tala, cantera, siembra y seguimiento](pruebas/paisaje/pruebas/qa-eco_scene.txt), [navegación y ecosistema](pruebas/paisaje/pruebas/test-ecology.txt), [geografía](pruebas/paisaje/pruebas/test-geography.txt) y [mapas de cero a tres ríos](pruebas/paisaje/pruebas/test-landscapes.txt).
- [Clima y truenos](pruebas/paisaje/pruebas/qa-weather_scene.txt), [incendios](pruebas/paisaje/pruebas/test-fire_risk.txt), [mapa político](pruebas/paisaje/pruebas/qa-world_map.txt), [poderes](pruebas/paisaje/pruebas/qa-powers_scene.txt) y [recarga durante el impacto y el rebrote](pruebas/paisaje/pruebas/test-power_recovery.txt).
- [Carga de efectos](pruebas/paisaje/pruebas/qa-shock_stress.txt). Se partió de 3.000 habitantes en pausa. Tras el Eclipse quedaron 1.500 y se lanzaron tres poderes juntos. Esa segunda secuencia alcanzó 130,7 FPS de media, con P95 de 24,18 ms y un máximo de 34,73 ms. Es un ensayo de efectos independiente de la comparación de paisaje.
- [Captura del ejecutable](pruebas/paisaje/windows.png) con la semilla 421 y [arranque normal](pruebas/paisaje/pruebas/windows.txt) con un perfil de prueba. Windows x64, paquete incorporado. SHA-256 del ejecutable `8C01051CE1F48558B6D9512030F9BF5AA2F1A2C3932955836AA1C8E87C2FD25D`.

### Reproducción local

Desde la raíz del proyecto, usa la ruta del ejecutable de Godot 4.6.3 en `$godot`. La carpeta `build/lab/arte` recibe las capturas y mediciones. El vídeo se grabó con Movie Maker a 30 FPS, se descartó el cierre del motor y se duplicó cada píxel por vecino más próximo al codificar en H.264 con audio AAC.

```powershell
& $godot --path . --resolution 1536x864 -s tests/landscape_art.gd -- despues
& $godot --path . --resolution 1536x864 -s tests/landscape_art.gd -- nuevo
& $godot --path . --resolution 1536x864 -s tests/landscape_art.gd -- biomas
& $godot --headless --path . -s tests/art_compatibility.gd
& .\tests\medir_paisaje.ps1 -Godot $godot -Mode perf-despues
& $godot --path . --write-movie build/lab/arte/tour.avi --fixed-fps 30 -s tests/landscape_art.gd -- video
```

La copia local previa está en `build/antes-paisaje`. Para repetir la medición antigua en otra carpeta, extrae allí `fuentes.zip`, copia los dos archivos de prueba de paisaje de la versión nueva e importa el proyecto. Ejecuta el modo `antes` para crear la partida testigo y luego `perf-antes` con el mismo equipo y resolución.
