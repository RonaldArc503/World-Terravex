# Cuenca del Ámbar

Simulador de reinos y aldeas agrícolas con gobiernos autónomos, guerras, conquistas, independencia, diplomacia, migraciones, navegación, pesca, comercio, familias, oficios y herencia para Windows x64, hecho con Godot 4.6.3 estándar y Forward+. Cada valle combina llanuras, relieves suaves, colinas y montañas con ríos y lagos configurables. El nombre es provisional.

## Paisaje y recuperación ambiental

[Comparar 18 escenas](docs/pruebas/paisaje/comparar.html) · [Ver el recorrido con sonido](docs/pruebas/paisaje/recorrido.mp4) · [Configuración, capturas y rendimiento](docs/PAISAJE.md)

En los mundos nuevos, las especies se agrupan por humedad, altitud y cercanía al agua. Los árboles de las partidas anteriores conservan su ubicación, edad y fruta. Tras la Bomba Zar, el suelo pasa de la ceniza a la arena y la hierba vuelve antes que las copas.

La hierba se conserva entre las parcelas y los edificios. A medida que avanza la investigación de cada aldea, aparecen losas grises en la plaza, los accesos a los talleres y las calles residenciales. Las obras entre aldeas mantienen su efecto sobre la velocidad de viaje. [Comparar el suelo de las cuatro eras y el alcance de la Zar](docs/pruebas/adoquin/comparar.html).

## Música del valle

Las tres piezas ambientales se alternan en orden aleatorio con pausas entre canciones. Al acercarte a una batalla, suena la música del frente. En **Configuración → Audio → Sonido**, el control **Música** regula las canciones y **Fauna** regula el sonido del conejo al ser cazado. [Escuchar una muestra](docs/pruebas/sonido/musica/temas.mp3) · [Controles y pruebas](docs/SONIDO.md).

## Empezar un mundo

Cada mundo nuevo empieza con vegetación y fauna, sin humanos. Abre **Criaturas → Humano** y haz clic en terreno libre con espacio para dos refugios. El primer humano funda la aldea. Cada clic válido añade una persona. Si desaparece la población, se ocultan los nombres del mapa y del Atlas. Las partidas guardadas y los ejemplos mantienen su población. [Ver la fundación y las pruebas](docs/PARTIDAS.md#mundos-sin-humanos).

## Barra de herramientas y poderes

Puedes cambiar de pestaña y activar varias opciones sin cerrar el menú. Toca el mundo o fuera de la barra para cerrarla. Si acabas de elegir un poder o criatura, ese toque también indica el destino.

Cada reino tiene un máximo de **4.000 humanos vivos** entre todas sus aldeas. [Cómo se cuentan los habitantes y qué ocurre con las partidas antiguas](docs/FAMILIAS.md#población-actual).

La barra tiene ocho controles. **Mundo** reúne entorno, río y clima. **Criaturas** permite colocar animales y personas. En **Armas → Naturaleza** puedes lanzar rayos, incendiar y apagar. En **Armas → Poderes** puedes usar el agujero negro, la Bomba Zar, la bomba nuclear y el Guantelete del Eclipse. [Ver efectos, recuperación del terreno y migraciones](docs/PODERES.md) o [reproducir la demostración](docs/pruebas/impacto/demo.mp4). Repite la herramienta o pulsa Esc para soltarla. **Reinos** agrupa gobierno, aldeas, desarrollo y territorio. **Mapa** abre el Atlas. **Configuración** contiene partidas, gráficos, sonido, vista, controles y ejemplos. Los dos botones de la derecha controlan pausa y velocidad.

[Recorrido de 14 segundos](docs/pruebas/menu/recorrido.mp4) · [Ubicación de las herramientas y pruebas](docs/MENU.md)

En **Reinos → Gobierno → Paz**, toca dos reinos para terminar su guerra y formar una alianza. Las aldeas de las islas pueden fundar colonias por mar y los aliados construyen puentes desde ambos extremos. [Guía del archipiélago](docs/ARCHIPIELAGO.md).

En **Reinos → Gobierno → Incitar a guerra**, toca primero al atacante y luego al objetivo. En **Reinos → Territorio → Guerras** se activan las flechas que muestran quién ataca a quién. [Ver la demostración](docs/pruebas/guerras_ui/guerra.mp4) · [Reglas de guerra y alianzas](docs/MENU.md#incitar-a-guerra)

## Fase 16.6 · Escala y estabilidad

Las aldeas grandes consultan las entregas en curso sin recorrer todo el censo en cada búsqueda. Los soldados agrupados se pueden seleccionar directamente en la formación. El autoguardado verifica los datos escritos sin reconstruir dos veces la población. Se conservan el formato de las partidas, el nivel de detalle y la simulación individual fuera de cámara.

En una hora activa con 2.200 habitantes iniciales, la simulación completó 36.000 pasos a ×1 y registró 58,95 FPS de media. Hubo tirones de hasta 95,49 ms y la memoria siguió creciendo. [Resultados, límites y reproducción del ensayo](docs/ESCALA-16.6.md).

## Fase 16.5.3 · Lluvia y tormentas

El clima cambia solo. Los rayos pueden incendiar árboles y la lluvia reduce la propagación del fuego y ayuda a apagar árboles y tejados. Para ver una descarga, centra la cámara sobre un bosque seco y elige **Mundo → Clima → Tormenta**. Puedes visitar el último impacto desde el mismo menú. Vuelve a **Automático** para reanudar el ciclo natural.

[Vídeo con sonido](docs/pruebas/1653/tormenta.mp4) · [Controles](docs/pruebas/1653/menu.png) · [Clima, incendios y pruebas](docs/CLIMA-16.5.3.md)

## Fase 16.5.2 · El fuego llega a las casas

En **Armas → Naturaleza → Incendiar**, elige un árbol cerca de una vivienda. Las chispas pueden encender el tejado. Los aldeanos buscan agua y vuelcan una cubeta de píxeles con un gesto corto. Las personas y los animales expuestos intentan escapar y pueden morir si quedan atrapados. **Mundo → Entorno → Ecosistema** muestra las bajas por incendio.

[Vídeo del lanzamiento](docs/pruebas/1652/cubeta.mp4) · [Incendio en una casa](docs/pruebas/1652/tejado.png) · [Sonido, evacuación y pruebas](docs/INCENDIOS-16.5.2.md)

## Fase 16.5.1 · Incendios y vida en el valle

En **Armas → Naturaleza → Incendiar**, elige un árbol cerca de una aldea. Los vecinos que detecten el incendio recogerán agua y correrán a apagarlo. **Armas → Naturaleza → Apagar** permite intervenir directamente. Para soltar la herramienta, repite la opción del menú o pulsa Esc.

La aldea cambia de aspecto con cada época. Visita **Reinos → Desarrollo → Molino** para ver sus obras. Los lobos hambrientos y los jabalíes pueden herir a los adultos. Los vecinos también pueden cazar. Al alejar la cámara, señala un punto de color para ver el nombre completo del reino y su población.

[Ver el lanzamiento de agua](docs/pruebas/1651/cubeta.mp4) · [Guía, capturas y rendimiento con 3.000 llegadas](docs/VALLE-16.5.1.md)

## Fase 16.5 · Fase C · Dinastías y política

Pulsa el nombre de un reino o abre **Reinos → Gobierno → Casas → Corte**. En **Rasgos** puedes comparar los 15 atributos del gobernante. **Linaje** muestra su familia, el consejo y la ley sucesoria. **Pactos** identifica a los aliados, los vasallos, quién inició una guerra y por qué. **Anales** conserva la historia de la casa.

Los gobernantes deciden según su carácter, sus reservas y las amenazas del valle. Un matrimonio puede crear derechos hereditarios. Una crisis de legitimidad puede dividir un imperio. Para observar la simulación basta con dejar correr el tiempo.

[Guía, fuentes históricas, escenarios de prueba y rendimiento](docs/DINASTIAS-16.5.md)

## Fase 16.4.9 · Arranque y defensa de fronteras

El valle prepara la primera vista durante la carga. El reloj y el autoguardado esperan a que la partida esté lista.

Cuando un reino invade terreno que otro mantiene, se declara la guerra. Abre **Reinos → Territorio → Disputas** para localizar la incursión y **Reinos → Gobierno → Guerras** para ver el motivo. La guardia marcha hasta la zona para recuperarla. Una tregua o una alianza protege la frontera.

[Mediciones de arranque y pruebas de defensa territorial](docs/INICIO-16.4.9.md)

## Fase 16.4.8 · Tala y labores del campo

Acércate a un leñador para oír las ramas cuando cae el árbol. En los cultivos, dos golpes de azada se alternan al arar y la siega suena cuando se recoge el trigo. Regula estos efectos en **Configuración → Audio → Sonido → Oficios**.

[Guía y pruebas de sonido](docs/SONIDO.md) · [Niveles de los 46 recursos](docs/pruebas/sonido/niveles.csv)

## Fase 16.4.7 · Población, expansión y guerras

Abre **Reinos → Aldeas → Familias** para ver quién espera un bebé y qué puede frenar el crecimiento. **Reinos → Gobierno → Anales** reúne nacimientos, bajas, expediciones, fundaciones y tratados con su año.

En **Reinos**, activa **Mostrar alianzas** o **Mostrar enemigos** y elige un territorio o su nombre. El celeste identifica aliados directos y el rojo a los enemigos en guerra. Desactiva el modo para recuperar los colores originales. Con **Ver ejércitos** puedes inspeccionar una guardia o columna y pulsar otra vez para seguirla.

[Informe técnico y pruebas](docs/AUDITORIA-16.4.7.md) · [Diplomacia](docs/pruebas/mundo-1647/aliados.png) · [Ejércitos en marcha](docs/pruebas/mundo-1647/marcha.png) · [Anales](docs/pruebas/mundo-1647/anales.png)

## Fase 16.4.6 · El sonido del valle

Abre **Configuración → Audio → Sonido** para ajustar ambiente, oficios, fauna, combate, música e interfaz. Puedes silenciar todo sin perder los niveles. El mezclador recuerda tus preferencias al volver a abrir el juego.

Acércate al río, cambia entre día y noche y busca una fogata. El viento de la vista mundial cede espacio a las aves, el agua y el trabajo de los aldeanos. Cerca de un frente de guerra se suma una entrada musical.

[Guía de sonido y pruebas](docs/SONIDO.md) · [Mezclador](docs/pruebas/sonido/mezclador.png) · [Niveles del banco](docs/pruebas/sonido/niveles.csv)

## Fase 16.4.5 · Fase C · Casas, vasallaje y guerras civiles

Abre **Configuración → Batallas → Guerra civil**. Ámbar y Olmeda desafían a Sauceda y Ribera sigue leal. Pulsa una etiqueta o abre **Reinos → Gobierno → Casas** para ver quién aporta habitantes y soldados. Acerca la cámara para distinguir las casas, sus fronteras y el avance de cada invasión.

Los ejércitos reúnen contingentes, reservan una guarnición y envían refuerzos. Los heridos siguen en combate. Tras recuperar sus barrios, los defensores pueden organizar una contraofensiva.

[Reglas y pruebas de la fase C](docs/CASAS.md) · [Vista mundial](docs/pruebas/casas/coronas.png) · [Invasión de Ribera](docs/pruebas/casas/asedio.png)

![Censo de Sauceda y su casa vasalla Ribera](docs/pruebas/casas/censo.png)

## Fase 16.4.4 · Cámara libre en los bordes del mundo

Apunta a una casa, una persona o una esquina y gira la rueda. Ese punto se mantiene bajo el cursor mientras cambia el zoom. Puedes arrastrar la vista más allá de la línea discontinua azul sin ampliar el terreno.

**Configuración → Vista → Panorámica** o **Inicio** encuadra el valle. **Configuración → Vista → Margen** cambia el espacio de navegación y el encuadre general. Cada partida conserva el ajuste.

[Controles y pruebas](docs/CAMARA.md) · [Mundo completo](docs/pruebas/camara/mundo-384.png) · [Esquina](docs/pruebas/camara/esquina.png) · [Menú Vista](docs/pruebas/camara/vista.png)

## Fase 16.4.3 · Defensa civil y mapa de alianzas

Abre **Configuración → Batallas → Dos guerras**, reanuda la partida y selecciona un vecino de Sauceda. Su ficha muestra el carácter y la reacción al ataque. Los aldeanos interrumpen sus tareas, se refugian o se defienden con piedras. Al terminar el peligro local, los supervivientes regresan a pie.

En **Reinos → Territorio → Alianzas**, cada grupo aliado comparte un color en el terreno, las etiquetas y **Mapa → Territorios**. Desmarca la opción para volver a los colores de cada reino.

[Comportamiento y pruebas](docs/DEFENSA_CIVIL.md) · [Defensa con piedras](docs/pruebas/civiles/piedras.png) · [Mapa de alianzas](docs/pruebas/civiles/alianzas.png) · [Colores originales](docs/pruebas/civiles/reinos.png)

## Fase 16.4.2 · Invasiones, contraofensivas y batallas masivas

![La defensa recupera barrios de Sauceda](docs/pruebas/legion/barrios.png)

Abre **Configuración → Batallas → Dos guerras** y pulsa **▶**. En cada localidad invadida, la barra de conquista muestra la presión militar, el atacante que lleva la iniciativa y si la defensa recupera terreno. Activa el mapa político para distinguir los distritos ocupados y las zonas en disputa. El panel **Reinos → Gobierno → Guerras** permite seguir cada columna.

[Reglas y pruebas de rendimiento](docs/INVASIONES.md) · [Batalla multitudinaria](docs/pruebas/legion/mil.png) · [Detalle del combate](docs/pruebas/legion/contacto.png)

## Fase 16.4.1 · Murallas continuas y movimiento de tropas

Las aldeas conectan sus defensas con lienzos de madera o piedra. Los caminos próximos comparten un portón principal y el resto de pasos conservan su altura libre. Las partidas anteriores se adaptan al reanudar la simulación donde lo permite el terreno.

La vanguardia entra en combate mientras llegan los refuerzos. Los soldados siguen moviéndose durante el asedio y la ocupación, y comienzan la retirada donde terminaron de luchar.

[Ver la corrección y las pruebas](docs/MUROS-Y-TROPAS.md) · [Olmeda](docs/pruebas/muros/olmeda.png) · [Combate](docs/pruebas/muros/combate.png)

## Fase 16.4 · Guerras estratégicas y diplomacia

![Dos campañas simultáneas vistas desde Sauceda](docs/pruebas/estrategia/guerras.png)

1. Abre **Configuración → Batallas → Dos guerras**. Recibirás una copia independiente y en pausa. Acércate al patio de Sauceda y pulsa **▶** para ver la defensa.
2. En **Reinos → Gobierno → Guerras** cambia de conflicto con las flechas. Pulsa una columna para seguirla, una ciudad para visitarla o **Crónica** para consultar las guerras concluidas.
3. **Reinos → Gobierno → Diplomacia** muestra las relaciones de cada gobierno. **Ejército** conserva la ficha de cada soldado, su equipo y la guerra asignada. Puedes activar por separado aliados, enemigos, guerras, zonas disputadas y columnas.

El resultado de cada batalla influye en la guerra. Las tropas pueden retirarse, volver con refuerzos o mantener la ocupación hasta la rendición. Los tejados, estandartes, uniformes y fronteras cambian de color al cambiar la soberanía.

[Informe de la fase 16.4](docs/ESTRATEGIA.md) · [Diplomacia](docs/pruebas/estrategia/diplomacia.png) · [Mapa](docs/pruebas/estrategia/mapa.png) · [Movimientos de combate](docs/pruebas/estrategia/poses.png)

## Fase 16.3 · Rendimiento, autoguardado y Atlas

- Los aldeanos que salen de cámara siguen viviendo, trabajando y combatiendo. El juego omite actualizaciones visuales fuera del encuadre y comparte las búsquedas de recursos agotados. Se conservan la resolución, las sombras, los efectos y el crecimiento de la población.
- **Atlas** muestra el avance al preparar cada mapa. Puedes cambiar de capa o salir mientras se dibuja. Al volver a abrirlo se reutilizan las capas del valle y se actualizan las zonas que han cambiado.
- El autoguardado conserva el instante en que se cumplieron 60 segundos activos. La preparación del bosque continúa durante varios fotogramas. **F3** muestra el tiempo de simulación del fotograma y los milisegundos simulados pendientes.

[Mediciones y pruebas de la fase 16.3](docs/RENDIMIENTO-16.3.md) · [Cómo se guarda una partida](docs/PARTIDAS.md)

## Fase 16.2 · Ejército permanente y defensa civil

![Soldados de Sauceda y su equipo individual](docs/pruebas/ejercito/ejercito.png)

- Abre **Reinos → Gobierno → Ejército** y pulsa una ficha para seguir a ese soldado. **Parte de guerra** conserva la información de campañas, treguas e independencia.
- Abre **Configuración → Batallas → Arqueros** y pulsa **▶** a ×1. Los golpes con daño enrojecen al objetivo. Las chispas indican un bloqueo o un choque de armas. La flecha puede fallar si el objetivo se mueve.
- En **Reinos → Aldeas → Habitantes** verás quién huye, quién se defiende y cuántos vecinos están **A salvo** en cada edificio.

[Reglas y pruebas de la fase 16.2](docs/EJERCITO.md) · [Flecha en vuelo](docs/pruebas/ejercito/vuelo.png) · [Refugios](docs/pruebas/ejercito/refugios.png) · [Seguimiento](docs/pruebas/ejercito/seguimiento.png)

## Fase 16.1 · Territorios vivos

![Cuatro dominios con sus fronteras sobre las orillas del río](docs/pruebas/territorios/territorios.png)

- En **Reinos → Territorio → Territorios**, activa los colores sobre el relieve y pulsa una zona para consultar su aldea, gobernante, familias, superficie y crecimiento. **Mostrar fronteras** permite dejar solo el contorno. Los nombres y la ficha territorial también se pueden mostrar u ocultar.
- En **Configuración → Batallas → Territorios** puedes ver cuatro administraciones. **Configuración → Ejemplos → Reinos** muestra a Sauceda y Ámbar bajo la misma corona. En ese ejemplo abre **Reinos → Territorio → Territorios** para ver el dominio compartido.
- La expansión sigue a los hogares, cultivos, talleres y obras permanentes. El territorio sigue evolucionando con la capa apagada. Los caminos físicos siguen visibles y la vista política deja ocultas las líneas del mapa de rutas.

[Reglas y pruebas de la fase 16.1](docs/TERRITORIOS.md) · [Menú Reinos](docs/pruebas/territorios/menu.png) · [Sauceda](docs/pruebas/territorios/informacion.png) · [Dos aldeas bajo la misma corona](docs/pruebas/territorios/reino.png)

## Fase 16 · Caminos y murallas

![Olmeda defiende la entrada del camino de Ámbar](docs/pruebas/murallas/asedio.png)

- En **Configuración → Batallas → Asedio**, pulsa **▶** a ×1 para ver a los arqueros en las torres, el combate al pie del muro y la retirada.
- En **Reinos → Desarrollo → Murallas** puedes visitar cada puerta, seguir al constructor y consultar el avance de los caminos. El pavimento acelera el paso un 25 %. Las líneas de rutas se siguen mostrando solo al abrir su vista.
- Las aldeas sitúan hasta dos portones principales en los extremos de la defensa. Levantan empalizadas, las refuerzan con piedra y reparan las brechas con sus propias reservas. Las puertas se cierran al acercarse una columna enemiga por el camino protegido.

[Reglas y pruebas de la fase 16](docs/MURALLAS.md) · [Camino](docs/pruebas/murallas/road.png) · [Empalizada](docs/pruebas/murallas/madera.png) · [Reparación](docs/pruebas/murallas/reparacion.png)

## Fase 15.1 · Aldeas independientes y edad de los habitantes

En **Criaturas → Humano**, apunta lejos de una aldea y comprueba el aviso de fundación. El primer clic en un sitio viable crea una aldea con un habitante y concejo propio. Sigue haciendo clic en la misma zona para sumar vecinos. Puedes hacerlo en pausa.

El mundo conserva su ritmo de investigación. A ×4 pasan 9 segundos por año del mundo, mientras que un adulto cumple años cada 36 segundos y a partir de los 60 cumple años cada 45. Los habitantes que descansan al aire libre permanecen de pie.

[Reglas y pruebas de la fase 15.1](docs/PIONEROS.md) · [Primeros vecinos](docs/pruebas/pioneros/fundacion.png) · [La aldea 25 años después](docs/pruebas/pioneros/independiente.png)

## Fase 15 · Urbanismo, molinos y combate

![Luis trabaja junto al molino de Ámbar](docs/pruebas/molinos/aspas.png)

- En **Configuración → Ejemplos → Molino**, pulsa **▶** para ver girar las aspas. Desde **Reinos → Desarrollo → Molino** puedes visitar el molino, la panadería y el silo de cada aldea y ver las reservas de harina y pan.
- Las aldeas dejan espacio entre edificios y organizan el crecimiento en calles y campos. Las nuevas obras respetan una separación mínima de 3 m entre edificios, 2 m junto a cultivos y accesos al agua y 4 m alrededor del molino. Las construcciones antiguas conservan su posición.
- Los nombres se ven sin abrir ningún menú. Las espadas cruzadas identifican a los dos bandos de una campaña activa. Para consultar los trayectos, abre **Reinos → Aldeas → Rutas**.
- En **Configuración → Batallas → Arqueros**, reanuda el tiempo a ×1. Cada golpe o proyectil que alcanza a un combatiente lo tiñe de rojo brevemente. Las flechas son varillas con punta metálica que tardan entre 0,3 y 0,6 s a ×1 desde la fase 16.2.

[Reglas y pruebas de la fase 15](docs/MOLINOS.md) · [Calles](docs/pruebas/molinos/calles.png) · [Batalla](docs/pruebas/molinos/arqueros.png) · [Nombres sin rutas](docs/pruebas/molinos/nombres.png)

## Fase 14 · Barrios y defensa

![Entrenamiento en el patio de armas de Ámbar](docs/pruebas/barrios/patio.png)

Abre **Configuración → Ejemplos → Barrios** para ver a un arquero y un caballero en el patio de armas. Pulsa **▶** para que avance la aldea. A velocidad ×4 se pueden ver las dos torres de vigía al cabo de unos 30 segundos de simulación continua.

- En **Reinos → Desarrollo → Barrios**, pulsa **Afueras** para ver las casas nuevas y los campos, o recorre los pozos y las torres con sucesivos clics. Elige otra aldea en la misma ficha para comparar su tecnología y su arsenal.
- Si llegan muchos vecinos, la aldea busca solares más alejados y puede construir dos viviendas a la vez. Las familias comen cerca de sus casas y eligen entre el río y los pozos para beber y regar.
- En **Reinos → Gobierno → Ejército → Parte de guerra**, sigue una campaña. Los soldados se reúnen en el patio y vuelven a sus puestos con su equipo al terminar. Los caballeros luchan a pie con espada y coraza.

[Reglas y pruebas de la fase 14](docs/BARRIOS.md) · [Distribución de habitantes](docs/pruebas/barrios/reparto.png) · [Torre y pozo](docs/pruebas/barrios/torre.png) · [Combate](docs/pruebas/barrios/batalla.png)

## Fase 13 · Navegación y colonias fluviales

![La Alondra recoge la red cerca del puente de Ámbar](docs/pruebas/fluvial/pesca.png)

Abre **Configuración → Ejemplos → Navegación** y pulsa **▶** para acompañar a la Alondra. Lleva cuatro unidades de grano de Ámbar a Sauceda. Al entregar la carga, el comerciante embarca el pago y vuelve a casa.

- En **Mundo → Entorno → Río** puedes cambiar de aldea, consultar el tramo explorado, ver el muelle y seguir el barco. Arrastra sobre el agua para soltar la cámara. **Aldeas y rutas** dibuja el trayecto fluvial activo en turquesa.
- Con muelle, madera y mano de obra, los vecinos construyen su propio barco. Exploran el cauce, pescan, intercambian excedentes y buscan terrenos donde fundar otra aldea. La cuarta comunidad de una región se funda por río.
- También puedes llegar al puerto desde **Reinos → Aldeas → Puerto**. Las teclas **0** y **9** abren el puerto y el ejemplo respectivamente.

[Reglas y pruebas de la fase 13](docs/NAVEGACION.md) · [Astillero](docs/pruebas/fluvial/astillero.png) · [La Alondra](docs/pruebas/fluvial/comercio.png) · [Colonos hacia Ribera](docs/pruebas/fluvial/colonos.png) · [Ruta del desembarco](docs/pruebas/fluvial/expedicion.png)

## Fase 12 · Culturas, creencias y arquitectura

![Sauceda y el Espíritu del río](docs/pruebas/culturas/cultura.png)

Abre **Configuración → Ejemplos → Culturas** para visitar Sauceda en el año 240. En **Reinos → Desarrollo → Cultura** puedes centrar la cámara en la fogata, el muelle, el puente o la estatua. Prueba **Mundo → Entorno → Día / noche** en la fogata. Al cambiar de aldea podrás comparar sus creencias, ritos y edificios.

- Arrastra con el **botón izquierdo** para recorrer el valle. La rueda acerca la zona bajo el puntero. Al alejarte mucho se simplifica el dibujo y el mundo sigue activo.
- Los mundos nuevos miden **384 × 384 m** por defecto. Los mundos guardados conservan su tamaño. En **Configuración → Partida → Cargar** puedes elegir el lado del mapa.
- En **Criaturas**, cada clic sobre terreno válido incorpora un animal o un adulto. Los vecinos que esperan vivienda cuentan para decidir cuándo ampliar las casas y los cultivos. Puedes consultar la demanda de camas y recorrer las viviendas desde **Reinos → Aldeas**.

[Reglas y pruebas de la fase 12](docs/CULTURAS.md) · [Puente](docs/pruebas/culturas/bridge.png) · [Rito nocturno](docs/pruebas/culturas/noche.png) · [Barrio en expansión](docs/pruebas/culturas/barrio.png)

## Fase 11 · Tecnología, arsenales y bajas

![Taller y avances de Ámbar](docs/pruebas/tecnologia/taller.png)

Abre **Reinos → Desarrollo → Tecnología** para ver qué investiga cada comunidad, quién fabrica equipo y cuántas piezas están en uso. Al construir la casa comunal, los vecinos eligen sus avances según sus oficios, reservas y relaciones.

En **Configuración → Ejemplos → Tecnología**, pulsa **Ejército → Seguir a Fran** y reanuda el tiempo para acompañar a cuatro soldados de Ámbar. En **Reinos → Gobierno** puedes consultar la crónica de la batalla y los nombres de los caídos.

[Reglas y pruebas de la fase 11](docs/TECNOLOGIA.md) · [Arsenal](docs/pruebas/tecnologia/arsenal.png) · [Batalla](docs/pruebas/tecnologia/batalla.png) · [Crónica](docs/pruebas/tecnologia/cronica.png)

## Fase 10 · Ejércitos y criaturas

![Ejército de Ámbar camino de Sauceda](docs/pruebas/guerras/campana.png)

- Abre **Configuración → Batallas → Guerra**. El juego guarda tu mundo y abre una copia en pausa. Pulsa **Seguir a Sofía** y reanuda el tiempo para ver el combate. En **Reinos → Gobierno → Ejército** puedes consultar la autonomía, las tropas y las treguas de cada aldea. **Ver fronteras** muestra quién controla cada territorio.
- Abre **Criaturas**, elige una especie o **Humano** y haz clic en tierra transitable. Cada clic válido añade un individuo, incluso en pausa. Los adultos se incorporan a una aldea accesible a 24 m o menos de su plaza o a 10 m de una puerta. Más lejos pueden fundar la suya. Pulsa **Terminar** o usa el botón derecho para salir.

[Reglas y pruebas de la fase 10](docs/GUERRAS.md) · [Criaturas](docs/pruebas/guerras/criaturas.png) · [Batalla](docs/pruebas/guerras/batalla.png) · [Conquista](docs/pruebas/guerras/conquista.png)

![La reina Elsa y el reino de Ámbar](docs/pruebas/reinos/reinos.png)

## Explorar la fase 9 con el ratón

En el [ejecutable local para Windows](build/CuencaDelAmbar.exe) o en la escena principal de Godot, abre **Configuración → Ejemplos → Reinos**. Se guarda el mundo actual y se crea una copia en pausa en el año 116. Ámbar y Sauceda comparten corona. Olmeda conserva su independencia.

- En **Reinos → Gobierno**, elige la aldea, pulsa el retrato para seguir al gobernante o abre **Ver fronteras**. El atlas muestra la influencia de cada gobierno. La crónica se recorre con las flechas.
- **Reinos → Aldeas** reúne familias, oficios, viviendas, campos, rutas y viajes. **Mundo** permite observar animales, intervenir en la vegetación y controlar la luz. **Configuración** incluye la ayuda y el panel de rendimiento.
- En **Configuración → Partida → Cargar** puedes volver a otro mundo o crear uno desde cero. Arrastra con el botón izquierdo o central para mover la cámara y con el derecho para girar. Usa la rueda para acercarte o alejarte.

[Reglas, pruebas y rendimiento](docs/REINOS.md) · [Menú](docs/pruebas/reinos/menu.png) · [Territorios](docs/pruebas/reinos/atlas.png) · [Gobernante](docs/pruebas/reinos/gobernante.png)

Para jugar desde el repositorio, importa `project.godot` en Godot 4.6.3 y ejecuta la escena principal. La carpeta local `build/` se excluye de Git. Con las plantillas de exportación instaladas, crea esa carpeta y usa el preajuste **Windows**. Las etiquetas `fase-8`, `fase-9`, `fase-10`, `fase-11`, `fase-12` y `fase-13` identifican las versiones de aldeas, reinos, guerras, tecnología, culturas y navegación. Las etiquetas `fase-14`, `fase-15`, `fase-15.1` y `fase-16` corresponden a barrios, urbanismo y molinos, edad y fundación de aldeas, y fortificaciones. La etiqueta `fase-16.1` incorpora los territorios dinámicos y `fase-16.2` añade el ejército permanente, la defensa civil y el combate táctico. La etiqueta `fase-16.3` reúne los cambios de rendimiento, guardado y Atlas. La etiqueta `fase-16.4` incorpora los frentes simultáneos, la ocupación y las animaciones de combate. La revisión `fase-16.4.1` conecta los muros y corrige el movimiento en campaña. La revisión `fase-16.4.2` añade el control militar de barrios, las contraofensivas y el procesamiento en paralelo de batallas grandes. La revisión `fase-16.4.3` añade temperamentos, evacuaciones y defensa con piedras, junto con la vista de territorios por alianza. La revisión `fase-16.4.4` separa el límite de la cámara del terreno y conserva el punto bajo el cursor en todo el mapa. La etiqueta `fase-16.4.5` integra la fase C con casas vasallas, censos, guerras civiles y contraofensivas.

![Tres aldeas y un comerciante en camino](docs/pruebas/aldeas/rutas.png)

## Visitar las aldeas y seguir un trueque

Abre **[CuencaDelAmbar.exe](build/CuencaDelAmbar.exe)**. Pulsa **V** para ver las aldeas, las reservas de cada comunidad y las rutas. Pulsa **1–4** o elige una aldea con el ratón para visitarla. **Y** sigue al viajero activo y **M** abre el atlas. **B** vuelve a la aldea seleccionada.

Con **F8** puedes guardar el mundo actual y crear una copia jugable del ejemplo de tres aldeas. Empieza en pausa en el año 113, con 55 habitantes. Pulsa **Y** y después **Espacio** para acompañar a Joel. **F9** permite volver al mundo anterior. Cada uso de **F8** crea una partida nueva.

En un valle regional normal, las familias salen cuando hay suficiente población, provisiones y tierras conectadas. Las nuevas aldeas levantan sus edificios, producen, consumen y negocian con las demás. Hay hasta cuatro asentamientos de origen automático. Desde la fase 15.1 puedes fundar más aldeas con el menú **Criaturas** si hay terreno adecuado. Desde la fase 12 la población de cada una puede superar las 24 personas.

[Reglas, capturas y pruebas en cinco semillas](docs/ALDEAS.md) · [Expedición](docs/pruebas/aldeas/fundacion.png) · [Mercader](docs/pruebas/aldeas/mercader.png) · [Olmeda](docs/pruebas/aldeas/olmeda.png)

## Observar los oficios y la herencia

Abre **[CuencaDelAmbar.exe](build/CuencaDelAmbar.exe)** y pulsa **O**. El panel de oficios muestra agricultura, construcción, tala, minería, recolección y transporte. Haz clic en un habitante para ver sus conocimientos, herramientas y propiedades. Con **Esc** vuelves al resumen. Las marcas **R** y **V** abren los refugios y las viviendas en propiedad. En la ficha de un edificio, pulsa el nombre del titular para seguirlo.

Cada trabajo terminado aporta experiencia. Los adultos pueden enseñar su especialidad a sus hijos de 8 a 17 años cuando coinciden junto a la vivienda. A los 18 pueden trabajar con la preparación adquirida. Los bienes personales pasan a los familiares al fallecer el titular. Una misma persona puede vivir en un edificio y ser titular de otro.

Los guardados regionales anteriores siguen funcionando. Quienes ya vivían en la aldea conservan su edad, familia, inventarios comunes y tareas. La experiencia profesional se registra desde la actualización.

[Reglas y pruebas](docs/OFICIOS.md) · [Clase en familia](docs/pruebas/oficios/clase.png) · [Maestría](docs/pruebas/oficios/maestro.png) · [Herencia](docs/pruebas/oficios/herencia.png) · [Titular de un inmueble](docs/pruebas/oficios/propiedad.png)

## Seguir a una familia

Los habitantes forman parejas y pueden tener hijos tras completar los dos refugios. El intervalo entre nacimientos aumenta cuando se comparten viviendas. Las familias pueden mudarse por carretera a provincias menos pobladas del mismo imperio. La aldea abre más campos y construye viviendas familiares a medida que aumenta la población. Cada año dura 36 segundos de simulación. A ×4 transcurren nueve segundos reales por año.

Pulsa **L** para abrir Familias. Selecciona una persona y haz clic en sus padres, pareja, hijos o vivienda. Usa **Re Pág / Av Pág** para cambiar de página y **1–6** para seguir a un habitante de la página actual. Con **U** puedes recorrer las viviendas familiares. Pulsa **B** para volver a la vista general. Si tienes un guardado regional de la fase agrícola, puedes seguir en tu aldea.

[Cómo se forman los hogares y pruebas de 300 años](docs/FAMILIAS.md) · [Nacimiento](docs/pruebas/familias/bebe.png) · [Infancia](docs/pruebas/familias/infancia.png) · [Familia de Vega](docs/pruebas/familias/familia.png) · [Vivienda](docs/pruebas/familias/vivienda.png)

## Ver crecer la aldea

Después de terminar los dos refugios, los seis habitantes buscan una llanura fértil, preparan el suelo y cultivan trigo y cebada. Construyen el granero para guardar la cosecha, un almacén para la madera y la piedra y una casa comunal con tres plazas de descanso. La expansión depende del terreno, las entregas y el consumo.

- Pulsa **G** tres veces desde ×1 para observar la simulación a ×4. La primera cosecha depende del terreno y de cuándo añadas a los habitantes.
- **B** encuadra la aldea y **J** recorre los campos. También puedes hacer clic en el terreno o en las filas del panel lateral para consultar las existencias, la fertilidad y el avance del trabajo.
- **M** y luego **5** muestra el suelo alrededor de los cultivos. Los campos maduros aparecen en dorado. Pasa el cursor por una parcela para leer su estado.

Los valles regionales ya guardados adoptan esta fase al continuar. Para cultivar si vienes de un valle clásico sin atlas, usa **F9 → Nueva partida**. Tu mundo anterior sigue disponible.

[Cómo crece la aldea y pruebas](docs/AGRICULTURA.md) · [Siega](docs/pruebas/agricultura/siega.png) · [Granero](docs/pruebas/agricultura/granero.png) · [Almacén](docs/pruebas/agricultura/almacen.png) · [Casa comunal](docs/pruebas/agricultura/casa.png)

## Crear y explorar el nuevo terreno

Abre **F9 → Nueva partida**. Usa **Al azar** o escribe una semilla. Cada propuesta empieza con llanuras, sin colinas ni montañas. Con **Ríos = 0** puedes elegir lagos aislados o dejar también **Lagos = 0** para generar tierra firme. Los manantiales permiten beber y regar. Los controles de tamaño, fauna, relieve, bosque, recursos y fertilidad siguen disponibles. [Ver la configuración y los mapas](docs/GEOGRAFIA.md).

Pulsa **M** para abrir el atlas en los mundos nuevos. Elige una capa con la rueda o **1–9**, pasa el cursor por el mapa y haz clic para llevar la cámara a ese lugar. **Esc** vuelve a la partida.

[Llanura del oeste](docs/pruebas/geografia/31415-valle.png) · [Configuración](docs/pruebas/geografia/nueva.png) · [Atlas](docs/pruebas/geografia/atlas-2.png) · [Pradera](docs/pruebas/geografia/31415-pradera.png) · [Lago](docs/pruebas/geografia/31415-lago.png) · [Generación y pruebas](docs/GEOGRAFIA.md)

## Observar a los primeros habitantes

Abre **`build/CuencaDelAmbar.exe`**. La primera vez, el grupo empieza desde cero. Al abrir el juego de nuevo se reanuda el último guardado disponible. Seis adultos buscan comida y agua, descansan, transportan materiales y levantan dos refugios. No hace falta asignarles tareas. El panel de la derecha muestra qué hace cada individuo y el avance de cada obra.

Pulsa **B** para centrar el campamento. Selecciona un nombre o usa **1–6** para seguir a alguien. Verás su ruta, su carga y sus niveles de hambre, sed y energía. Haz clic sobre una obra para consultar las entregas y el material pendiente. Pulsa **G** para acelerar la simulación y **Espacio** para detenerla.

[Terreno inicial](docs/pruebas/aldea/inicio.png) · [Transporte](docs/pruebas/aldea/transporte.png) · [Armazón](docs/pruebas/aldea/estructura.png) · [Techo](docs/pruebas/aldea/tejado.png) · [Refugio](docs/pruebas/aldea/refugio.png) · [Informe de pruebas](docs/ASENTAMIENTO.md)

## Guardar y continuar

**F5** guarda el mundo en juego. **F9** abre el menú de partidas y suspende la simulación. Selecciona un mundo y pulsa **Cargar** junto al punto manual o automático. Al volver al mismo mundo desde un punto anterior, confirma el cambio. El tiempo con el juego cerrado no se simula.

Cada mundo mantiene un guardado manual, uno automático y un respaldo anterior por tipo. El guardado automático se realiza cada 60 segundos de juego activo, al cambiar de mundo y al cerrar normalmente la ventana. **Guardar copia** crea una partida independiente a partir del momento actual y la deja activa. **Nueva partida** permite elegir nombre y semilla.

En **F9**, selecciona un mundo anterior y pulsa **Eliminar** o **Supr**. Confirma el nombre y la semilla para enviarlo a la papelera junto con sus respaldos. Para eliminar el mundo activo, abre otro primero.

[Menú de partidas](docs/pruebas/semillas/semillas-lista.png) · [Ubicación de los archivos, recuperación y pruebas](docs/PARTIDAS.md)

## Probar el ecosistema

Pulsa **F2** para ver el valle y la bolsa. Selecciona un manzano con fruta roja y pulsa **F** para recogerla. Cada manzana recogida da una semilla. También tienes seis semillas al empezar. Con **P**, elige suelo libre y húmedo y haz clic cuando el círculo sea verde. Sigue el progreso del árbol en la ficha inferior. Con **G** puedes acelerar la simulación hasta ×5. Los animales pueden reservar y comer fruta antes de que la recojas.

Al seleccionar un árbol joven o adulto, **X** lo tala y añade madera a la bolsa. En una roca suelta, **X** extrae piedra. También puedes pulsar los botones de la ficha. Elige un animal con **Tab** para observar su recorrido y sus necesidades.

[Siembra](docs/pruebas/eco/semilla.png) · [Crecimiento](docs/pruebas/eco/joven.png) · [Fructificación](docs/pruebas/eco/adulto.png) · [Seguimiento](docs/pruebas/eco/ruta.png)

## Abrir

Ejecuta `build/CuencaDelAmbar.exe` o importa `project.godot` en Godot y pulsa F5. La escena inicial se genera al ejecutar. El editor en reposo muestra el nodo raíz vacío. La ventana predeterminada mide 1536 × 864 y la resolución artística es 768 × 432 a 16:9. Otras proporciones amplían el área visible.

| Control | Acción |
|---|---|
| Arrastrar con botón izquierdo o central, o WASD | Mover la cámara |
| Q / E o arrastrar con botón derecho | Girar |
| Rueda | Acercar y alejar manteniendo fijo el punto bajo el puntero |
| Inicio | Encuadrar el mundo completo con el margen elegido en Vista |
| Z / F12 | Consultar la cultura local / abrir una copia del ejemplo de culturas |
| Clic izquierdo en animal o Tab | Seguir un animal o recorrerlos |
| Barra inversa | Crear una copia del ejemplo territorial |
| K | Consultar reinos, gobernantes, diplomacia y crónica |
| F7 | Guardar y crear una copia independiente del ejemplo de reinos |
| M | Consultar las nueve capas del atlas en mundos regionales |
| Corchete izquierdo / igual | Abrir Caminos y murallas / crear una copia del asedio |
| Coma / punto | Abrir Molino y panadería / crear una copia del ejemplo de molino |
| Guion | Abrir una copia de la batalla de arqueros |
| 8 / 7 | Abrir Barrios y defensa / crear una copia del ejemplo de barrios |
| 0 / 9 | Abrir Río / crear una copia independiente del ejemplo de navegación |
| V | Abrir Aldeas y rutas. En esta vista, usar 1–4 para visitar una aldea |
| Y | Seguir a la persona que encabeza un viaje entre aldeas |
| F8 | Guardar la partida y crear una copia independiente del valle con tres aldeas |
| B / F4 | Encuadrar la aldea / alternar el panel de habitantes |
| J o clic en un cultivo | Recorrer las parcelas y consultar suelo, trabajo y cosecha |
| O | Ver los oficios, la experiencia, los bienes y las herencias |
| L | Abrir Familias o volver al panel de recursos |
| Re Pág / Av Pág | Cambiar de página de habitantes |
| U | Recorrer las viviendas familiares |
| 1–6 o clic en un habitante o en su nombre | Seguir a la persona de la página actual e inspeccionar sus necesidades |
| Clic en un edificio | Ver etapa de la obra, entregas o existencias |
| F2 | Mostrar u ocultar el resumen del ecosistema |
| Clic en árbol o roca | Inspeccionar y mostrar acciones |
| F / X | Recoger fruta / talar o extraer piedra |
| P y clic | Sembrar un manzano. Esc cancela la siembra. |
| G | Cambiar la velocidad del ecosistema entre ×1, ×2, ×3, ×4 y ×5 |
| Esc / H | Soltar seguimiento / regresar a la vista de inicio |
| T | Ocultar árboles cercanos al centro de la vista |
| N / C | Alternar día y noche / activar o detener el ciclo solar de unos 80 segundos |
| Espacio | Pausar la simulación, el ciclo solar y las animaciones ambientales. |
| F5 / F9 | Guardar ahora / abrir o cerrar Partidas. Esc vuelve al nivel anterior del menú. |
| R | Guardar el mundo actual y crear una partida independiente con una semilla aleatoria. |
| F1 / F3 / F11 | Ayuda / rendimiento / pantalla completa |

Para iniciar una partida independiente con opciones explícitas desde PowerShell, ejecuta `.\build\CuencaDelAmbar.exe -- --seed=31416 --count=60 --zoom=49 --yaw=1.3`. El ángulo se expresa en radianes. Puedes agregar `--night` para arrancar de noche y `--eco` para abrir el panel del ecosistema. El parámetro `--wild` permite observar la cuenca sin el grupo humano. `--count` modifica únicamente la fauna.

[Panorámica](docs/panorama.png) · [Vista nocturna](docs/noche.png) · [Plan de desarrollo](docs/ARQUITECTURA.md) · [Pruebas del ecosistema](docs/ECOSISTEMA.md) · [Pruebas de la primera versión](docs/RENDIMIENTO.md)

## Alcance

El terreno es una malla 3D continua. Riberas, lecho y superficie comparten perfiles de agua descendentes con anchura y profundidad variables. Las cascadas aparecen en los desniveles de los tramos altos. Los lagos se conectan al cauce. La erosión y la generación de redes completas de afluentes quedan para otra fase. El shader aproxima destellos, profundidad y espuma, sin reflejo especular de objetos individuales.

Coníferas, frondosas, arbustos, flores y animales usan imágenes procedurales orientadas a cámara. Hay siete paletas con dos variantes de árbol por paleta. Las agrupaciones por zona permiten descarte gráfico. Los sectores se crean al inicio y permanecen en memoria. El terreno usa sombreado de contacto bajo las copas, oclusión ambiental y luz direccional con sombras.

Los zorros cazan conejos y los lobos persiguen varias especies. Los ciervos, conejos, jabalíes y cabras monteses buscan alimento y pueden huir. El panel F2 muestra población viva y capturas. Las rutas locales evitan troncos, rocas, agua y pendientes pronunciadas. Pueden compartir paso con otros animales y atravesar hierba y arbustos decorativos. La altura se consulta sobre la función del terreno, con pequeñas diferencias posibles frente a los triángulos visibles. Los árboles se reproducen por semillas y los humanos forman familias. En la fauna se simula la llegada de nuevos animales. Las estaciones quedan para una fase posterior.

## Producción artística

El arte y los efectos se generan localmente. Para las luces nocturnas se consultó como referencia el concepto de [luciérnagas de pixelfx](https://github.com/patch-gg/pixelfx/blob/main/src/fx/weather/fireflies.js), que a su vez reconoce a Sprite Fusion. El shader de Godot es propio. El proyecto no necesita JavaScript, complementos ni archivos de Blender. La fase 16.4 usa Blender 5.3 para preparar los movimientos del combate. Godot lee las poses ya exportadas. El generador del esqueleto y sus claves está en [tools/blender/poses.py](tools/blender/poses.py).

Motor [Godot Engine](https://godotengine.org/license/).
