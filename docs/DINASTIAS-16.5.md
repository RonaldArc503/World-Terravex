# 16.5 · Fase C · Dinastías y política del valle

## Cómo observar un reinado

Pulsa una etiqueta en el mapa o entra en **Reinos → Casas y población → Corte**. También hay acceso desde **Gobierno**. Si estás consultando las capas de aliados o enemigos, el clic en el mapa sigue resaltando esas relaciones. Puedes entrar por el menú.

![Corte imperial y censo territorial](pruebas/165/corona.png)

| Vista | Qué permite comprobar |
| --- | --- |
| [Corona](pruebas/165/corona.png) | Gobierno, fecha de acceso, población, tropas, objetivo, seis indicadores, tributo y prioridad de gasto. |
| [Rasgos](pruebas/165/rasgos.png) | Los 15 valores personales y los perfiles que se combinan en esa persona. El regente y los consejeros pueden cambiar el resultado de sus decisiones. |
| [Linaje](pruebas/165/linaje.png) | Origen, padres, pareja, número de hijos, sucesión, regencia, pretendiente y tres cargos. **Cambiar ley** alterna primogenitura, preferencia masculina y elección de la casa en la monarquía seleccionada. |
| [Pactos](pruebas/165/coalición.png) | Participantes, iniciador y causa de cada conflicto activo, acuerdos con fecha de vencimiento, reclamaciones y lealtad de los vasallos. |
| [Anales](pruebas/165/sucesión.png) | Decisiones de esa sede, con año y personaje. Las flechas recorren la crónica. **Seguir** localiza al titular. |

A distancia de mundo aparece el [nombre del imperio y su población total](pruebas/165/imperio.png). Al acercarse se distinguen los reinos subordinados, las casas y la población local. El [censo](pruebas/165/censo.png) separa ciudadanos propios y vasallos.

Una partida antigua recibe sus cortes al reanudar la simulación regional. Una expedición del antiguo modo de guerra termina primero. Se conservan las personas, la genealogía, las fechas de acceso existentes y los archivos de guerra. La crónica nueva empieza en la transición, sin inventar acontecimientos pasados.

## Investigación previa y criterios históricos

El juego combina precedentes de épocas y regiones distintas. Las fórmulas y probabilidades son decisiones de diseño. La semilla, las acciones y los recursos de cada valle determinan el resultado.

| Precedente consultado | Adaptación al valle |
| --- | --- |
| [Fulberto de Chartres sobre fidelidad](https://sourcebooks.fordham.edu/source/fulbert1.asp) y [fórmulas de homenaje y fidelidad](https://sourcebooks.fordham.edu/source/1275fealtyhomage.asp) describen obligaciones y auxilio ligados a la relación entre señor y vasallo. | Juramentos jerárquicos, solicitudes de autonomía y negativa a aportar tropas. La defensa efectiva de una casa afecta a su lealtad. |
| [El Parlamento británico sobre la Carta Magna](https://www.parliament.uk/about/living-heritage/evolutionofparliament/originsofparliament/birthofparliament/overview/magnacarta/magnacartahow/) explica la tensión entre demandas de la Corona, barones y negociación. | Los tributos presionan las reservas. El descontento y una sucesión disputada pueden unir facciones. |
| [Enrique VI, Royal Household](https://www.royal.uk/henry-vi) ilustra los problemas de una corona heredada en la infancia y de la rivalidad dinástica. | Regencia hasta la mayoría de edad, consejo de ciudadanos, candidatos rivales y guerra civil por el trono. |
| [Maximiliano y la política matrimonial de los Habsburgo](https://www.habsburger.net/en/chapter/maximilian-and-habsburg-matrimonial-policy) muestra los derechos y las disputas asociados a las bodas dinásticas. | El enlace mejora las relaciones. La ley, el heredero disponible, el reconocimiento y la legitimidad condicionan una posterior unión. |
| [El Sacro Imperio y los Habsburgo, Metropolitan Museum](https://www.metmuseum.org/zh/essays/the-holy-roman-empire-and-the-habsburgs-1400-1600) y [mapa de Verdún, Universidad del Sur de Florida](https://etc.usf.edu/maps/pages/10400/10430/10430z.htm) aportan ejemplos de autoridad sobre dominios diversos y de partición territorial. | Una potencia necesita reconocimiento, territorio y administración. Una crisis conserva la identidad de sus partes y permite su separación. |
| [Baldi y Monzali, historia de la diplomacia italiana, p. 14](https://baldi.diplomacy.edu/italy/baldi_monzali_italian_diplomacy_2026.pdf#page=14) trata el equilibrio entre potencias italianas y el margen de maniobra de estados pequeños. | Un vecino amenazado puede buscar un protector, un acuerdo con sus pares, una coalición o un arreglo tributario. |

## Auditoría e implementación

| Sistema y archivos | Cambio |
| --- | --- |
| `simulation/realms.gd`, `simulation/lineages.gd`, `simulation/families.gd` | Las sedes con casa comunal se convierten en monarquías y los concejos iniciales mantienen sus elecciones. El titular, sus familiares, el regente y el consejo usan los identificadores del censo regional. Se conservan el reloj humano y los parentescos existentes. Cada reinado registra dinastía, fechas, prestigio y legitimidad. |
| `simulation/courts.gd` | Audiencias escalonadas, probabilidades reproducibles, objetivos, poder efectivo, influencia, tributación, pactos, decisiones de expansión y crisis imperiales. |
| `simulation/routes.gd`, `simulation/settlement.gd`, `simulation/fortifications.gd`, `simulation/garrison.gd` | La boda reutiliza la mudanza y reserva alojamiento. Se indexan los caminos existentes. Las prioridades alteran construcción, cultivos, exploración, comercio, reclutamiento, defensa y administración. |
| `simulation/conflicts.gd`, `simulation/strategy.gd`, `simulation/campaign.gd` | El sistema militar conserva sus columnas, combate, bajas y ocupaciones. Se incorporan respuesta a pactos, causas de guerra, prestigio, resistencia fiscal, pretendientes y participación de varias casas en una guerra civil. |
| `persistence/world_state.gd`, `world/territory.gd` | Se reconstruyen antes del primer sondeo las calles protegidas y el coste del pavimento ya existente. Las cortes se guardan como extensión opcional del estado de los reinos. |
| `main.gd`, `render/realm_panel.gd`, `render/royal_panel.gd`, `render/town_tags.gd`, `render/strategy_panel.gd` | Accesos, ficha del gobernante, anales, jerarquía con el zoom e iniciador de la guerra. |
| `tests/` | Nuevos escenarios en `court.gd`, `royal_family.gd`, `royal_laws.gd`, `accords.gd`, `political_years.gd`, `court_scene.gd` y `court_stress.gd`. Se actualizan las comprobaciones de minoría de edad en `communities.gd`, el caso de unión antigua y el límite de crónica en `realm_rules.gd`, y las versiones comparables en `medir_mundo.ps1`. |

### Reglas de decisión

- Cada sede tiene una audiencia por año del mundo, distribuida entre 360 pasos. La paciencia separa las grandes decisiones entre dos y cinco años. Los nacimientos, muertes, ocupaciones y rupturas actualizan su estado cuando ocurren. El calendario político y el envejecimiento humano mantienen ritmos distintos.
- La semilla del mundo, el ciudadano y la sede determinan los rasgos. Ambición, agresividad, expansión, valentía, prudencia y estrategia ponderan los conflictos. Diplomacia, honor, paciencia y fidelidad cambian el trato con vecinos. Avaricia, generosidad y autoritarismo inciden en la carga fiscal. Administración y liderazgo afectan a la capacidad de gobierno y militar. Los tres consejeros aportan una parte de su competencia en su especialidad.
- El poder considera tropas disponibles para la corona, rango, equipo, moral, salud, abastecimiento, liderazgo y estabilidad. La influencia añade población propia y vasalla, existencias, extensión, ciudades, casas, aliados, prestigio y resultados militares. Los valores se actualizan por sede. El censo y los frentes mantienen sus propios recuentos inmediatos.
- Los matrimonios requieren adultos compatibles, sin pareja, sin parentesco próximo, una ruta y espacio en destino. Se reserva la pareja durante el viaje. Una boda puede originar un derecho de sucesión. Una unión exige dos leyes compatibles, afinidad, estabilidad, legitimidad y ausencia de heredero en la otra sede.
- Una alianza militar permite intervenir también en ofensivas. El pacto defensivo se activa ante una agresión. La protección obliga al protector y conlleva tributo. La no agresión prohíbe atacar. El comercio eleva la prioridad de intercambio. El tributo bilateral transfiere grano si hay camino, excedente y espacio. La paz detiene los frentes y abre una tregua. El vasallaje cambia la jerarquía. El matrimonio preserva las dos coronas inicialmente.
- Los impuestos gravan la base demográfica de las casas subordinadas y se liquidan en grano. Cada lote usa enteros y protege reservas e importaciones. Los ejércitos comen al movilizarse. Una administración sobrecargada necesita alimentar a sus oficiales, retiene tropas y aumenta la presión interna.
- La proclamación imperial exige dos casas que reconozcan la corona, 2.400 celdas de territorio, influencia de 62, legitimidad y estabilidad de 55, administración de 50 y una suma de ambición y expansión de 112. El colapso se evalúa con umbrales inferiores. Una crisis retira el título y agrava el descontento de las casas desleales. La separación depende de la política y la situación militar.

## Pruebas y comportamiento observado

Las pruebas A–F y H preparan circunstancias específicas con ciudadanos de la simulación. Las pruebas de mundo nuevo dejan crecer el valle desde su fundación. Los resultados controlados sirven para comprobar reglas y no predicen su frecuencia en cada partida.

| Escenario | Resultado y evidencia |
| --- | --- |
| A · Potencia conquistadora | Ámbar creció hasta 72 habitantes. Una vez asignado el perfil expansionista, la IA eligió Sauceda, declaró una guerra por ambición territorial y puso en marcha a 15 soldados. [Campaña](pruebas/165/campaña.png) y [prueba](pruebas/165/court.txt). |
| B · Supervivencia | En inferioridad, la casa amenazada buscó ayuda. Olmeda respondió con tropas a una petición de protección en una prueba separada. [Acuerdos y auxilio](pruebas/165/accords.txt). |
| C · Coalición | Sauceda, Olmeda y Ribera formaron tres pactos defensivos bilaterales. Bloquearon un ataque entre socios y enviaron ayuda al miembro atacado. La alianza militar sí permitió intervenir en la ofensiva de un socio. [Mapa y pacto](pruebas/165/coalición.png). |
| D · Relevo político | Tras la muerte de Andrés, Sofía heredó la corona. La tasa se mantuvo hasta la audiencia siguiente y pasó del 2 al 33 % bajo el perfil autoritario de la heredera. [Anales](pruebas/165/sucesión.png). |
| E · Guerra civil | Dos casas se alzaron contra Sauceda, con dos ejércitos en un mismo conflicto. Un segundo ensayo comprobó la sustitución del titular tras una victoria a favor de un pretendiente. [Guerra civil](pruebas/165/rebelión.png) y [juramentos](pruebas/165/houses.txt). |
| F · Imperio | Sauceda recibió tres juramentos, reunió 144 habitantes y 7.736 celdas, con influencia 70. En una copia se provocaron dos relevos consecutivos y se conservó la dinastía de Joel, Sol y Roque. En otra, el deterioro de la legitimidad y la estabilidad retiró el título y dos casas se alzaron. [Corte](pruebas/165/court.txt) y [vasallos](pruebas/165/vasallos.png). |
| G · Variedad | Los valles de 192 m con semillas 31415 y 414 formaron dos y cinco sedes respectivamente. La tercera semilla, 31416, se probó en un mapa de 144 m durante 80 años con comprobaciones cada 20 pasos. [Comunidades](pruebas/165/comunidades.txt). |
| H · Persistencia | Se compararon las capturas serializadas antes y después de restaurar y tras 20 pasos de avance. Se cubrieron campaña, coalición, sucesión, corona imperial, rebelión, pretendiente, viaje nupcial, regencia y unión. Se rechazó un atributo de 101. [Cortes](pruebas/165/court.txt), [familia real](pruebas/165/royal_family.txt) y [acuerdos](pruebas/165/accords.txt). |

En el [ensayo de familia real](pruebas/165/royal_family.txt), Eva viajó desde Ámbar a Olmeda y se casó con Dani. Las coronas permanecieron separadas. Su descendiente tuvo regente y asumió el mando a los 18 años. Una copia con ley electiva generó una reclamación. La rama hereditaria con aceptación suficiente produjo una unión.

En la [comparación de leyes y perfiles](pruebas/165/royal_laws.txt), la hija mayor encabezó la sucesión por primogenitura. Su hermano pasó primero con preferencia masculina y también ganó una elección con liderazgo alto. Al morir la primogénita, heredó su hermano. En dos copias con los mismos recursos y sin tregua, el peso ofensivo contra el mismo vecino fue 0 para el gobierno prudente y 93 para el conquistador. Se verificó que la competencia del administrador altera la capacidad efectiva del gobierno.

### Simulaciones autónomas

| Inicio | Duración adicional | Población final | Sedes | Guerras registradas | Trueques acumulados |
| --- | --- | --- | --- | --- | --- |
| [Valle 31415](pruebas/165/valle31415.txt) | 145 años | 135 | 2 | 2 | 14 |
| [Valle 414](pruebas/165/valle414.txt) | 120 años | 124 | 5 | 3 | 7 |
| [Región con cuatro sedes](pruebas/165/cuatro.txt) | 24 años | 172 | 4 | 4 | 53 |

La semilla 31415 produjo una guerra de independencia y una incursión. En la 414 se alzaron dos casas y se registró una disputa fronteriza entre Olmeda y Sauceda. La región de cuatro sedes terminó con tres acuerdos vigentes. Sus cuatro conflictos registraron 2, 67, 43 y 15 movilizaciones. Dos se limitaron a movimientos militares sin llegar a batalla. El contador incluye el despliegue de patrullas de recuperación. Los contadores de trueques y rebeliones del escenario regional incluyen el historial del ejemplo de partida.

### Regresiones

- [Guardado antiguo](pruebas/165/realm_save.txt) y [sucesión anterior](pruebas/165/realm_rules.txt). Se comprobó la reapertura y la continuidad durante 1.200 pasos.
- [Campaña estratégica](pruebas/165/strategic_war.txt). Se restauraron reunión, marcha, combate, proyectil, ocupación, retirada y cambio de soberanía con 640 pasos de comparación por estado.
- [Censos de diez años](pruebas/165/house_continuity.txt), [territorios](pruebas/165/territories.txt), [recuperación de fronteras](pruebas/165/border_war.txt), [diplomacia de seis sedes](pruebas/165/diplomacy.txt), [defensa civil y colores](pruebas/165/civilians.txt).
- [Dos bandos de cien](pruebas/165/world_war.txt), [legión en dos hilos de ejecución](pruebas/165/legion.txt) y [velocidades de ×1 a ×5](pruebas/165/strategy_speed.txt). Se comparó el estado tras 180 pasos a cada velocidad.
- [Prueba visual](pruebas/165/visual.txt) en Godot Forward+ con Vulkan. Se abrieron la etiqueta imperial, el censo y las cinco pestañas por clic, se cambió la ley y se volvió al censo. Se inspeccionaron once capturas del juego.

### Errores corregidos en la validación

1. El primer sondeo de construcción podía elegir otra parcela justo después de cargar. Se reconstruyen las reservas de calles antes de la simulación.
2. Tras una unión, ampliar un camino podía encolar adoquines antiguos y alterar la frontera restaurada. Ahora el coste de la calzada se reconstruye al cargar.
3. La primera patrulla de una incursión podía quedar fuera del contador de movilizaciones. Cada guardia se registra una vez por conflicto por esa función.
4. Una crónica atribuía la muerte al sucesor. Ahora guarda el identificador de la persona fallecida.
5. Al incorporar una multitud en una sola actualización, centenares de civiles buscaban simultáneamente los mismos materiales. Por sede y paso, los primeros cuatro recién llegados sin casa ni entregas previas buscan labores de inmediato. Los demás se distribuyen por los barrios y vuelven a intentarlo. Alimentación, transporte, descansos y órdenes militares conservan prioridad.

En la [prueba de crecimiento](pruebas/165/world_growth.txt), dos aldeas empezaron con 100 habitantes cada una. En el año 46 tenían 114 y 109, con 26 y 25 edificios terminados, respectivamente. Hubo 23 nacimientos y una segunda generación adulta en las dos. Es una prueba con suministros periódicos y con migración y guerra suspendidas para aislar el crecimiento.

## Rendimiento

La prueba de presión de Godot sin renderizado reunió a 2.200 ciudadanos, 10 sedes, 3 guerras y 2 frentes en el mismo mapa. Al empezar se añadieron en bloque 1.000 soldados y suficientes residentes civiles para alcanzar 2.200 personas. Se observaron 1.023 desplegados a la vez. Las diez sedes tuvieron audiencia y el censo coincidió con los ciudadanos vivos y con salud tras 380 pasos.

| Prueba de presión | Mediana por paso | Percentil 95 | Peor paso |
| --- | --- | --- | --- |
| [Antes de escalonar el trabajo](pruebas/165/presion.txt) | 44,23 ms | 75,63 ms | 1.835,16 ms |
| [Con la distribución por barrios](pruebas/165/oleada.txt) | 47,98 ms | 82,01 ms | 209,11 ms |

El pico por alta masiva se redujo un 88,6 %. En esa ejecución empeoraron la mediana y el percentil 95. Los tiempos son de pasos completos del motor de simulación en depuración. Los siguientes datos proceden del ejecutable de Windows con renderizado.

Se ejecutaron tres pares de mediciones con la misma RTX 2050, Forward+, resolución 1536 × 864, velocidad ×5 y una ventana de diez segundos por caso. Se invirtió el orden en el segundo par. [Resultados individuales de las doce ejecuciones](pruebas/165/rendimiento.csv).

| Escenario | Versión | FPS | P95 de cuadro | Pasos/s | CPU | GPU | RAM máxima | GPU máxima |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Dos frentes · 24 | 16.4.9 | 286,54 | 6,985 ms | — | 10,1 % | 49,9 % | 784 MiB | 55 °C |
| Dos frentes · 24 | 16.5 | 297,49 | 6,851 ms | — | 9,8 % | 53,1 % | 761 MiB | 56 °C |
| Batalla · 1.025 | 16.4.9 | 67,03 | 43,966 ms | 49,48 | 10,2 % | 30,6 % | 862 MiB | 52 °C |
| Batalla · 1.025 | 16.5 | 66,44 | 44,523 ms | 49,89 | 10,0 % | 30,9 % | 868 MiB | 54 °C |

Variación de la mediana de FPS frente a 16.4.9 en dos frentes de 3,8 % y en la prueba masiva de -0,9 %. La prueba masiva añade 1.000 soldados al inicio y permite bajas durante el combate. El resultado describe una escena concreta.

La tabla usa la mediana de cada métrica, salvo los máximos de memoria y temperatura. CPU corresponde al proceso, normalizado por el número de procesadores lógicos. GPU y temperatura corresponden a la tarjeta completa. Los sensores se muestrean aproximadamente cada 0,65 segundos. El informe de dos frentes no exporta pasos por segundo.

### Límites y trabajo pendiente

- La carga masiva simultánea todavía puede producir un tirón. Las pruebas no garantizan fluidez a cualquier escala. No se impuso un límite de población ni se redujo la calidad gráfica.
- Las dos partidas nuevas mostraron crecimiento, sucesiones y conflictos. La boda, la unión hereditaria y la formación y caída del imperio se comprobaron en escenarios preparados. Su frecuencia espontánea en mundos de muchas generaciones queda por calibrar.
- La tributación es una transferencia contable de grano entre sedes conectadas. No hay moneda, caravana fiscal ni impuesto individual sobre cada familia. Una pareja de coronas mantiene un acuerdo principal vigente, además del estado de guerra o tregua.
- La insignia de imperio puede desaparecer antes de que las casas se independicen. El dominio de una casa que ya tenía vasallos conserva sus juramentos subordinados.
- Los anales de cada sede crecen con la partida. No se ha medido el tamaño del autoguardado tras milenios de simulación. La crónica global conserva su límite anterior de 320 entradas.

### Cómo repetir las pruebas

Desde la raíz del proyecto con Godot 4.6.3 en la ruta de ejecución. El escenario de cortes genera las partidas temporales que usa la prueba visual.

```powershell
godot --headless --path . --script res://tests/court.gd
godot --headless --path . --script res://tests/accords.gd
godot --headless --path . --script res://tests/royal_family.gd
godot --headless --path . --script res://tests/royal_laws.gd
godot --headless --path . --script res://tests/political_years.gd -- --seed=31415 --size=192 --years=145
godot --headless --path . --script res://tests/political_years.gd -- --seed=414 --size=192 --years=120
godot --headless --path . --script res://tests/political_years.gd -- --region --years=24
godot --headless --path . --script res://tests/communities.gd -- --seed=31416 --size=144 --years=80
godot --headless --path . --script res://tests/court_stress.gd
godot --headless --path . --script res://tests/world_growth.gd
godot --resolution 1536x864 --audio-driver Dummy --path . --script res://tests/court_scene.gd
```

Para medir ambos ejecutables se necesita `nvidia-smi` y las dos exportaciones de Windows en `build` con los nombres `CuencaDelAmbar_fase16.4.9.exe` y `CuencaDelAmbar_fase16.5.exe`.

```powershell
./tests/medir_mundo.ps1 -Before 16.4.9 -After 16.5 -Phase antes
./tests/medir_mundo.ps1 -Before 16.4.9 -After 16.5 -Phase despues
```
