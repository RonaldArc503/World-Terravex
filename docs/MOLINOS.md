# Fase 15 · Urbanismo, molinos y combate

![Casas, pozo, cultivos y panadería de Ámbar](pruebas/molinos/calles.png)

## Cómo verlo

- **Aldea → Molino y panadería** muestra el grano, la harina y el pan del pueblo seleccionado. Pulsa el nombre del edificio para visitarlo. También puedes hacer clic sobre la estructura en el mundo.
- **Partida → Ejemplo de molino** abre una copia en pausa. Pulsa **▶** para seguir la molienda. El giro de las aspas acompaña al reloj del mundo.
- **Partida → Batalla de arqueros** abre otra copia en mitad de la batalla de Sauceda contra Ámbar. Prueba a velocidad ×1 para distinguir los golpes y el vuelo de cada proyectil.
- **Partida → Cargar, copiar o crear** permite volver al mundo anterior. Los dos ejemplos tienen su propio espacio de guardado.

## Cómo se elige un solar

Las aldeas reservan espacio desde que empieza una obra. Se mide el hueco entre los bordes de los terrenos ocupados. Una casilla equivale a un metro.

| Obra | Margen mínimo para las nuevas construcciones |
| --- | --- |
| Casas, edificios públicos, pozos, estatuas, fogatas, torres y patio de armas | 3 m entre ellos |
| Campo, acceso al agua y puente | 2 m y una casilla adicional en cada extremo del puente |
| Molino de viento | 4 m incluso si el vecino es un campo |

La aldea favorece las fachadas alineadas, las parcelas próximas a otros cultivos y las tierras fértiles con acceso al agua. El molino busca terreno despejado cerca de los campos. La panadería y el silo valoran la cercanía del molino y del granero. Las propuestas que bloquean un camino o aíslan la puerta se descartan.

Con los servicios básicos terminados y más de cinco plazas de vivienda pendientes, pueden estar en marcha dos casas. Si faltan más de veinte plazas, pueden coincidir hasta cuatro obras de vivienda. La velocidad de construcción depende de los materiales, el terreno y las personas disponibles.

Las partidas anteriores **mantienen los solares originales**. En las esquinas estrechas se reduce un poco el tamaño visual de casas, pozos y torres. Los terrenos nuevos sí deben respetar las distancias. [Vista general de la expansión](pruebas/molinos/expansion.png) · [Afueras](pruebas/molinos/afueras.png) · [Partida anterior](pruebas/molinos/antigua.png)

## Del campo a la mesa

![Trabajo en el molino](pruebas/molinos/aspas.png)

Para iniciar esta cadena, la aldea necesita casa comunal, la tecnología Ensamblaje, ocho habitantes, cuatro campos y vivienda suficiente. Antes de comprometer los materiales, aparta un margen de cuatro unidades de madera y una de piedra. El silo requiere seis campos.

| Obra | Madera | Piedra | Función |
| --- | ---: | ---: | --- |
| [Molino de viento](pruebas/molinos/molino.png) | 9 | 4 | Muele hasta tres unidades de grano por tanda y protege la reserva del granero. |
| [Panadería](pruebas/molinos/horno.png) | 5 | 4 | Convierte hasta tres unidades de harina por tanda en raciones de pan. |
| [Silo](pruebas/molinos/silo.png) | 6 | 2 | Eleva de 4 a 12 la capacidad de harina y de 4 a 12 la de pan. |

Un adulto se desplaza hasta la puerta y realiza la tarea. Cada unidad de cereal se convierte en una de harina y luego en una ración. El pan reservado para un vecino deja de estar disponible para los demás. Comerlo recupera también energía. El registro de producción y las obras en curso se conservan al [guardar y volver a cargar](PARTIDAS.md).

## Aldeas y campañas

![Los dos bandos se distinguen en el mapa sin mostrar rutas](pruebas/molinos/nombres.png)

El color de cada etiqueta corresponde a la capital de su territorio. Una corona distingue la capital cuando hay un reino. Si la plaza queda fuera de la pantalla al acercarse, el nombre se fija arriba mientras se ve el barrio. Los caminos se consultan en **Aldea → Aldeas y rutas** y el trazado de campaña en **Reinos**.

Las espadas cruzadas acompañan a los dos pueblos implicados desde la movilización hasta la resolución o cancelación. Si un bando queda fuera de pantalla, los dos nombres se reúnen en la parte superior. Desaparecen las espadas al comenzar el regreso. Una rivalidad diplomática por sí sola no activa el símbolo.

![Tiro y destello durante la defensa de Ámbar](pruebas/molinos/arqueros.png)

Los soldados avanzan, golpean y retroceden. Los arqueros sueltan una varilla de madera con una punta metálica pequeña. El vuelo sigue un arco bajo durante 0,35 s a ×1, sin plumas ni estela. El combatiente alcanzado se tiñe de rojo durante 0,28 s y retrocede. Las animaciones se detienen en pausa. A gran distancia se ocultan las unidades y los proyectiles.

Los impactos representan el intercambio de golpes. El cálculo de fuerza, equipo, bajas y conquista sigue resolviéndose al final de la batalla. [Vuelo](pruebas/molinos/vuelo.png) · [Impacto](pruebas/molinos/impacto.png) · [Espada](pruebas/molinos/espada.png) · [Reinos](pruebas/molinos/disputa.png) · [Rutas activadas](pruebas/molinos/rutas.png) · [Tregua](pruebas/molinos/tregua.png)

## Resultados en Godot 4.6.3

| Escenario | Resultado |
| --- | --- |
| [32 habitantes iniciales](pruebas/molinos/industria.txt) | 34 habitantes al paso 12 791, 39 camas, 13 campos y 561 pares de solares comprobados. Nueve unidades molidas, horneadas y consumidas. |
| [88 habitantes iniciales en 384 m](pruebas/molinos/densa.txt) | 89 camas y 28 campos al paso 16 200, con 71 residentes en ese momento. Al paso 18 413 quedaban 43. Se revisaron 1 711 pares de solares. La población evoluciona durante la prueba. |
| [Partida de la fase 14](pruebas/molinos/anterior.txt) | Estado inicial conservado. Se comprobaron 5 820 pares con al menos una obra nueva y acceso desde las cuatro plazas. |
| [Persistencia](pruebas/molinos/partidas.txt) | Nueve ejemplos cargados y comparados durante 180 pasos. Las pruebas de producción también comparan 640 pasos tras cargar en plena obra, molienda, horneado y reserva de pan. Se rechazan una superposición y una ración sin producir. |
| [Interfaz](pruebas/molinos/escena.txt) y [combate](pruebas/molinos/batalla.txt) | Accesos con ratón, pausa, movimiento, selección, vuelta al guardado y comparación del resultado de batalla con una copia sin dibujar. |
| [300 años en 192 m](pruebas/molinos/valle-31415.txt) | Semilla 31415, cuatro aldeas, 17 guerras, 10 conquistas y 10 independencias. |
| 150 años en cuatro valles | Semillas [31416](pruebas/molinos/valle-31416.txt), [414](pruebas/molinos/valle-414.txt) y [42](pruebas/molinos/valle-42.txt) en 192 m, más [31415 en 384 m](pruebas/molinos/grande.txt). Todas las comprobaciones terminaron sin errores. |

## Rendimiento en Windows

Durante 30 segundos se ejecutó el ejemplo de molino a ×4, con cámara en movimiento, imagen interna de 768 × 432 y sincronización vertical desactivada. La simulación llegó al paso 13432 y se registraron 5427 fotogramas. En la NVIDIA GeForce RTX 2050 se midieron **180,9 FPS de media**, p95 de 21,97 ms, p99 de 29,62 ms y máximo de 69,11 ms. 407 fotogramas superaron los 16,67 ms. La prueba cubre una aldea y una cámara concretas.

| Medida | Media | Máximo |
| --- | ---: | ---: |
| CPU del proceso | 9,5 % | 13,5 % |
| RAM del proceso | 580,1 MiB | 630,5 MiB |
| GPU del equipo | 36,7 % | 98 % |
| Memoria de vídeo del equipo | 257,2 MiB | 279 MiB |
| Temperatura de GPU | 44,8 °C | 47 °C |
| Zona térmica ACPI TZ01 | 47,6 °C | 48,1 °C |

Godot informó de 96,5 MiB de memoria de vídeo al cierre. Las medidas del sistema incluyen el arranque y la actividad de otras aplicaciones en la GPU. El sensor TZ01 corresponde a una zona térmica del equipo. No se obtuvo una temperatura específica de los núcleos de la CPU.

[Medición del ejecutable](pruebas/molinos/bench-31415.json) · [Sensores](pruebas/molinos/hardware-31415.csv) · [Dos reinicios en un perfil aislado](pruebas/molinos/reinicio.txt)

## Reproducción

Ejecuta los tres ensayos de solares antes de la prueba visual del molino. Generan las escenas de trabajo en `build/lab/molinos`. La prueba de batalla utiliza el ejemplo distribuido con el juego. En Windows, ajusta la ruta de Godot al equipo.

```powershell
godot --headless --path . --script res://tests/mills.gd
godot --headless --path . --script res://tests/mills.gd -- --size=384 --add=82
godot --headless --path . --script res://tests/mills.gd -- --previous
godot --path . --resolution 1280x720 --script res://tests/mill_scene.gd
godot --path . --resolution 1280x720 --script res://tests/battle_scene.gd
godot --headless --path . --script res://tests/mill_saves.gd
.\tests\realms.ps1 -Mills -Size 192 -Years 150 -Seeds @(31415,31416,414,42)
godot --headless --path . --script res://tests/communities.gd -- --seed=31415 --years=150 --size=384
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
.\tests\restart.ps1 -Mills
.\tests\medir_geografia.ps1 -Mills -Seconds 30 -Seeds @(31415)
```
