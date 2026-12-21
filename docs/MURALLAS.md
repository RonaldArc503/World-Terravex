# Fase 16 · Caminos, murallas y defensa de los accesos

En **Partida → Asedio de la muralla** abre el ejemplo de Olmeda. Empieza en pausa a ×1. Mira las dos puertas del panel. La que recibe el ataque desde Ámbar está cerrada y la otra sigue abierta. Pulsa **▶** para ver el combate, la reapertura del paso y el regreso de los supervivientes.

![Arqueros de Olmeda sobre la puerta del camino a Ámbar](pruebas/murallas/asedio.png)

En [Aldea → Caminos y murallas](pruebas/murallas/menu.png) elige el asentamiento. Pulsa **Hacia…** para recorrer los enlaces y ver cuántos tramos han terminado ambos pueblos. Pulsa una puerta para acercarte o el nombre de la obra para localizar al constructor. También puedes hacer clic en la puerta sobre el terreno. El panel incluye la longitud de cada defensa, el estado del rastrillo, las torres de vigía, los asedios y las reparaciones.

## De la senda al camino de piedra

Las aldeas trabajan desde sus extremos de las rutas terrestres. Priorizan los caminos con más viajeros y los tramos próximos. Un puente nuevo permite buscar enlaces que antes eran inaccesibles. Cada encargo cubre hasta diez casillas consecutivas. El pavimento sigue el terreno y respeta los tableros de los puentes. El avance de un caminante aumenta un 25 % al entrar en suelo pavimentado. El ahorro total de tiempo depende de qué parte del trayecto esté acabada y de las paradas.

![Camino de piedra y accesos de Olmeda](pruebas/murallas/road.png)

El trazado de colores se consulta desde **Aldea → Aldeas y rutas**. Al cerrar el mapa se siguen viendo la tierra pisada y los adoquines del mundo.

## Cómo deciden las aldeas

Con ocho habitantes, casa comunal y líder, cada aldea evalúa una obra pública cada 180 pasos. Primero comprueba las camas necesarias para las familias, los edificios pendientes y los materiales comprometidos. Deja cinco unidades de madera y dos de piedra en reserva. La pertenencia a un reino y la hostilidad entre vecinos dan prioridad a la defensa. Una puerta dañada tiene preferencia cuando termina la campaña y hay recursos para repararla.

| Obra | Madera | Piedra | Pasos de trabajo | Requisitos |
| --- | ---: | ---: | ---: | --- |
| Tramo de camino | 1 | 1 | 48 | Enlace por tierra con un tramo disponible |
| Empalizada con puerta | 9 | 2 | 130 | Patio de armas, Ensamblaje y acceso libre |
| Refuerzo de piedra | 3 | 7 | 156 | Empalizada intacta y Formaciones |
| Reparación | 3 | 2 | 74 | Puerta dañada |

Cada obra descuenta materiales al encargarla. Un habitante se desplaza al lugar y trabaja allí. Si queda interrumpida, puede retomarla otro trabajador sin volver a pagar los materiales. La red comparte la reserva de cada tramo entre las dos aldeas.

![Empalizada de madera en una de las entradas de Olmeda](pruebas/murallas/madera.png)

## Qué protege una muralla

Desde la [revisión 16.4.1](MUROS-Y-TROPAS.md), las aldeas levantan **hasta dos portones principales** y solo añaden un segundo acceso cuando pueden unirlo al primero. Los pasos intermedios conservan el camino bajo un dintel. Las rutas fuera de la defensa siguen expuestas. Si no encuentra una entrada viable en la red y todavía carece de murallas, una aldea con al menos 16 vecinos puede proteger un paso local transitado.

Cada puerta deja tres metros de paso. Los laterales se ajustan al terreno, las calles y los solares. La obra respeta dos metros de separación y cuatro junto a los molinos. Si al colocar los muros quedara aislada una parte del terreno transitable, la aldea descarta el emplazamiento.

Al partir un ejército por un camino protegido, baja el rastrillo, se convoca a la defensa y la columna atacante se detiene dos casillas antes de la entrada. El tránsito civil ordinario espera. Solo cuentan los defensores que han llegado a tiempo. La empalizada aporta cuatro puntos y la piedra ocho. Se añaden dos por defensor hasta tres y hasta cuatro más por la longitud de los laterales. Sin defensores presentes la puerta aporta cero.

La victoria del atacante abre una brecha. También puede haber daños si la fuerza atacante alcanza el 80 % de la defensa aunque el asalto fracase. El paso se abre cuando termina el combate y los supervivientes desandan el camino. La defensa dañada necesita reparación antes de interceptar otra campaña.

[Obra](pruebas/murallas/obra.png) · [Muralla de piedra](pruebas/murallas/piedra.png) · [Segundo acceso](pruebas/murallas/muralla.png) · [Combate](pruebas/murallas/combate.png) · [Retirada](pruebas/murallas/retirada.png) · [Reparación tras la conquista de Sauceda](pruebas/murallas/reparacion.png)

## Pruebas en Godot 4.6.3

La [simulación de fortificaciones](pruebas/murallas/fortificaciones.txt) parte de la batalla de la fase 15. En 14 176 pasos se completaron 46 tramos, con 283 casillas de firme distintas y tres puertas de piedra. Hubo tres campañas. Olmeda resistió con 164 puntos de defensa, incluidos 16 por la puerta, frente a 118 de Ámbar. En otra campaña Ribera conquistó Sauceda y la aldea reparó su entrada. Se comprobó el acceso desde la plaza a cada edificio al finalizar.

- Se comparó el estado de dos simulaciones durante la colocación de adoquines, la construcción de la empalizada, la alerta, la batalla, la retirada y la reparación. En los seis puntos, la copia restaurada coincidió con la original al cargar y tras 640 pasos adicionales.
- Las [pruebas de reglas](pruebas/murallas/reglas.txt) comparan el avance en una misma casilla con y sin firme, la espera ante una puerta, la defensa sin guarnición, el umbral de daños, el paso por un acceso dañado y el recorrido de regreso de cinco combatientes. Rechazan duplicados, ubicaciones imposibles, costes incoherentes y referencias inválidas de la cámara.
- Las [nueve partidas anteriores](pruebas/murallas/partidas.txt) conservaron la vista, los datos de procedencia y el balance. Cada partida avanzó 180 pasos en paralelo con su copia.
- La [prueba gráfica](pruebas/murallas/escena.txt) usa el menú del juego, visita un camino y una puerta, cambia al panel de barrios, recupera el asedio y comprueba la apertura tras el combate. El [ejecutable de Windows](pruebas/murallas/reinicio.txt) se abrió y cerró dos veces en un perfil aislado con coincidencia de los estados manual y automático.

Las simulaciones desde cero usan valles de 192 m. Cada 20 pasos se comprueban, entre otros datos, población, existencias, vivienda, campañas y fortificaciones.

| Semilla | Años | Enlaces | Tramos | Casillas pavimentadas | Puertas | Asedios | Reparaciones |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [31415](pruebas/murallas/valle-31415.txt) | 185 | 6 | 41 | 215 | 3 | 1 | 1 |
| [31416](pruebas/murallas/valle-31416.txt) | 165 | 3 | 27 | 170 | 3 | 1 | 0 |
| [8765](pruebas/murallas/valle-8765.txt) | 145 | 6 | 62 | 308 | 6 | 2 | 1 |

## Rendimiento en Windows

Durante 30 segundos se ejecutó el ejemplo de asedio a ×4, con cámara en movimiento, imagen interna de 768 × 432 y sincronización vertical desactivada. La simulación llegó al paso 117050 y se registraron 5093 fotogramas. En la NVIDIA GeForce RTX 2050 se midieron **169,7 FPS de media**, p95 de 10,84 ms, p99 de 20,78 ms y máximo de 40,91 ms. 61 fotogramas superaron los 16,67 ms. La prueba cubre este valle con cuatro aldeas y esta cámara.

| Medida | Media | Máximo |
| --- | ---: | ---: |
| CPU del proceso | 9,5 % | 11,1 % |
| RAM del proceso | 682,0 MiB | 704,6 MiB |
| GPU del equipo | 42,1 % | 60 % |
| Memoria de vídeo del equipo | 989,2 MiB | 1049 MiB |
| Temperatura de GPU | 60,9 °C | 63 °C |
| Zona térmica ACPI TZ01 | 84,4 °C | 94,1 °C |

Godot informó de 126,8 MiB de memoria de vídeo al cierre. Las medidas del sistema incluyen el arranque y la actividad de otras aplicaciones en la GPU. Durante la medición también se ejecutaban pruebas de simulación sin imagen. El sensor TZ01 corresponde a una zona térmica del equipo. No se obtuvo una temperatura específica de los núcleos de la CPU.

[Medición del ejecutable](pruebas/murallas/bench-31415.json) · [Muestras de hardware](pruebas/murallas/hardware-31415.csv)

## Repetir las pruebas

Desde la raíz del proyecto, con Godot 4.6.3 en el PATH, ejecuta los comandos en orden. La primera prueba genera las instantáneas locales. La opción `--example` de la segunda vuelve a generar `examples/asedio.sav` y las capturas. Las pruebas de Windows necesitan las plantillas de exportación instaladas.

```powershell
godot --headless --path . --script res://tests/forts.gd
godot --path . --resolution 1280x720 --script res://tests/fort_scene.gd -- --example
godot --headless --path . --script res://tests/fort_rules.gd
godot --headless --path . --script res://tests/mill_saves.gd
godot --headless --path . --script res://tests/communities.gd -- --seed=31415 --size=192 --years=185
godot --headless --path . --script res://tests/communities.gd -- --seed=31416 --size=192 --years=165
godot --headless --path . --script res://tests/communities.gd -- --seed=8765 --size=192 --years=145
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
.\tests\restart.ps1 -Walls
.\tests\medir_geografia.ps1 -Walls -Seconds 30 -Seeds @(31415)
```
