# Fase 13 · Navegación, pesca y colonias fluviales

Para mundos de **Océano nuevo**, consulta [Muelles marítimos, colonias y puentes entre islas](ARCHIPIELAGO.md).

![La Alondra lleva grano a Sauceda](pruebas/fluvial/comercio.png)

## Acompañar un viaje

1. Elige **Partida → Ejemplo de navegación**. La partida actual se guarda y se abre una copia en pausa del año 262. Ámbar envía cuatro unidades de grano a Sauceda y recibe cuatro de fruta.
2. Pulsa **▶**. La cámara sigue a la Alondra durante la entrega y el regreso. Prueba **Ver muelle** para ver el lugar de partida y **Seguir barco** para volver a bordo. Al arrastrar o usar la rueda recuperas el control de la cámara.
3. En **Río**, elige otra aldea para ver su barco, actividad y despensa. Con el barco amarrado, [el panel muestra qué falta para fundar otra aldea](pruebas/fluvial/reservas.png). El tono claro del mapa indica el tramo explorado. Las marcas naranjas son saltos de agua, los cuadrados son aldeas y el punto blanco es el barco.
4. **Aldeas y rutas** muestra los viajes entre aldeas. La línea turquesa sigue el cauce cuando hay un trueque, una mudanza o una expedición fluvial en marcha. La nueva comunidad aparece también en **Reinos** y **Atlas → Fronteras**.

[Menú de partida](pruebas/fluvial/menu.png) · [Muelle vacío durante el viaje](pruebas/fluvial/muelle.png) · [Seguimiento](pruebas/fluvial/viaje.png) · [Ruta comercial](pruebas/fluvial/ruta.png)

## De la madera al primer viaje

El muelle construido por la comunidad sirve de astillero. Cuando las obras locales están terminadas y quedan al menos 12 unidades de madera libre, se elige un adulto disponible. Debe acudir a la orilla. Al empezar la construcción se descuentan ocho unidades de madera del almacén. El casco se completa en 120 pasos de trabajo.

![Construcción de la Garza en el muelle de Sauceda](pruebas/fluvial/astillero.png)

La aldea alterna salidas de exploración y pesca. Cada reconocimiento amplía el tramo conocido hasta 56 m en una dirección. Los barcos siguen las curvas y la altura del agua, bajan la vela junto a los puentes y se detienen antes de las cascadas. La tripulación queda ocupada durante el viaje.

### Pesca y alimentación

![La Alondra recoge la red cerca de un puente](pruebas/fluvial/pesca.png)

Cada tramo de 16 m tiene un banco compartido de hasta 12 peces. Se recuperan hasta dos al año. La red tarda 48 pasos y saca hasta tres peces según las existencias. [La captura viaja en el barco](pruebas/fluvial/captura.png) hasta el regreso. La despensa admite 12 piezas. Al ir a comer, el vecino reserva una para que otra persona no pueda consumirla también.

El control de balance compara las capturas con la reducción de los bancos y su regeneración. Cada pez capturado debe seguir a bordo, estar almacenado o haber sido consumido. Las raciones de pescado se contabilizan aparte de la fruta y el grano.

### Trueques y colonias

- **Comercio.** La comunidad necesita un barco disponible, el muelle de destino dentro del tramo reconocido, relaciones no hostiles y excedentes complementarios. El trueque reserva de dos a cuatro unidades de cada mercancía. El mercader entrega su carga, recoge el pago y lo descarga en casa. Se negocian fruta, cereal, madera y piedra. El pescado se consume localmente.
- **Fundación.** Se requieren casa comunal, siete edificios terminados, 16 vecinos, al menos 11 unidades de madera y seis de piedra libres, y ocho unidades de grano para el viaje. La aldea conserva además una ración por cada dos habitantes, redondeando hacia abajo, con un mínimo de seis. Para esa reserva cuentan el grano, la fruta y el pescado que nadie ha reservado. La carga a bordo y los peces que aún están en el río quedan fuera del cálculo. Tras explorar al menos 32 m, la aldea busca terreno fértil con recursos cercanos, espacio para dos refugios y una orilla accesible, incluso donde no llega un camino.
- **Desembarco.** Entre cuatro y seis colonos viajan con un piloto y llevan ocho unidades de cereal, seis de madera y tres de piedra. Conservan sus identidades y parentescos. El cereal se reparte entre semilla y alimento. La madera y la piedra se entregan al primer refugio. El piloto vuelve con el barco.
- **Repoblación.** Si quedan menos de tres vecinos en una colonia y hay dos edificios, camas y comida suficientes, el puerto fundador puede enviar una familia por río. En la semilla 31416, cinco habitantes se mudaron de Ámbar a Olmeda en el año 127. Olmeda alcanzó los nueve habitantes al final del año 150.

![Seis colonos y un piloto camino de Ribera](pruebas/fluvial/colonos.png)

[Expedición en el mapa](pruebas/fluvial/expedicion.png) · [Los dos primeros refugios](pruebas/fluvial/ribera.png) · [Gobierno](pruebas/fluvial/gobierno.png) · [Concejo](pruebas/fluvial/concejo.png) · [Fronteras](pruebas/fluvial/fronteras.png)

### Alcance de esta fase

Hay un barco por muelle y hasta cuatro aldeas por región. La cuarta se funda por río. Cada puerto puede construir, pescar y explorar por su cuenta. Los trueques, expediciones, mudanzas y campañas comparten un turno regional. Las campañas militares siguen necesitando camino terrestre. El área navegable se limita al mismo cauce y al tramo entre saltos de agua. El terreno y los recursos determinan cuándo y dónde puede crecer cada aldea.

## Pruebas en Godot 4.6.3

### Simulación desde seis fundadores

Los cinco valles de 192 × 192 m suman 900 años simulados. Con los dos valles grandes se completaron 1200 años, 12 fundaciones por río, 73 trueques fluviales y 3774 capturas. Las cifras de trueques y colonias de la tabla cuentan solo viajes por agua. Los registros incluyen también desplazamientos terrestres. Cada 20 pasos se revisaron la población, las familias, las reservas, la pesca, los inventarios y los gobiernos.

| Semilla | Años | Habitantes | Barcos | Peces capturados | Peces consumidos | Trueques por río | Colonias por río |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [31415](pruebas/fluvial/valle-31415.txt) | 300 | 107 | 4 | 1290 | 1284 | 9 | 2 |
| [31416](pruebas/fluvial/valle-31416.txt) | 150 | 88 | 4 | 444 | 441 | 16 | 2 |
| [414](pruebas/fluvial/valle-414.txt) | 150 | 103 | 4 | 501 | 499 | 12 | 3 |
| [42](pruebas/fluvial/valle-42.txt) | 150 | 102 | 4 | 567 | 567 | 14 | 1 |
| [8765](pruebas/fluvial/valle-8765.txt) | 150 | 103 | 4 | 507 | 507 | 10 | 2 |

### Valles de 384 × 384 m

En la semilla 31415 se guardaron y restauraron [la construcción, la primera exploración, la pesca y la carga a bordo](pruebas/fluvial/grande.txt). Al cabo de 40 años se habían capturado y consumido nueve peces. En la [prueba de 150 años](pruebas/fluvial/valle-grande.txt), seis colonos de Ámbar fundaron Sauceda por río en el año 55. Olmeda se fundó por tierra y Sauceda envió otra expedición fluvial para fundar Ribera. Al final había 81 habitantes, cuatro barcos, 258 capturas y 12 trueques por agua de 21 en total.

En una primera prueba con la semilla 42, la aldea seguía sola tras 250 años. La reserva para los vecinos exigía exclusivamente grano. Se cambió el cálculo para admitir la comida fresca disponible en casa y se mantuvieron las ocho unidades de cereal para los colonos. En la [repetición del ensayo](pruebas/fluvial/valle-grande-42.txt), Omar y su grupo fundaron Sauceda por tierra en el año 113. Al año 150 había 32 habitantes, dos barcos, 207 capturas, cinco trueques terrestres y tres migrantes. Los tramos explorados por ambos puertos quedaban separados, uno entre −182 y −19 y el otro entre −13 y 182. Cada aldea pescó en su tramo y ambas siguieron usando el camino para comerciar.

### Continuidad y controles

- [Ejemplo de la fase 12](pruebas/fluvial/guardado.txt) y [partida nueva con semilla 31416](pruebas/fluvial/natural.txt). Se comparó el estado completo al cargar y 320 pasos después en 11 momentos, desde el astillero hasta el establecimiento de la colonia. En la partida de la fase 12, seis colonos de Sauceda fundaron Ribera y completaron sus dos refugios.
- [Reglas del río](pruebas/fluvial/reglas.txt). Se comprobaron 201 puntos por trayecto en ocho recorridos, el agotamiento y recuperación del banco, el desembarco de personas y materiales, el regreso del piloto, la reserva de alimentos de los vecinos, el intercambio de mercancías de ida y vuelta, la descarga del pescado y el rechazo de siete alteraciones en los datos.
- [Escena gráfica](pruebas/fluvial/escena.txt). Se usó el menú, se siguió el barco, se soltó la cámara arrastrando, se recuperó la partida en movimiento y se visitó la cuarta aldea desde el gobierno y el atlas. [Dos arranques del ejecutable](pruebas/fluvial/reinicio.txt) en un perfil aislado conservaron el estado de la partida pausada.
- Se probaron también los guardados de [reinos](pruebas/fluvial/realm_save.txt), [guerra](pruebas/fluvial/war_save.txt), [tecnología](pruebas/fluvial/tech_save.txt) y [culturas](pruebas/fluvial/culture_save.txt). [Formato de guardado](PARTIDAS.md).
- [Crecimiento](pruebas/fluvial/population.txt). Tras añadir 26 habitantes, se alcanzaron 34 plazas para 32 personas y diez parcelas. Se guardó y restauró una población de 10.010 animales. También se probaron la [colocación de criaturas y la batalla](pruebas/fluvial/criaturas.txt), la [sucesión](pruebas/fluvial/realm_rules.txt) y los [oficios](pruebas/fluvial/trade_rules.txt).

### Rendimiento observado

Con las demás simulaciones cerradas, se midió la exportación de Windows durante 30 segundos sin límite de cuadros, con una RTX 2050, resolución interna de 768 × 432, vista de navegación y cámara en rotación a velocidad de simulación ×4. El ejemplo de 192 m terminó la medición con 83 habitantes, 60 animales, cuatro aldeas y dos barcos.

| Indicador | Resultado |
| --- | ---: |
| FPS medios | 307,08 |
| Tiempo por cuadro p95 / p99 | 5,10 / 8,36 ms |
| Cuadros por encima de 16,67 ms | 61 de 9.214 |
| CPU del proceso media / máxima | 9,55 / 11,17 % |
| RAM máxima del proceso | 633,1 MiB |
| GPU media / máxima | 57,61 / 72 % |
| Memoria de vídeo indicada por Godot | 112,94 MiB |
| VRAM máxima de todo el adaptador | 691 MiB |
| Temperatura máxima de GPU | 62 °C |
| Zona térmica TZ01 máxima | 80,1 °C |

[Contadores de Godot](pruebas/fluvial/bench-31415.json) · [Muestras de Windows y NVIDIA](pruebas/fluvial/hardware-31415.csv). TZ01 es una zona térmica del equipo. El sensor no identifica la temperatura interna de la CPU. Los resultados corresponden a este recorrido corto en el mapa de ejemplo.

En [otra medición del mismo ejecutable](pruebas/fluvial/bench-paralelo.json) coincidieron varias simulaciones sin ventana. Se registraron 219,81 FPS, p99 de 16,28 ms, una temperatura máxima de GPU de 63 °C y un máximo de 97,1 °C en TZ01. [Muestras durante la carga simultánea](pruebas/fluvial/hardware-paralelo.csv).

## Cómo repetir las pruebas

Desde la raíz del proyecto en PowerShell con Godot 4.6.3 en el PATH. La prueba de escena utiliza las capturas de estado que generan los dos primeros comandos. Para regenerar también el ejemplo jugable, añade `-- --example` al comando de escena. La exportación de Windows requiere las plantillas instaladas. El script de medición utiliza `nvidia-smi`.

```powershell
godot --headless --path . --script res://tests/river_save.gd -- --commerce --settle
godot --headless --path . --script res://tests/river_save.gd -- --natural --commerce --settle
godot --headless --path . --script res://tests/river_save.gd -- --natural --short --size=384 --seed=31415
godot --headless --path . --script res://tests/river_rules.gd
godot --headless --path . --script res://tests/communities.gd -- --size=384 --seed=31415 --years=150
godot --headless --path . --script res://tests/communities.gd -- --size=384 --seed=42 --years=150
godot --path . --resolution 1280x720 --script res://tests/river_scene.gd
.\tests\realms.ps1 -River -Years 150 -Size 192 -Godot (Get-Command godot).Source
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
.\tests\restart.ps1 -River
.\tests\medir_geografia.ps1 -River -Seconds 30 -Seeds @(31415)
```
