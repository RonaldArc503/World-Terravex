# Fase 14 · Barrios y defensa

## Visitar la aldea

Abre **Partida → Ejemplo de barrios**. Se crea una copia independiente y en pausa. En el patio de Ámbar hay un arquero y un caballero entrenando. En esta aldea de 81 habitantes ya funcionan cuatro pozos y todavía faltan camas. Pulsa **▶** para seguir la construcción. En esta partida concreta, a ×4 aparecen dos torres en unos 28 segundos de simulación.

![Entrenamiento de los vecinos](pruebas/barrios/patio.png)

En **Aldea → Barrios y defensa** se puede cambiar de población, ir a la última vivienda y recorrer pozos y torres. La columna **En uso** cuenta a quienes llevan el arma en ese momento durante una práctica o campaña. **Arsenal total** incluye tanto el equipo prestado como el almacenado. Pulsa **Ejércitos** y después **Seguir** durante una campaña para acompañar a las tropas.

## Cómo se reparte la población

- Al caminar o decidir dónde comer, los vecinos toman como referencia las puertas de las viviendas y los accesos a los campos. Al elegir una fuente de agua consideran el trayecto, la gente presente y los viajeros que ya van hacia allí. El agua se usa para beber y para llenar los cubos de riego.
- A partir de 24 residentes, el planificador da preferencia a una franja exterior cuyo radio aumenta con la población. Puede reutilizar lugares de paso antiguos. Se mantienen libres los accesos, los puentes, el patio y las rutas regionales. Se descartan solares que corten el acceso a terreno transitable.
- Cuando faltan más de cinco camas y ya existen los edificios básicos se pueden emprender dos obras de vivienda a la vez. La aldea intercala la apertura de campos y la construcción de casas. Cada vivienda terminada después de las cuatro primeras amplía el almacenamiento de cereal en seis unidades.
- El lugar indicado al añadir un humano sigue siendo su punto de llegada. Si se añaden muchos con la partida en pausa se superponen hasta que se reanude el juego. El crecimiento depende del suelo, la mano de obra y los recursos disponibles. Las reuniones, el trabajo colectivo y las entregas todavía pueden concentrar vecinos temporalmente.

| Justo al incorporar a 64 vecinos | Tras 900 pasos de simulación |
| --- | --- |
| ![Llegadas a la plaza](pruebas/barrios/llegadas.png) | ![Vecinos repartidos](pruebas/barrios/reparto.png) |

## Construcción y equipo

La aldea revisa las obras cada 180 pasos cuando cuenta con almacén y al menos seis habitantes. Solo se gastan existencias libres y se conserva una reserva para la construcción.

| Obra | Madera | Piedra | Criterio |
| --- | ---: | ---: | --- |
| Pozo | 3 | 3 | Se busca cubrir un pozo por cada 20 habitantes, redondeando hacia arriba. Se favorecen los sectores peor abastecidos. |
| Patio de armas | 6 | 2 | Casa comunal, talla de sílex y un terreno accesible de 5 × 3 casillas. Admite seis puestos de reunión. |
| Torre de vigía | 8 | 4 | Patio y ensamblaje. Se busca una por cada 40 habitantes, redondeando hacia arriba, cerca del perímetro. |

![Torre con estandarte y pozo de barrio](pruebas/barrios/torre.png)

La tecnología es local. Los especialistas usan sus propios útiles. Los filos de sílex, los refuerzos y los útiles de precisión cambian de aspecto según el oficio. En Artesanía y Fortificación, usar la herramienta del oficio añade respectivamente 5 y 10 puntos porcentuales al ritmo de trabajo.

| Equipo | Madera | Piedra | Requisito de investigación |
| --- | ---: | ---: | --- |
| Lanza | 2 | 1 | Talla de sílex |
| Coraza | 4 | 0 | Ensamblaje |
| Arco | 3 | 1 | Ensamblaje |
| Espada | 2 | 3 | Formaciones |

Para fabricar arcos y espadas, el taller espera a que haya patio, dos lanzas y dos corazas. Puede mantener hasta tres arcos y tres espadas además de las seis lanzas y seis corazas. Un caballero necesita tanto espada como coraza. Combate a pie. Un arquero usa su arco desde la retaguardia.

Hasta tres adultos disponibles pueden practicar juntos. Al terminar, devuelven las armas y recuperan su rutina. La movilización aprovecha el patio cuando existe y, en caso contrario, la plaza. Los arqueros aportan ataque a distancia y cada torre con un defensor disponible mejora la defensa. Las flechas ilustran el intercambio de disparos. El resultado y las bajas se calculan por grupo al concluir el encuentro. La estadística de disparos cuenta una intervención por arquero en cada batalla resuelta. El equipo de los caídos se registra como pérdida y tiene que fabricarse de nuevo.

![Dos filas de combatientes en el patio de la aldea atacada](pruebas/barrios/batalla.png)

## Pruebas con Godot 4.6.3

| Prueba | Resultado |
| --- | --- |
| [Crecimiento](pruebas/barrios/crecimiento.txt) | Con 64 llegadas, 75 de 88 personas quedaron inicialmente a menos de 6 m de la plaza. Tras 900 pasos quedaron 9 de 87. Desde el paso 1200 se midieron en promedio 8,73 cerca del centro y 2,80 en la casilla visible más concurrida. |
| [Ampliación](pruebas/barrios/crecimiento.txt) | En 11 230 pasos, la aldea pasó de 24 a 84 plazas, de 4 a 15 casas y de 9 a 27 campos. Terminó con 77 habitantes, cinco pozos, dos torres, 854 usos de agua para beber y 69 para riego. La población varió durante la prueba. |
| [Fundación](pruebas/barrios/poblacion.txt) | En el valle de 384 m, 50 incorporaciones a los seis fundadores. Los 56 residentes quedaron alojados con 59 plazas y 14 parcelas. Se comprobó la restauración con 10 010 animales. |
| [Ejercicios](pruebas/barrios/patio.txt) | Tras las maniobras se terminaron las dos torres. Se rechazaron un arma asignada dos veces y un pozo superpuesto al patio. |
| [Campaña](pruebas/barrios/guerra.txt) | Sauceda y Olmeda emplearon dos arqueros cada una. Se perdió una espada. Se compararon guardados y sus siguientes 160 pasos en la convocatoria, la marcha, la batalla y el regreso. |
| [Navegación](pruebas/barrios/navegacion.txt) | Pesca, exploración, intercambio completo, desembarco y colonia. Se comprobaron los saldos de mercancías y pesca. |
| [Interfaz](pruebas/barrios/escena.txt) | Apertura con ratón, visita a obras y viviendas, cambio de aldea, seguimiento del combate y copia independiente del ejemplo. |

Se cargaron ejemplos previos en las pruebas de [reinos](pruebas/barrios/realm_save.txt), [guerra](pruebas/barrios/war_save.txt), [tecnología](pruebas/barrios/tech_save.txt), [culturas](pruebas/barrios/culture_save.txt), [navegación](pruebas/barrios/navegacion.txt) y [barrios](pruebas/barrios/crecimiento.txt). Más detalles en [Partidas](PARTIDAS.md).

### Duración y semillas

Las comprobaciones de comunidades cubrieron 900 años simulados en cinco ejecuciones. En mapas de 192 m se simularon 300 años con la semilla [31415](pruebas/barrios/valle-31415.txt) y 150 años con cada una de las semillas [31416](pruebas/barrios/valle-31416.txt), [414](pruebas/barrios/valle-414.txt) y [42](pruebas/barrios/valle-42.txt). El [mapa de 384 m](pruebas/barrios/grande.txt) se siguió durante 150 años con la semilla 31415.

La primera ejecución de 300 años reveló una entrega de 33 unidades de madera en un almacén de 32. Ahora, antes de talar, el trabajador comprueba si el árbol ha crecido desde la reserva y si cabe la carga completa junto con las importaciones y encargos pendientes. Si no cabe, conserva el árbol. La repetición completa y las otras cuatro ejecuciones finalizaron con cero errores en las comprobaciones de comunidades.

## Rendimiento en Windows

[El ejecutable](pruebas/barrios/reinicio.txt) se abrió y cerró dos veces con el ejemplo en pausa. En ambos casos el contenido del autoguardado coincidió con el manual y se verificó la rotación de la copia de seguridad.

La [medición del juego](pruebas/barrios/bench-31415.json) duró 30 segundos a ×4 con cambios de zoom, panel abierto y resolución interna de 768 × 432. Terminó con 163 habitantes repartidos entre cuatro aldeas, 59 parcelas, once pozos y seis torres. Se registraron 5 708 fotogramas, con **190,24 FPS** de media. El 95 % tardó como máximo 9,40 ms y el 99 % tardó como máximo 18,40 ms. Hubo 62 fotogramas por encima de 16,67 ms, con un máximo de 48,65 ms.

| [Muestreo de hardware](pruebas/barrios/hardware-31415.csv) | Media | Máximo |
| --- | ---: | ---: |
| CPU del juego, sobre todos los procesadores lógicos | 9,25 % | 11,10 % |
| RAM residente del proceso | 625,82 MiB | 652 MiB |
| GPU NVIDIA GeForce RTX 2050, uso total | 39,19 % | 99 % |
| Temperatura de la GPU | 57,75 °C | 60 °C |
| VRAM total en uso | 489,66 MiB | 497 MiB |
| Zona térmica ACPI TZ01 | 83,97 °C | 87,10 °C |

Godot indicó 127,22 MiB de memoria de vídeo del renderizador. Los sensores de NVIDIA incluyen el uso de otros procesos. Otra simulación sin gráficos estaba en curso al medir. No se obtuvo una lectura específica de temperatura del procesador. TZ01 es la zona térmica que comunicó Windows. Esta medición breve corresponde a esta escena y este equipo.

## Reproducir las pruebas

Desde la raíz del proyecto en PowerShell, con Godot 4.6.3 disponible como `godot`, ejecutar en este orden. Los dos primeros comandos generan los estados de la simulación que utiliza la prueba gráfica.

```powershell
godot --headless --path . --script res://tests/districts.gd
godot --headless --path . --script res://tests/districts.gd -- --battle
godot --headless --path . --script res://tests/districts.gd -- --practice
godot --path . --resolution 1280x720 --script res://tests/district_scene.gd -- --example
godot --headless --path . --script res://tests/population.gd -- --wide --crowd
godot --headless --path . --script res://tests/river_save.gd -- --commerce --settle
.\tests\realms.ps1 -Districts -Size 192 -Years 150 -Seeds @(31415,31416,414,42)
godot --headless --path . --script res://tests/communities.gd -- --seed=31415 --years=150 --size=384
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
.\tests\restart.ps1 -Districts
.\tests\medir_geografia.ps1 -Districts -Seconds 30 -Seeds @(31415)
```

La opción `--example` regenera el archivo de ejemplo. Las pruebas de reinicio y medición usan perfiles separados. Los ejecutables y los perfiles de prueba permanecen fuera del repositorio.
