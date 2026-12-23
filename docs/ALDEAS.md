# Aldeas, migración y comercio

![Tres aldeas de la semilla 31415 durante un intercambio](pruebas/aldeas/rutas.png)

Las [mudanzas imperiales](PODERES.md) reúnen familias completas para equilibrar la población tras una conquista. Se pueden seguir desde **Reinos → Aldeas → Rutas**.

## Ver un viaje ahora

1. Abre [Cuenca del Ámbar para Windows](../build/CuencaDelAmbar.exe). Desde el mundo, pulsa **F8**. El juego guarda la partida actual y crea una copia independiente del [ejemplo incluido](../examples/aldeas.sav). Empieza en pausa.
2. En el año 113 hay 55 habitantes. Joel lleva cuatro unidades de grano desde Ámbar hasta Sauceda. Pulsa **Y** para [seguirlo](pruebas/aldeas/joel.png) y **Espacio** para continuar. Con **G** dos veces desde ×1, el intercambio termina en unos 16 segundos. En la prueba, Joel volvió con cuatro unidades de fruta.
3. Pulsa **V** para ver las plazas, los caminos y las existencias. Haz clic en una etiqueta, en una ficha o pulsa **1**, **2** o **3** para visitar una aldea. La línea dorada indica el viaje actual y el punto blanco señala a la persona que encabeza el grupo. La barra muestra el progreso del tramo en curso.
4. Usa **L** para consultar las familias, **O** para inspeccionar [los oficios](pruebas/aldeas/oficios.png) y **J** para pasar por los campos. **B** vuelve a encuadrar la aldea. **M** muestra [los caminos en el atlas](pruebas/aldeas/atlas.png). Con **F9** puedes regresar al mundo que estabas jugando.

Cada uso de F8 crea una partida distinta. Para continuar en la copia existente, reanúdala desde F9. En un mundo regional nuevo las familias pueden fundar aldeas por sí solas sin abrir el ejemplo ni el panel.

## Cómo se funda una aldea

Una comunidad con al menos 16 habitantes, siete edificios terminados, casa comunal, materiales y alimento libre puede organizar una expedición. [La selección de terreno](../world/charter.gd) considera suelo plano, fertilidad, proximidad al agua, piedra, árboles y frutales. Examina candidatos por lotes. El primer refugio debe quedar al menos a 32 celdas de las plazas existentes. Antes de reservar dos solares comprueba que las obras conserven el acceso a la plaza de origen, las puertas y el agua.

El grupo reúne de cuatro a seis personas, con al menos tres adultos. Los hogares con un embarazo o un menor de tres años aplazan la salida. Los adultos terminan sus encargos y se reúnen con sus familias en la plaza. Tres adultos llevan ocho unidades de grano, seis de madera y tres de piedra, descontadas en origen. Al llegar, el grupo aparta tres unidades de grano como semillas y deposita los materiales en el primer refugio. Los demás edificios y los cultivos se levantan con la simulación de [agricultura](AGRICULTURA.md).

En la semilla 31415, [Saúl y su grupo](pruebas/aldeas/fundacion.png) salieron en el paso 14 984 y fundaron Sauceda en el 15 443. Alma y su grupo fundaron Olmeda en el paso 30 422. A velocidad ×4 desde el inicio equivalen aproximadamente a 6 min 26 s y 12 min 41 s para las dos fundaciones.

[Recorrer Sauceda](pruebas/aldeas/sauceda.png) · [Visitar Olmeda](pruebas/aldeas/olmeda.png) · [Campo de la tercera aldea](pruebas/aldeas/campo.png)

## Migración y herencia

Cada comunidad planifica su propia producción, reservas, siembras, obras, alojamiento, nacimientos y oficios. El registro de personas y la ocupación del terreno son comunes. La misma persona conserva su identidad, edad, necesidades, habilidades, familiares y herramientas durante la mudanza. El taller original mantiene el identificador de cada herramienta. Los hijos pueden seguir aprendiendo de sus padres en la nueva comunidad.

La [mudanza entre aldeas](pruebas/aldeas/mudanza.png) considera la presión demográfica, las camas disponibles después de reservar las de los futuros nacimientos, la comida libre, las profesiones vacantes y la posibilidad de formar pareja sin parentesco cercano. El hogar viaja unido y dispone de plazas reservadas. La residencia cambia al llegar. Los adultos esperan ocho años antes de mudarse otra vez. Las viviendas permanecen en su aldea. Si el titular se va, sus familiares residentes tienen prioridad. Si faltan, se intenta asignar la propiedad a otro residente. Las herramientas personales pueden heredarse entre parientes de distintas aldeas.

## Trueque y caminos

[El coordinador de viajes](../simulation/routes.gd) compara los excedentes libres con la demanda y la capacidad de almacenamiento. Ámbar ofrece principalmente cereal, Sauceda recolecta fruta y Olmeda favorece la piedra o la madera según la disponibilidad local. La especialidad orienta la producción y el intercambio. Las aldeas mantienen las demás actividades.

- Al reunir al mercader en la plaza se vuelve a comprobar la oferta. Se consideran los materiales comprometidos, las comidas reservadas y el espacio que ocuparán las entregas pendientes. Si ya no conviene el trueque, se cancela antes de retirar los bienes.
- En la [ida](pruebas/aldeas/ida.png) viajan de dos a cuatro unidades. El otro lote queda apartado en destino. La aldea receptora solo puede consumir la carga cuando llega el mercader.
- Durante el [regreso](pruebas/aldeas/vuelta.png) el mercader lleva el pago. Cuando lo entrega gana experiencia en transporte y se contabiliza el trueque. Los edificios en construcción pueden recibir suministros importados antes de tener almacén.
- Las rutas discurren por tierra transitable. Se protegen de la germinación y de las construcciones, incluidos los pasos diagonales. El tránsito progresivo marca senderos en el terreno y agiliza los viajes.

En esta fase caben hasta **tres aldeas de 24 habitantes** por valle. Hay una expedición, mudanza o misión comercial interurbana a la vez. Los habitantes de todas las aldeas siguen trabajando durante el viaje. El comercio es por trueque directo. No hay puentes, barcos ni moneda. En una región aislada o sin suficientes solares, una comunidad puede quedarse sin nuevos destinos.

## Pruebas de 130 años por semilla

Los habitantes de la tabla son las personas vivas al final. Colonos y migrantes cuentan desplazamientos de personas que llegaron a destino, separados por fundaciones y mudanzas posteriores. Un trueque cuenta el viaje de ida y regreso completo.

| Semilla | Aldeas | Habitantes por aldea | Colonos | Migrantes | Trueques |
|---|---:|---|---:|---:|---:|
| [31415](pruebas/aldeas/valle31415.txt) | 3 | 24, 23, 14 | 10 | 8 | 19 |
| [31416](pruebas/aldeas/valle31416.txt) | 3 | 24, 24, 9 | 10 | 7 | 17 |
| [414](pruebas/aldeas/valle414.txt) | 2 | 24, 24 | 6 | 6 | 17 |
| [42](pruebas/aldeas/valle42.txt) | 2 | 24, 23 | 6 | 4 | 17 |
| [8765](pruebas/aldeas/valle8765.txt) | 3 | 23, 24, 9 | 10 | 11 | 25 |

El [ensayo regional](../tests/communities.gd) comprobó cada 20 pasos la conservación de madera, piedra, fruta, grano y semillas, incluidos materiales incorporados a edificios y herramientas, cargas de los viajeros, pagos retenidos y alimentos consumidos. También verificó ocupación, reservas, parejas, menores, propietarios y población. Al final recorrió las rutas para verificar el paso por cada tramo.

En la primera prueba de 8765, la búsqueda de recursos alrededor del granero no alcanzó los materiales próximos a la plaza. Se añadió una segunda búsqueda desde la plaza y se admitieron entregas para obras sin almacén. Al repetir los 130 años, Olmeda tenía cinco edificios completos, cuatro parcelas y 27 unidades de grano.

## Persistencia y regresiones

- [Guardado entre aldeas](pruebas/aldeas/guardado.txt). Se leyó una partida de la fase de oficios con 20 habitantes. La carga durante el estudio de terrenos, la marcha de los colonos, la fundación, una mudanza, la reunión del mercader, la ida y el regreso reprodujo el estado al restaurar y los 160 pasos posteriores. Se rechazaron una reserva alterada, un mercader duplicado, una ruta inválida y una duplicación de fruta.
- [Escena completa](pruebas/aldeas/escena.txt) y [revisión de la vista regional](pruebas/aldeas/revision.txt). Después de guardar, avanzar 50 pasos y cargar, las imágenes [anterior](pruebas/aldeas/antes.png) y [posterior](pruebas/aldeas/despues.png) coincidieron en los 331 776 píxeles.
- [Ejemplo con F8](pruebas/aldeas/ejemplo.txt). Se siguió a Joel, se completó el trueque y se recuperó la partida inicial sin cambios. Después se reabrió la segunda ranura con el panel de oficios de Sauceda. El [ejecutable para Windows](pruebas/aldeas/reinicio.txt) conservó los estados manual y automático en dos procesos distintos.
- Se repitieron las comprobaciones de [agricultura](pruebas/aldeas/agricultura.txt), [balance de 30 minutos simulados](pruebas/aldeas/balance.txt), [demografía y actividades de los menores](pruebas/aldeas/demografia.txt), [herencia](pruebas/aldeas/herencia.txt), [continuidad de la fauna](pruebas/aldeas/continuidad.txt) y [generador clásico](pruebas/aldeas/clasico.txt).

## Rendimiento medido

La [medición en Windows](pruebas/aldeas/bench-31415.json) usó la partida de ejemplo, una GeForce RTX 2050, Vulkan, resolución interna de 768 × 432, cámara en movimiento y la vista de rutas abierta. La simulación a ×4 empezó con 55 personas y terminó con 54, 60 animales, 21 edificios, 22 cultivos y 46 herramientas. Durante la prueba se completó el trueque número 16.

En 22 segundos de medición tras dos de calentamiento se registraron 8 007 fotogramas sin límite de FPS. La media fue de 363,9 FPS, el percentil 95 de 4,04 ms y el percentil 99 de 5,56 ms. Un fotograma tardó 18,45 ms, por encima de los 16,67 ms del objetivo de 60 FPS. El motor informó de 100,8 MiB de vídeo. Es una prueba breve de esta escena. Los picos de los ensayos de larga duración en Godot sin renderizado corresponden a pasos de simulación bajo carga concurrente.

Las [muestras de hardware](pruebas/aldeas/hardware-31415.csv) incluyen el arranque. El uso de GPU y la VRAM ocupada corresponden a toda la tarjeta. La zona térmica TZ01 de Windows no permite identificar la temperatura específica del procesador.

| Medida | Media | Máximo |
|---|---:|---:|
| CPU del juego normalizada por el equipo | 9,94 % | 12,10 % |
| RAM del proceso | 563,57 MiB | 583,90 MiB |
| Utilización de GPU | 65,38 % | 80 % |
| VRAM de la tarjeta | 513,50 MiB | 603 MiB |
| Temperatura de GPU | 53,21 °C | 58 °C |
| Zona TZ01 | 60,60 °C | 69,10 °C |

## Repetir las pruebas

Desde la raíz del proyecto, con Godot 4.6.3 disponible como `godot`, usa PowerShell. Las pruebas de escena escriben sus capturas en `docs/pruebas/aldeas`. Los perfiles de prueba son independientes del perfil del jugador. La prueba de reinicio requiere la partida de prueba que crea `route_scene.gd`. El muestreo de la tarjeta usa `nvidia-smi`.

```powershell
godot --headless --path . --script res://tests/communities.gd -- --many --years=130
godot --headless --path . --script res://tests/route_save.gd
godot --headless --path . --script res://tests/demography.gd -- --years=85
godot --path . --script res://tests/route_scene.gd
godot --path . --script res://tests/route_example.gd
.\tests\restart.ps1 -Routes
.\tests\medir_geografia.ps1 -Routes -Seconds 22 -Seeds @(31415)
```
