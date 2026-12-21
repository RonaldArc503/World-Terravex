# De los refugios a la aldea agrícola

![Aldea de la semilla 31415 en el segundo 515 de la simulación](pruebas/agricultura/aldea.png)

Los seis habitantes comparten las tareas. Después de completar los dos refugios, el grupo decide dónde cultivar, cuándo ampliar la aldea y qué recursos transportar. El jugador puede observar el proceso sin dar órdenes.

Este informe corresponde a la fase agrícola inicial. La fase de [familias y crecimiento demográfico](FAMILIAS.md) amplía la población, las viviendas y los campos. Los tiempos y resultados de esta página corresponden al ejecutable anterior.

## Cómo observar la actividad

1. Abre el [juego de Windows](../build/CuencaDelAmbar.exe). Para reproducir la prueba, elige **F9 → Nueva partida**, semilla **31415**, ajustes predeterminados y 60 animales.
2. Pulsa **B** para encuadrar la aldea, **F4** para alternar su panel y **G** dos veces desde ×1 para acelerar a ×4. El primer campo aparece tras unos 16 segundos reales a esa velocidad. El grupo lleva la primera cosecha al granero hacia el segundo 42.
3. Usa **J** para recorrer las parcelas. Haz clic sobre un edificio o su fila para ver el material recibido, las existencias o las plazas. Con **1–6** puedes seguir a cada transportista.
4. Abre **M** y pulsa **5** para comparar las parcelas con la fertilidad. El atlas indica el tipo de cultivo y su fase al pasar el cursor. Distingue el suelo de una celda de la media de toda la parcela que aparece al seleccionarla con **J**.
5. **Espacio** pausa el mundo. **F5** conserva el estado de cada cultivo y obra. **F9** permite reanudar, abrir otra partida o guardar una copia.

[Atlas de fertilidad](pruebas/agricultura/atlas.png) · [Siembra](pruebas/agricultura/siembra.png) · [Obra](pruebas/agricultura/obra.png) · [Brotes](pruebas/agricultura/brotes.png) · [Transporte](pruebas/agricultura/transporte.png)

## Elección del terreno

La búsqueda evalúa hasta 38 posiciones cada paso de 0,1 segundos. Comienza a 13 celdas del punto de reunión y se amplía hasta 29 si hace falta. Se descartan zonas ocupadas, pasos protegidos, pendientes fuertes y puntos cercanos al borde del agua. El desnivel admisible entre las cotas extremas es de 12 cm en los cultivos y 24 cm en los edificios nuevos. La aldea conserva el relieve.

Los campos reciben prioridad en tierra fértil y próxima a la toma de agua. Cada parcela ocupa 4 × 3 celdas y necesita una entrada transitable. Se reserva un paso de separación entre lotes. Antes de aceptar un lote se comprueba que las celdas que seguían siendo transitables continúen conectadas y que haya una ruta a la entrada. Los caminos de acceso quedan libres de brotes de árboles.

## Trabajo y suministros

![Mara siega la primera parcela mientras el grupo atiende sus necesidades](pruebas/agricultura/siega.png)

- El grupo empieza con tres sacos de cereal para sembrar. Se contabilizan por separado de las semillas de manzano del observador. Cada parcela tiene un trabajador reservado como máximo.
- Tras arar, un habitante busca un saco y siembra. Otro encargo lleva a una persona hasta la orilla para llenar el cubo y regar. El crecimiento empieza después del riego. La humedad y la fertilidad medias determinan la duración y la producción. La cebada madura antes y rinde una unidad menos que el trigo en condiciones equivalentes.
- La siega empieza cuando hay espacio para la entrega, incluidas las cargas en camino. Al llegar al granero se aparta una unidad para resembrar. El resto se convierte en raciones. El grupo come cereal y recurre a la fruta cuando lo necesita. Tras 18 segundos simulados de reposo se puede volver a arar.
- Las obras necesitan entregas y trabajo para pasar de cimientos a armazón, paredes y cubierta. La tala y la extracción de piedra alimentan las obras iniciales. El almacén recoge sobrantes, encarga nuevas extracciones y reserva materiales para los viajes a la casa comunal.

| Edificio | Huella | Madera | Piedra | Uso |
|---|---|---:|---:|---|
| Dos refugios, coste por unidad | 2 × 2 | 14 | 3 | Descanso de los fundadores |
| [Granero](pruebas/agricultura/granero.png) | 3 × 3 | 16 | 4 | Hasta 42 raciones y reserva de siembra |
| [Almacén](pruebas/agricultura/almacen.png) | 3 × 2 | 12 | 4 | Hasta 32 de madera y 18 de piedra |
| [Casa comunal](pruebas/agricultura/casa.png) | 4 × 3 | 22 | 6 | Descanso más rápido para tres habitantes |

La primera entrega de grano habilita el almacén. Al terminarlo se abre el segundo campo. La aldea inicia la casa comunal con al menos diez raciones entregadas a lo largo de su historia y existencias de doce unidades de madera y seis de piedra. Se completa cuando se entrega y trabaja todo el coste. Si el grupo ha consumido al menos nueve raciones y queda menos de medio granero al terminar la casa o más adelante, busca el tercer campo.

El alcance de la primera versión agrícola era una aldea de seis adultos con hasta cinco edificios y tres parcelas en cada mundo regional con fundadores. Un valle sin terreno accesible o materiales suficientes puede detener la expansión. Las familias, el aumento de población, las estaciones agrícolas y el comercio quedan para fases siguientes. Los [guardados](PARTIDAS.md) del generador clásico conservan las reglas originales.

## Resultados reproducibles

Cinco semillas con los ajustes iniciales y una variante grande completaron las cinco construcciones y tres campos. La tabla muestra segundos simulados desde el inicio y totales al cabo de 520 segundos. La cosecha incluye el grano apartado para siembra y las cargas en tránsito.

| Semilla | Fertilidad de los tres campos | Primera entrega | Casa terminada | Cosecha | Raciones consumidas |
|---|---|---:|---:|---:|---:|
| 31415 | 89 %, 73 %, 81 % | 168,0 | 382,0 | 46 | 32 |
| 31416 | 86 %, 89 %, 83 % | 144,6 | 350,3 | 67 | 35 |
| 414 | 76 %, 82 %, 66 % | 181,4 | 402,4 | 43 | 30 |
| 42 | 80 %, 56 %, 90 % | 160,5 | 388,0 | 48 | 31 |
| 8765 | 76 %, 76 %, 56 % | 146,6 | 317,6 | 51 | 34 |
| 414 ampliada | 86 %, 56 %, 61 % | 189,1 | 454,1 | 36 | 28 |

- [Cinco semillas](pruebas/agricultura/aldeas.txt) y [variante de 240 × 240, dos ríos y dos lagos](pruebas/agricultura/grande.txt). Se revisó cada paso para detectar duplicación o pérdida de recursos y exceso de capacidad. En los seis casos se trasladaron 22 unidades de madera y 6 de piedra desde el almacén a la casa. Al terminar se verificaron las rutas hasta el agua y todas las entradas.
- [Media hora simulada](pruebas/agricultura/larga.txt) en 31415. El grupo cosechó 216 unidades, consumió 157 raciones y mantuvo 35 en el granero. Se apartaron 24 unidades para nuevos ciclos de siembra. El máximo almacenado fue 40 de 42. En los últimos diez minutos hubo 62 unidades de cosecha y 59 raciones consumidas.
- [Reanudación](pruebas/agricultura/continuidad.txt). Se comparó una captura regional sin el registro agrícola para simular el formato anterior y otras diez en distintas etapas de la expansión. El estado de cada una y su continuación tras 160 pasos coincidieron byte a byte con el control. El [valle clásico](pruebas/agricultura/legado.txt) mantuvo su resultado original tras 300 pasos.
- [Escena en Godot](pruebas/agricultura/escena.txt). En el paso 5150 se guardó con **F5**, se avanzó y se volvió a cargar. Las capturas [antes](pruebas/agricultura/antes.png) y [después](pruebas/agricultura/despues.png) coincidieron en los 331 776 píxeles. Se probaron los atajos, las filas interactivas y el atlas. El [ejecutable de Windows](pruebas/agricultura/reinicio.txt) reabrió una copia de esa partida en dos procesos independientes. Ambos guardados automáticos coincidieron con el manual en pausa.
- [Pruebas de escasez y primeras obras](pruebas/agricultura/fundadores.txt) y [continuidad con y sin humanos](pruebas/agricultura/mundos.txt). Sin depósitos de piedra los fundadores conservaron los solares sin avanzar los cimientos.

## Rendimiento

[Medición del ejecutable](pruebas/agricultura/bench-31415.json) con RTX 2050, 768 × 432 internos, seis habitantes, 60 animales, cinco edificios y tres parcelas en la semilla 31415. Tras simular 490 segundos, se activó ×4 y se giró la cámara con zoom variable. Después de dos segundos de calentamiento, se midieron 18 segundos sin límite de FPS. La partida normal conserva el límite de 60 FPS.

| Cuadros | FPS medios | p95 | p99 | Máximo | Más de 16,67 ms |
|---:|---:|---:|---:|---:|---:|
| 9534 | 529,62 | 2,88 ms | 3,71 ms | 23,40 ms | 1 |

La [telemetría del equipo](pruebas/agricultura/hardware-31415.csv) incluye el arranque y el avance inicial. La CPU media del proceso fue del 11,11 % y el máximo de memoria residente de 670,4 MiB. La GPU registró un 70,04 % de uso medio, un máximo global de 658 MiB de VRAM y 61 °C de temperatura máxima. El motor indicó 85,64 MiB de memoria de vídeo. El sensor de zona térmica TZ01 llegó a 72,1 °C. No se obtuvo una temperatura específica del procesador. La prueba mide esta aldea y este equipo durante un intervalo corto.

## Repetir las pruebas

Desde la raíz del proyecto en PowerShell, con Godot 4.6.3 en la ruta de ejecución, ejecuta los siguientes comandos. La prueba de reinicio utiliza el guardado aislado creado por la prueba gráfica. Los scripts de Windows requieren el ejecutable de la carpeta `build`.

```powershell
godot --headless --path . --script res://tests/agriculture.gd
godot --headless --path . --script res://tests/agriculture.gd -- --large
godot --headless --path . --script res://tests/agriculture.gd -- --long
godot --headless --path . --script res://tests/farm_save.gd
godot --path . --script res://tests/farm_scene.gd
.\tests\restart.ps1 -Village
.\tests\medir_geografia.ps1 -Village -Seconds 18 -Seeds @(31415)
```
