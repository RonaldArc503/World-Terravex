# Cuenca del Ámbar · diseño previo al prototipo

La primera escena estudia una cuenca fluvial. La referencia define las proporciones de las masas, el contraste entre piedra cálida y agua azul grisácea, el follaje en grupos de color y la densidad de detalle. El arte se genera en el proyecto. La imagen de referencia no se usa como fondo.

## Decisión técnica

| Opción | Utilidad | Coste para este proyecto |
|---|---|---|
| Godot 4.6.3, Forward+ y GDScript tipado | Instalado con plantillas Windows. Permite mallas generadas, luz direccional, sombras, SSAO, shaders y lotes MultiMesh. | Medir tiempo de bucles y subida de transformaciones. Presupuesto de VRAM ajustado en la RTX 2050. |
| Godot Mobile | Alternativa para equipos con poco margen de GPU | Habría que sustituir la oclusión ambiental de pantalla y revisar sombras. |
| Unity con Jobs/Burst | Interesante para cálculos masivos en C# | Añade otro entorno de trabajo y otra integración de arte. |
| Unreal con C++ | Herramientas de mundo y render de gran escala | Mayor complejidad para iterar una escena pixelada pequeña. |

Usar Godot como se pidió. GDScript para cámara, generación y prototipado de reglas. Si el perfilador señala un bucle dominante, migrar solo ese sistema a C++ mediante GDExtension y conservar su contrato de datos. El editor instalado es la edición estándar. Un cambio a C# requeriría otra instalación.

## Separación de responsabilidades

- `world/` define las funciones de altura, humedad y distancia al cauce a partir de la semilla. La primera cuenca usa un eje sinuoso con sección variable y perfil longitudinal descendente. Las caídas se ubican donde el perfil pierde altura en poca distancia. La misma sección alimenta suelo, cantiles, agua y consultas de tránsito. El muestreo interno no debe verse en la silueta.
- `render/` convierte esos datos en mallas por zona, texturas de píxeles y lotes por especie. Los grupos pequeños permiten descartar sectores fuera de cámara. Una cámara ortográfica y un viewport con filtro nearest separan escala de interfaz y tamaño del píxel artístico. Probar sombras direccionales y SSAO a resolución reducida antes de aumentar detalle.
- `simulation/` mantiene identificadores y arrays contiguos de atributos por componente. Los sistemas leen el estado del tick y encolan cambios, con orden estable por ID. El render interpola posiciones. El prototipo prueba desplazamiento local y evita el cauce. Una criatura fuera de cuadro sigue recibiendo ticks.
- `main.gd` coordina escena, cámara, entrada y diagnóstico. En fases siguientes separar comandos e historial. Las acciones del jugador también entrarán como comandos con tick, posición y parámetros.

## Estado al completar el primer ciclo ecológico

La [implementación del ecosistema](ECOSISTEMA.md) usa un registro por árbol y otro por animal. La simulación crea los recursos, conserva las reservas de fruta y calcula rutas, y las mallas solo proyectan sus cambios. `world/trails.gd` comparte la función de alturas con la cuenca. `simulation/ecosystem.gd` gobierna las plantas, los depósitos y los balances. `simulation/walkers.gd` escalona necesidades y decisiones de los animales. `render/field_guide.gd` gestiona las acciones del observador y la inspección. Quedan por probar estaciones, desplazamientos de largo alcance y sesiones de 30 minutos en tiempo real.

## Primer asentamiento

La [fase de los primeros humanos](ASENTAMIENTO.md) añade la elección de parcelas en `world/settlement_site.gd`, el trabajo de los seis adultos en `simulation/settlement.gd` y sus recursos visuales en `render/camp.gd`, `render/hut_art.gd` y `render/people_art.gd`. El grupo comparte con la fauna las reservas de fruta, las alturas y los obstáculos. Los caminos largos de los habitantes usan una rejilla A* global que se actualiza junto a las ventanas locales. La carga del trabajador, la despensa, los materiales de la obra y la bolsa del observador tienen balances separados. La [prueba de reanudación](PARTIDAS.md) cubre trabajo parcial, desplazamientos, reservas y la continuación posterior a la carga.

## Persistencia

`persistence/world_state.gd` captura el modelo y la vista entre pasos de simulación. `persistence/save_store.gd` comprime, comprueba y rota los ficheros en un hilo separado. `persistence/session.gd` coordina la sesión y `render/save_menu.gd` muestra las partidas. El reloj de los shaders se restaura junto con el ciclo solar. La espuma de los saltos se calcula con fases deterministas sobre un MultiMesh.

## Influencia territorial

Desde la [fase 16.1](TERRITORIOS.md), `world/occupation.gd` extrae los focos de ocupación permanente de cada asentamiento y `world/territory.gd` mantiene un mapa común. La administración local identifica cada celda. La capital determina el color compartido y la diplomacia permite distinguir los contactos hostiles. Los vínculos políticos se consultan después de cada turno. Un cambio de capital conserva las áreas locales.

La simulación reparte las revisiones por aldea y limita la propagación a 176 celdas por paso. Los cambios de propiedad marcan bloques de 16 × 16 m para `render/territorial_view.gd`. El material de suelo interpola dos mapas de color y extrae el contorno continuo sobre el relieve. La vista del atlas y la selección con el ratón consultan el mismo dominio.

## Caminos y fortificaciones

Cada aldea conserva sus obras en `simulation/fortifications.gd`. La red regional identifica cada tramo por enlace e índice, incluso si el constructor llega desde el segundo extremo. `world/trails.gd` comparte las reservas, el pavimento terminado y las casillas de los rastrillos cerrados. Los muros laterales ocupan el terreno. Antes de confirmarlos se comprueba que la componente transitable conserve todas las casillas restantes. Un puente nuevo permite volver a buscar conexiones terrestres sin reordenar los enlaces existentes.

Al partir una columna, `simulation/campaign.gd` comprueba la entrada por la que pasará. `simulation/routes.gd` calcula la marcha y la retirada sobre el mismo recorrido, y `simulation/districts.gd` asigna posiciones de defensa. El rastrillo se abre al resolverse el combate. El índice de la puerta sigue disponible durante el regreso para reconstruir el recorrido tras guardar.

`render/land.gdshader` pinta el pavimento sobre el relieve y `render/rampart_art.gd` genera la geometría de cada acceso. La vista de fortificaciones funciona con el mapa de rutas cerrado. [Detalles de la fase 16](MURALLAS.md).

## Fundación manual y edad personal

`simulation/walkers.gd` comprueba la conectividad y la distancia al núcleo y a las puertas antes de asignar un vecino. `world/pioneer_site.gd` busca dos refugios y agua en la misma región transitable. Conserva como plaza la casilla elegida. `simulation/routes.gd` comparte el registro de personas con estas aldeas y cuenta por separado las fundaciones automáticas. Los concejos y los paneles admiten nuevas aldeas incluso durante una expedición.

En `simulation/families.gd`, cada habitante tiene un próximo cumpleaños en pasos de simulación. La edad determina el intervalo hasta el siguiente. El año regional conserva 360 pasos y sigue marcando la investigación, la diplomacia y los mandatos. [Reglas y mediciones](PIONEROS.md).

## Urbanismo y producción de alimentos

`world/layout.gd` reserva por casilla los tipos de obra que invadirían el margen de un solar. Los asentamientos comparten este registro en la red de navegación. `world/expansion.gd` examina hasta 56 candidatos por paso y búsqueda, valora pendiente, alineación y distancias, y vuelve a comprobar el solar ganador antes de cerrar el terreno. Si se pierde conectividad, revierte el bloqueo. Al cargar una partida se reconstruyen los márgenes a partir de las obras y sus accesos.

`simulation/milling.gd` gestiona las obras, el puesto de trabajo y las existencias locales. Cada tarea tiene destino y duración. El cereal sigue contabilizado como harina, como pan o como ración consumida. Los materiales invertidos se suman a los de las demás estructuras en el balance regional.

`render/mill_art.gd` genera los edificios y la pieza móvil del molino. `render/battle.gd` usa el reloj de la campaña para animar la formación, los golpes y el vuelo de los proyectiles. El efecto de impacto se aplica al material del combatiente alcanzado. `render/town_tags.gd` es común a las vistas normal, regional y política. El trazado de rutas se mantiene en los paneles de rutas y reinos. [Detalles y pruebas](MOLINOS.md).

## Barrios y defensa local

Cada asentamiento conserva sus obras y estadísticas en `simulation/districts.gd`. El planificador valora el perímetro según la población y reserva terreno sin aislar celdas transitables. La selección de agua y paseos consulta la ocupación actual y los destinos de los viajeros. El registro de destinos se reconstruye al principio de cada paso. Los caminos regionales, los accesos a los edificios, los puentes y el patio se protegen frente a nuevas obras.

El [patio de la fase 14](BARRIOS.md) sirve de punto de reunión y entrenamiento. Desde la [fase 16.2](EJERCITO.md), `simulation/garrison.gd` mantiene la carrera de cada soldado y `simulation/technology.gd` conserva sus piezas por identificador. La tarea y la reserva para una misión tienen ciclos de vida independientes de la profesión.

`simulation/evacuation.gd` consulta las celdas de la columna invasora, interrumpe reservas de trabajo y usa la navegación habitual para buscar refugio. `simulation/skirmish.gd` mantiene posiciones locales en la formación y resuelve los impactos. `simulation/campaign.gd` liquida raciones, herencias, pérdidas y resultados políticos. `render/battle.gd` interpola los dos últimos pasos, orienta el cuerpo según la cámara y dispara señales para `render/battle_audio.gd`. La vista lejana omite los efectos.

## Navegación y expansión por el río

Cada aldea tiene un puerto (`simulation/harbor.gd`) que se ocupa de la construcción, la tripulación y el recorrido de su barco. La posición se calcula a partir del cauce, los extremos y los pasos de simulación. La representación en `render/river_boat.gd` interpola esa posición y coloca a los habitantes en sus asientos. La cámara y el nivel de detalle solo afectan al dibujo.

La región mantiene los bancos de peces en `simulation/fishery.gd`. Los viajes comerciales y de fundación usan los mismos grupos, cargas, reservas y entregas de `simulation/routes.gd` que los terrestres. La búsqueda progresiva de terrenos en `world/charter.gd` examina ambas orillas del tramo explorado y verifica que los dos refugios y el agua sean accesibles desde el nuevo asentamiento. [Reglas y pruebas](NAVEGACION.md).

## Cultura, construcción y escala del valle

En la [fase 12](CULTURAS.md), `simulation/culture.gd` evalúa las costumbres, los ritos y las obras cívicas de cada aldea cada año. `world/crossing.gd` conecta ambas orillas mediante una superficie elevada que comparten el buscador de rutas, los personajes y la malla. El coste entra en el balance regional. La partida conserva tanto las decisiones como las ubicaciones.

`simulation/families.gd` cuenta las camas reservadas y las personas que aún esperan vivienda. `world/expansion.gd` puede ampliar la búsqueda de suelo y volver a intentar otra ubicación si una obra cortaría el paso. Las aldeas siguen entregando los recursos a las viviendas en construcción.

Los mundos nuevos miden 384 m de lado por defecto. `world/trails.gd` intercala las búsquedas de componentes en mapas grandes para evitar recorrer toda una orilla cuando se cierra una sola casilla. A gran distancia, `render/forest.gd` y `render/valley.gd` agrupan las copas y simplifican las mallas visibles. Los cambios de vista dejan intacto el modelo.

## Tecnología y arsenales

En la [fase 11](TECNOLOGIA.md), cada aldea dispone de una instancia de `simulation/technology.gd`. La red regional revisa los proyectos anualmente. Los oficios aportan experiencia y el taller utiliza el mismo turno de fabricación que las herramientas. El balance incluye el coste de todas las piezas terminadas, incluso las perdidas. Las listas de entrega vinculan el equipo con los identificadores de los combatientes.

La campaña resuelve las bajas al finalizar el combate. Tras consumir la ración y liberar la navegación, el retiro normal de cada persona distribuye los bienes y actualiza la familia. La red revisa los cargos y solo los supervivientes emprenden el regreso.

## Ejércitos e intervención del jugador

En la [fase 10](GUERRAS.md), `simulation/campaign.gd` evalúa la autonomía y las tensiones de frontera cada año. `simulation/routes.gd` comparte entre misiones civiles y militares la reserva de personas, los desplazamientos y la contabilidad de carga. La conquista cambia la capital de la aldea y el atlas consulta la influencia regional. El panel de reinos da acceso a la campaña.

El menú de criaturas envía la especie y la celda a `simulation/walkers.gd`. Una incorporación usa el registro de personas de la región o el mismo sistema de fauna que la generación inicial. `render/forest.gd` amplía el lote gráfico de la especie que lo necesita.

## Reinos y territorios

La [fase 9 de entregas](REINOS.md) corresponde al hito 6a de este plan. Después de procesar turnos locales y viajes, `simulation/realms.gd` actualiza cargos y relaciones sin consumir aleatoriedad de las aldeas. La política conserva índices de personas y aldeas. Desde la fase 16.1 el atlas reutiliza la capa persistente de `world/territory.gd`. `render/top_menu.gd` y los atajos despachan las mismas acciones de `main.gd`. `render/realm_panel.gd` representa los estandartes, las fichas y el historial.

## Comunidades conectadas

[La fase de aldeas](ALDEAS.md) utiliza un registro común de personas, recursos naturales y caminos. Cada asentamiento conserva su economía, el orden de sus trabajadores, sus obras y su generador aleatorio. `simulation/routes.gd` coordina la salida de los hogares, los mercados y las reservas de viaje después del turno de todas las aldeas. `world/charter.gd` busca emplazamientos por lotes. El panel regional, la cámara y el atlas consumen el mismo estado que se guarda en disco.

## Oficios y patrimonio

La [fase de oficios](OFICIOS.md) añade `simulation/trades.gd` para el aprendizaje, la fabricación de útiles y la sucesión. Las tareas siguen en `simulation/settlement.gd`. La experiencia se asigna al finalizar el trabajo. Las clases reservan dos personas durante el viaje y la lección. Cada herramienta tiene un índice único en el registro de la aldea. Cada refugio o vivienda tiene un solo titular, distinto del registro de ocupación. La sucesión se ejecuta antes de liberar la pareja y retirar al habitante.

## Familias y población

La [fase de familias](FAMILIAS.md) separa el registro permanente de personas de la lista de habitantes vivos. `simulation/families.gd` administra edades, vínculos, descendencia, asignación de plazas y llegadas. Solo la población viva genera turnos y figuras. `simulation/settlement.gd` evalúa la población prevista, incluidas las gestaciones, para ampliar la producción y la vivienda. La persistencia guarda los índices estables de parentesco junto con el calendario y el estado del generador aleatorio familiar.

## Construcción y agricultura

La [fase agrícola](AGRICULTURA.md) utiliza los mapas de humedad, fertilidad, pendiente y orillas. `world/expansion.gd` evalúa lotes por turnos y comprueba la conectividad de los accesos antes de reservarlos. `simulation/cropland.gd` calcula rendimientos y maduración. `simulation/settlement.gd` mantiene los pedidos, los materiales en tránsito, el trabajo de cada persona y los inventarios de la aldea.

`render/village_art.gd` genera los edificios y las hileras de cereal. Cada parcela usa un MultiMesh con matas que comparten geometría. La fase de cultivo determina la malla y la siega reduce el número de instancias visibles por filas. La máscara de caminos guarda en su segundo canal las parcelas que deben quedar libres de vegetación baja.

## Geografía para el asentamiento

La [fase del generador regional](GEOGRAFIA.md) precede a la construcción avanzada, la agricultura, las familias y los reinos. `world/world_options.gd` define los ajustes del mundo. `world/basin.gd` crea las capas de terreno y `world/watercourse.gd` calcula los perfiles que usan el render y la navegación. El atlas se dibuja bajo demanda. El generador anterior permanece en `world/valley_v1.gd` para reconstruir los guardados originales.

## Evolución propuesta de los datos

| Registro | Claves, atributos y vínculos |
|---|---|
| Individuo | ID estable, nacimiento, especie, sexo, posición, hogar, padres, pareja adulta, salud, necesidades, rasgos, oficio, experiencia, facción, equipo y acción en curso |
| Familia | ID, miembros por vínculo, descendencia, casa, bienes y herencia. Conservar referencias a fallecidos y evitar duplicar el árbol completo en cada persona. |
| Parcela y recurso | Sector, posición, pendiente, humedad, fertilidad, reserva, especie, biomasa, edad, fruto y próxima actualización |
| Edificio y transporte | Huella, cota de apoyo, fase, materiales entregados, inventario, reservas y pedidos con caducidad |
| Reino | Capital, sectores controlados, casas, gobernante, normas, reservas, especialistas, descubrimientos, tratados y disputas |
| Suceso | Tick, causa, protagonistas, lugar y efecto. Registrar cambios significativos y mantener índices por entidad y fecha. |

## Sistemas y escala

1. Dar prioridad a urgencias fisiológicas. Para lo demás, puntuar acciones por necesidad, afinidad, distancia, peligro y disponibilidad. Reservar el objetivo al elegir, invalidarlo al cambiar el mundo y mantener la decisión mientras resulte viable. Evitar reevaluar todo cada fotograma.
2. Consultar vecinos mediante rejilla espacial. Planear entre portales de sectores y resolver el tramo local con costes de pendiente, agua y caminos. Compartir rutas hacia destinos comunes, limitar peticiones por tick y recalcular solo regiones modificadas. El tránsito acumulado modifica la textura y el coste de los senderos.
3. Simular movimiento cercano a 10–20 Hz y escalonar decisiones. Programar sucesos lejanos de nutrición, producción o viaje por fecha, conservando identidades y recursos. Validar que cambiar la cámara no cambie el resultado. Para paralelizar, entregar copias de lectura a trabajadores y fusionar deltas por ID en el hilo principal. Evitar tocar nodos o recursos gráficos desde trabajadores.
4. Germinación según espacio, humedad y estación. Árbol adulto produce semillas y, según especie, fruta. Tala entrega madera, retira la instancia y libera la parcela. Usar índices reutilizables por lote. Para otras regiones, calcular primero cuencas y salidas al mar, llenar depresiones hasta su rebosadero, acumular caudal y erosionar. Mezclar biomas por humedad, latitud y altitud.
5. Encadenar trabajos de extracción, transporte y construcción. Comprobar pendiente y cimentación antes de reservar materiales. Mostrar cada avance. La tecnología será un grafo con requisitos de recursos, práctica y transmisión por expertos. Separar el saber registrado de la capacidad actual de producir. Las eras resumen capacidades locales. Las relaciones, escasez y agravios alimentan decisiones políticas trazables.
6. Para evolucionar el formato de partidas, conservar muestras de la versión anterior, migrar con pruebas de lectura y mantener la comparación frente a una simulación sin interrupciones. Un cambio de la geometría base también requiere versionar el generador.

## Campañas de la fase 16.4

`Routes` coordina el reloj regional. `Conflicts` conserva las guerras, el historial y los acuerdos por pareja de gobiernos. `Strategy` despacha columnas y construye una vista temporal por frente para reutilizar `Skirmish` y `Evacuation`. Las vistas se descartan en cada paso. Un índice por persona impide el alistamiento doble y permite seguir soldados. El modo de transporte de `Routes` queda disponible para la economía. `Campaign` conserva las expediciones antiguas, la independencia y la selección de reclutas.

Cada `Settlement` conserva los daños por tipo e índice y los insumos gastados. La propiedad de sus infraestructuras se obtiene de la sede política. `Territory` repinta las zonas afectadas y los materiales reciben el nuevo color por instancia. El juego usa el reloj de simulación para los impactos y la interpolación visual para dibujar el movimiento entre pasos.

## Hitos y criterios de paso

| Fase | Prueba que permite avanzar |
|---|---|
| 0 · Valle visual | Inspeccionar cauce, cambios de altura, masas de color, zoom y giro completo. Repetir semilla y verificar posiciones en seco. Medir en ejecutable con GPU real. Objetivo 60 FPS, 16,67 ms por cuadro, registrar p95, p99 y picos. |
| 1 · Ecología y navegación | Reproducir tala, rebrote, estaciones, tránsito y rutas bloqueadas en tres semillas. Comparar 100, 1000 y 5000 entidades, coste por tick y consumo durante 30 minutos. |
| 2 · Primer asentamiento | Seis adultos buscan sustento y completan un refugio con entregas verificables. Pausar, guardar, cargar y comparar la continuación con una ejecución de control. |
| 3 · Territorio y fauna | Comparar regiones, suelo plano continuo, densidad de árboles y acceso al agua. Probar asentamiento, caza, continuidad, atlas y rendimiento en varias semillas. |
| 4 · Construcción y agricultura | [Verificada en cinco semillas y un mapa ampliado](AGRICULTURA.md). La aldea cultiva y consume grano, almacena materiales y construye sin perder el acceso al agua. La prueba de continuidad incluye obra, transporte y cosecha. |
| 5a · Familias y crecimiento | [Doce generaciones en 300 años](FAMILIAS.md). Comprobar parentescos, alimentación, relevo, capacidad de vivienda, reservas de siembra y reanudación. |
| 5b · Oficios y herencia | [Seis oficios, enseñanza entre generaciones y sucesión](OFICIOS.md). Se verificó la continuidad del inventario al cargar. Se probaron cinco semillas y una aldea durante 300 años. |
| 5c · Comunidades | [Fundaciones, migración y comercio](ALDEAS.md) verificados durante 130 años en cinco semillas. Las personas conservan sus conocimientos al mudarse y pueden enseñarlos a sus hijos en la nueva aldea. |
| 6a · Reinos | [Fase 9](REINOS.md) con sucesión, integración voluntaria, fronteras, reputación y acuerdos comerciales. Probada en cinco semillas. |
| 6b · Conflictos y logística | [Fase 10](GUERRAS.md) con secesiones, reclutamiento, raciones, batallas, conquistas, treguas y colocación de criaturas. Probada durante 1.020 años entre cinco semillas. |
| 6c · Tecnología y equipo | [Fase 11](TECNOLOGIA.md) con investigación local, cinco avances, fabricación, distribución, bajas y reposición. Probada en cinco semillas. |
| 6d · Culturas y arquitectura | [Fase 12](CULTURAS.md) con cultos locales, tres estilos, obras de ribera, ampliación de viviendas, cámara con ratón y vista lejana en mapas de 384 m. |
| 6e · Navegación | [Fase 13](NAVEGACION.md) con barcos construidos en los muelles, pesca compartida, trueque por río, exploración y fundación de una cuarta aldea. |
| 6f · Barrios y defensa | [Fase 14](BARRIOS.md) con expansión periférica, pozos, patios de armas, torres, arqueros y caballeros según la tecnología de la aldea. |
| 6g · Urbanismo y alimentos | [Fase 15](MOLINOS.md) con separación de obras, molienda, panadería, silos, nombres permanentes y animación de los impactos en combate. |
| 6g · Ajustes de población | [Fase 15.1](PIONEROS.md) con aldeas fundadas por el jugador, descanso de pie al aire libre y cumpleaños independientes del año regional. |
| 6h · Caminos y fortificaciones | [Fase 16](MURALLAS.md) con vías compartidas, empalizadas, puertas, defensa de los accesos y reparación autónoma. |
| 6h · Territorios | [Fase 16.1](TERRITORIOS.md) con ocupación permanente, expansión y pérdida gradual, disputas, mapa 3D y ficha de cada dominio. |
| 6h · Ejército y defensa civil | [Fase 16.2](EJERCITO.md) con guarniciones, moral, refugios, proyectiles e impactos simulados, sonido y seguimiento individual. |
| 6i · Rendimiento | [Fase 16.3](RENDIMIENTO-16.3.md) con descarte visual, búsquedas compartidas, recuperación de pasos, Atlas por sectores y guardado incremental. |
| 6j · Estrategia | [Fase 16.4](ESTRATEGIA.md) con diplomacia bilateral, campañas simultáneas, control territorial, reconstrucción, animación de combate y pruebas de continuidad. |
| 7 · Escala | [Fase 16.6](ESCALA-16.6.md). Una hora activa con 2.200 habitantes iniciales, cámara móvil, Atlas y autoguardado. Se completaron 36.000 pasos a ×1 sin cola registrada. Queda pendiente estabilizar la memoria y reducir el p99 de 37,59 ms. |
| 7a · Seguimiento | Separar el crecimiento del mundo del coste de las texturas y mallas retenidas. Repetir la prueba con una aldea desarrollada y la guerra masiva a ×5. |
| 7b · Campañas y población | [Conquista simultánea](MENU.md#ataques-simultáneos) y [nacimientos en paralelo](FAMILIAS.md). Pruebas en Godot con `tests/campaign_speed.gd`, `tests/incitement.gd` y `tests/growth_campaign.gd`. Queda por medir el crecimiento sostenido durante una hora con esta natalidad. |
| 7c · Expansión imperial y poderes | [Migraciones, vivienda, catástrofes y recuperación](PODERES.md). Validación de caravanas con bebés, cinco semillas, daños durante un asedio y guardados en recuperación. |
| 7d · Impactos y Eclipse mundial | [Bombas en pixel art 2.5D, onda expansiva, desintegración y sonidos](IMPACTOS.md). Pruebas de guardado durante el impacto, regeneración, cuatro reinos y uso simultáneo. |
| 7e · Fundación manual | [Mundos sin humanos](PARTIDAS.md#mundos-sin-humanos). Primer asentamiento por clic, desaparición de los títulos al quedar despoblados y carga de partidas anteriores. |
| 7f · Semillas y partidas | [Llanuras y lagos independientes](GEOGRAFIA.md#llanuras-y-lagos-independientes), selección aleatoria y [eliminación de partidas anteriores](PARTIDAS.md#eliminar-una-partida-anterior). |
| 8 · Clima estacional (propuesta) | Estaciones, temperatura, nieve y sequías. Validar sus efectos en el ecosistema y la agricultura antes de ampliar la economía. |

Riesgos dominantes al ampliar el mapa son el sobredibujo de copas, los tirones al generar sectores, las búsquedas simultáneas y el crecimiento del historial. Evaluar LOD por tamaño proyectado en cámara ortográfica, precarga y reutilización de lotes, presupuestos de consultas y compactación del registro. Eliminar detalle visual lejano sin eliminar individuos. Medir por separado render, simulación y serialización. Una prueba de caminantes mide solo una parte del coste futuro.

Referencias de Godot 4.6 para [renderizadores](https://docs.godotengine.org/en/4.6/tutorials/rendering/renderers.html), [MultiMesh](https://docs.godotengine.org/en/4.6/tutorials/performance/using_multimesh.html) y [concurrencia](https://docs.godotengine.org/en/4.6/tutorials/performance/thread_safe_apis.html).
