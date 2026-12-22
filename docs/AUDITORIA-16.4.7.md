# Cuenca del Ámbar · Auditoría de la simulación mundial · 16.4.7

La prueba de aceptación partió de dos aldeas de 100 habitantes. Con provisiones y construcción autónoma, cada una tuvo nueve nacimientos y al menos un descendiente llegó a la edad adulta. En otra partida sin aportes externos hubo seis nacimientos entre las dos aldeas. Una guerra separada, con dos casas de cien habitantes, produjo 34 bajas militares. Los recuentos coinciden con las personas de la simulación.

## Qué observar al jugar

- **Aldea → Familias** muestra las plazas, las parejas, los embarazos y los nacimientos. Sin una persona seleccionada, el panel indica si falta un refugio, la casa comunal, una plaza o una reserva de alimentos, o si hay inestabilidad. Elige un nombre para consultar sus parientes.
- **Reinos → Anales del mundo** reúne el censo, las estadísticas acumuladas y los últimos 320 acontecimientos. Los números del primer renglón son del mundo completo. Las muertes totales incluyen las bajas militares. Las filas llevan el año del mundo y el lugar o los participantes. Los nacimientos, fallecimientos y bajas se agrupan por año y aldea. El resumen de expansión recoge aumentos netos de al menos 32 celdas en una revisión anual.
- **Reinos → Mostrar alianzas** permite pulsar un nombre o terreno. El celeste identifica la corona y sus aliados directos. **Mostrar enemigos** marca en rojo las guerras activas y destaca la corona elegida en dorado. Los tres pulsos duran tres segundos en total. Al quitar el modo vuelven los colores territoriales. El panel identifica también neutrales, vasallos, rebeldes, tratados y números de guerra.
- **Reinos → Ver ejércitos** incluye las guardias locales en paz. Desde lejos se suman las banderas próximas de una misma corona. Acércate para distinguir los nombres, la dirección y las órdenes. Un clic muestra salud media, arqueros y mando. Otro clic sigue a un integrante. Si falta una fuerza reclutada, el mapa avisa.
- **Partida → Dos guerras** sirve para probar el mapa y los indicadores sin esperar una declaración natural. Los caminos y las capas militares siguen siendo opcionales.

[Familias](pruebas/mundo-1647/familias.png) · [Declaración](pruebas/mundo-1647/declaracion.png) · [Alianzas](pruebas/mundo-1647/aliados.png) · [Enemigos](pruebas/mundo-1647/enemigos.png) · [Marcha](pruebas/mundo-1647/marcha.png) · [Impacto](pruebas/mundo-1647/impacto.png) · [Paz](pruebas/mundo-1647/paz.png) · [Anales](pruebas/mundo-1647/anales.png)

## Diagnóstico y cambios

### Población y condiciones de vida

En la [reproducción inicial](pruebas/mundo-1647/inicial.txt) había 48 y 46 parejas, 34 y 54 camas, ninguna ración libre y ningún embarazo tras 20 años. Formar una pareja interrumpía la evaluación del resto de las familias. Para cien habitantes se exigían 98 comidas libres a la vez, además de una cama. Las obras públicas competían con la agricultura y las viviendas.

[Familias](../simulation/families.gd) evalúa las parejas en lotes y puede iniciar una gestación en el mismo turno. Requiere alojamiento útil, comida sin comprometer, estabilidad y padres elegibles en la misma aldea. La reserva mínima es el mayor de seis raciones y el 8 % de la población prevista redondeado hacia arriba, más los embarazos. [La aldea](../simulation/settlement.gd) da prioridad a campos, materiales y viviendas cuando hay hacinamiento. [El panel](../render/field_guide.gd) consulta el mismo criterio y reutiliza los recuentos de familias y refugios entre pasos.

Cada hijo conserva identidad, ascendencia y vivienda. Se mantienen los cumpleaños propios, con 180 pasos por año infantil, 1.440 por año adulto y 1.800 desde los 60. El año regional ocupa 360 pasos. La [prueba de vida](pruebas/mundo-1647/lifetime.txt) verificó transiciones de edad, muerte natural entre 84 y 90 años y recarga de edades.

### Exploración, fundación y fronteras

La red limitaba a cuatro los asentamientos automáticos y descartaba nuevas expediciones terrestres desde el tercero. La búsqueda elegía lugares a distancia y podía cancelar una marcha cuando la aldea gastaba parte de su excedente. [Rutas](../simulation/routes.gd) distribuye los turnos entre aldeas. [La búsqueda](../world/charter.gd) preselecciona por fertilidad, pendiente, árboles, roca, agua y acceso. Un habitante camina al lugar, informa de los recursos y fronteras y acota la zona de fundación. Antes de partir se vuelve a comprobar el terreno, el asedio y la carga real de grano, madera y piedra. Por río se mantienen el reconocimiento y los barcos.

Los colonos viajan y fundan una casa de la corona original. [Ocupación](../world/occupation.gd) y [territorio](../world/territory.gd) aplican reservas, residentes, edificios y actividad sostenida a la extensión del dominio. El núcleo de una colonia empieza pequeño. El tránsito ocasional no permite apropiarse del recorrido. La ocupación militar tiene su propio cálculo. El formato territorial admite identificadores de 13 bits, sin imponer un máximo de habitantes.

### Guerra, bajas y diplomacia

El consejo podía declarar una guerra antes de contar con una columna viable. El modo de enemigos también incluía relaciones negativas. El indicador actual consulta los pares de beligerantes de [conflictos](../simulation/conflicts.gd). Para las declaraciones autónomas de frontera y auxilio, [estrategia](../simulation/strategy.gd) comprueba camino, puentes, gobiernos, comida, reserva y reclutas, y moviliza en la misma decisión. Las rutas con un origen común ahora se copian antes de añadir los tramos de cada soldado.

El daño ya existía. Los caídos podían seguir en las listas hasta la desmovilización. [Combate](../simulation/skirmish.gd) encola las muertes y estrategia las liquida tras los contactos simultáneos. Se retiran de la columna y del censo, se liberan equipo y vivienda, se anotan bajas, fatiga y pérdida de población. [Campaña](../simulation/campaign.gd) mantiene la compatibilidad con los enfrentamientos anteriores. [Guarnición](../simulation/garrison.gd) y [reinos](../simulation/realms.gd) generan los sucesos en origen. El historial integra fundaciones, cambios de alianza, movilizaciones, batallas, conquistas, contraofensivas, rebeliones, independencias y paz.

[Las etiquetas](../render/town_tags.gd) muestran una bandera de declaración una vez, espadas animadas con chispa durante la guerra, bandera blanca al firmar la paz y escudos por alianza. La carga de una guerra activa conserva el estado sin repetir el aviso. [La paleta](../render/alliance_palette.gd), [la vista territorial](../render/territorial_view.gd), [el sombreador](../render/land.gdshader) y [el Atlas](../render/atlas.gd) separan las capas de los colores del reino.

### Ejércitos y tiempo

La vista anterior dependía de columnas de invasión. [Los marcadores](../render/army_markers.gd) utilizan también el registro de guardias, excluyen duplicados y descartan a los muertos. Los cambios de plantilla invalidan el recuento. Para seguir formaciones grandes se calcula un centro representativo con hasta doce posiciones reales por grupo. El número de soldados utiliza el grupo entero. [El panel](../render/strategy_panel.gd), [el menú](../render/top_menu.gd) y [los viajes](../render/route_panel.gd) permiten consultar estos datos.

El reloj arrastraba trabajo atrasado al bajar la velocidad. El ciclo solar y otras animaciones usaban tiempo de pantalla. [El controlador](../main.gd) comparte pasos fijos de 20 ms entre el hilo principal y el de combate. Al cambiar el ritmo descarta la deuda de la velocidad anterior, conserva la fracción de paso y limita la cola a 0,20 segundos. El mundo y el sol avanzan por tiempo procesado. La cámara y la interfaz conservan el tiempo real. Bajo saturación puede caer el ritmo efectivo. [El guardado](../persistence/world_state.gd) conserva la expedición, el estado militar y la selección diplomática.

Durante la regresión de cámara apareció un acceso a un cauce inexistente cuando el oyente de audio estaba fuera del valle. [Cuenca](../world/basin.gd) valida cuántos ríos hay antes de seleccionar uno lateral. Se repitió la [prueba de cámara](pruebas/mundo-1647/camera.txt) a ambos lados de mapas de uno, dos y tres ríos, con acercamiento, Atlas y guardado. El error de proyección máximo medido fue 0,00715 píxeles.

## Resultados de aceptación

Se ejecutó Godot 4.6.3 en Windows con perfiles de prueba aislados. Las pruebas de lógica avanzan la misma simulación del juego. Las de interfaz usan la escena, el dispositivo gráfico y eventos de entrada. Las cantidades de partidas distintas se presentan por separado.

### A · Dos aldeas independientes de 100 habitantes

| Escenario | Años regionales | Población final | Nacimientos | Primer año con nacimientos al cierre |
|---|---:|---:|---:|---:|
| [Con provisiones](pruebas/mundo-1647/poblacion.txt) | 49 | 109 y 109 | 9 y 9 | 36 |
| [Sin aportes](pruebas/mundo-1647/natural.txt) | 55 | 102 y 104 | 2 y 4 | 42 |

Se aislaron emigración, colonización y conflictos para medir la natalidad. La primera prueba repuso alimentos y materiales en almacenes. La construcción y los nacimientos los realizaron los habitantes. En ambas partidas se comprobó la existencia de cada hijo con dos progenitores, una segunda generación adulta en cada aldea, censo, balance y recarga. Se restauró además un embarazo y se avanzó la misma duración en paquetes de ×1 a ×5. Hubo nacimiento y el estado serializado final fue idéntico a las cinco velocidades.

**El crecimiento tarda si se colocan 100 personas de golpe.** Incluso con materiales, al año 20 solo había 69 y 34 plazas en las dos aldeas. La espera para levantar casas sigue siendo parte de la simulación. El nuevo aviso de Familias permite distinguir esta situación durante la partida.

### B · Exploración y colonización

En el [escenario terrestre](pruebas/mundo-1647/world_explore.txt) se dieron provisiones a 26 habitantes. El explorador llegó a 41,23 m del almacén y el convoy de cuatro colonos a 47,13 m. Fundaron una aldea bajo la misma corona, con dos refugios terminados y territorio propio. El máximo de superficie de la aldea de origen pasó de 213 a 2.313 celdas, con 44 aumentos observados al muestrear. Son distancias al origen y máximos de la aldea matriz. Las recargas con el explorador en camino, el convoy en tránsito y la fundación reprodujeron 640 pasos cada una.

Dos controles autónomos de 115 años con la semilla 31415 partieron de los fundadores normales sin reponer materiales.

| Mapa | Nuevas aldeas | Colonos | Intercambios |
|---|---|---:|---:|
| [192 m](pruebas/mundo-1647/valle192.txt) | Sauceda por río en el año 85 | 5 | 4 |
| [384 m](pruebas/mundo-1647/valle384.txt) | Sauceda por río en el 41, Olmeda en el 78 y Ribera en el 104 | 15 | 9 |

En el valle grande, Sauceda fundó Ribera y en el año 115 se rebeló contra Ámbar. La [prueba territorial](pruebas/mundo-1647/territories.txt) comprobó que un viajero no anexiona su recorrido, que una vivienda amplía el dominio local y que el abandono lo reduce progresivamente.

### C · Guerra efectiva

En la [guerra de dos casas de 100](pruebas/mundo-1647/world_war.txt), se dotó de víveres a ambos bandos, se provocó una disputa fronteriza y se repuso grano al defensor para probar una respuesta viable. Con 26 soldados iniciales por casa el consejo de Ámbar movilizó 20. La rivalidad por sí sola mantuvo las espadas apagadas. La declaración fue única y la guerra persistió hasta la paz.

La columna se alejó 34,05 m. Hubo heridas y **34 bajas militares reales**, 20 de Ámbar y 14 de Sauceda, sin bajas civiles en ese caso. Los Anales, las listas de vivos y las pérdidas de guerra coincidieron. Tras el primer fallecimiento se comprobó la recarga. El ataque alcanzó un 9 % de control y fracasó. Sauceda movilizó nueve soldados en respuesta y la paz bilateral detuvo los ataques.

La conquista completa se comprobó en [otro asedio](pruebas/mundo-1647/strategic_war.txt). Tres columnas consiguieron el 100 % de control, el cambio de bandera y la rendición. En [la defensa](pruebas/mundo-1647/invasion.txt) el control invasor retrocedió del 55 % al 30 % y al 0 %. También pasaron [persecución](pruebas/mundo-1647/pursuit.txt), [diplomacia con seis participantes](pruebas/mundo-1647/diplomacy.txt), [casas, vasallaje y guerras civiles](pruebas/mundo-1647/houses.txt) y [protección civil](pruebas/mundo-1647/civilians.txt).

### D y E · Verificación en el mapa

En la [prueba gráfica](pruebas/mundo-1647/mapaHUD.txt) Ámbar se alió con Olmeda, combatió contra Sauceda y mantuvo a Ribera fuera de la guerra a pesar de una relación negativa. Se eligió por nombre y por terreno. Se verificaron ambos conjuntos de colores, los tres ciclos del pulso compartido, el mensaje sin aliados y la recuperación de la paleta original. La declaración y la paz aparecieron junto a los nombres. Tras el acuerdo bilateral quedaron cero espadas y no se formó una alianza.

Se detectaron **cinco grupos reales y 37 soldados**. A distancia se veían [cuatro banderas agrupadas](pruebas/mundo-1647/tropas.png). El centro de una columna se desplazó 9,31 m. Se comprobó la [ficha de grupo](pruebas/mundo-1647/grupo.png), el recuento tras dos bajas de 37 a 35 y la desaparición de la columna destruida. Los niveles de cámara probados fueron 170, 63 y 24.

En el paso 116373 el atacante 217 alcanzó al 244. En ese mismo paso la salud bajó de 100 a 82 y el render registró el destello rojo. La [captura de contacto](pruebas/mundo-1647/impacto.png) permite verlo. También se comprobó el paso a la segunda página de los Anales y la apertura de Familias desde el menú.

### F · Reloj, pausa y reanudación

[Medición en la escena real](pruebas/mundo-1647/relojFinal.txt) mediante clics en el menú, con 151 fotogramas por intervalo. Se inyectaron ocho segundos de deuda antes de la primera bajada a ×1 para reproducir el problema.

| Secuencia | Tiempo real en s | Tiempo simulado en s | Pasos completos |
|---|---:|---:|---:|
| ×1 | 2,517 | 2,50 | 25 |
| ×5 | 2,511 | 12,58 | 126 |
| ×1 | 2,503 | 2,52 | 25 |
| Pausa | 2,512 | 0,00 | 0 |
| ×5 | 2,502 | 12,58 | 126 |
| ×1 | 2,513 | 2,52 | 25 |

La razón medida fue **5,014**. No quedó tiempo pendiente en ningún intervalo. Coincidieron el reloj de familias, el ciclo solar y la animación del mundo. La fracción de paso explica las centésimas. La [prueba militar](pruebas/mundo-1647/strategy_speed.txt) produjo el mismo estado en dos frentes tras 180 pasos a cada velocidad, con doce bajas en cada ejecución.

## Rendimiento antes y después

Se ejecutaron los dos binarios de Windows consecutivamente, en perfiles aislados, con semilla 31415, velocidad ×5, ventana de 1.536 × 864, lienzo de 768 × 432, Vulkan Forward+ y una NVIDIA GeForce RTX 2050. Cada escenario se midió durante unos diez segundos tras el arranque. El percentil 95 indica el tiempo en que terminó el 95 % de los fotogramas.

| Escenario y versión | FPS medios | Percentil 95 en ms | Máximo en ms | CPU media | GPU media | RAM pico en MiB | GPU máxima |
|---|---:|---:|---:|---:|---:|---:|---:|
| [Dos frentes 16.4.6](pruebas/mundo-1647/antes-frentes.json) | 243,17 | 7,22 | 34,43 | 10,0 % | 43,6 % | 753 | 50 °C |
| [Dos frentes 16.4.7](pruebas/mundo-1647/despues-frentes.json) | 335,28 | 6,09 | 32,75 | 9,7 % | 59,3 % | 758 | 54 °C |
| [1.000 refuerzos 16.4.6](pruebas/mundo-1647/antes-mil.json) | 46,22 | 49,25 | 78,11 | 10,2 % | 28,7 % | 863 | 48 °C |
| [1.000 refuerzos 16.4.7](pruebas/mundo-1647/despues-mil.json) | 73,26 | 38,86 | 75,46 | 10,2 % | 34,1 % | 861 | 51 °C |

CPU y memoria corresponden al proceso. La CPU se normalizó entre los procesadores lógicos. La utilización y temperatura de la GPU las dio el dispositivo completo mediante `nvidia-smi`. Cada fila utiliza 14 muestras en los diez segundos finales del registro. Se adjuntan los CSV de [frentes antes](pruebas/mundo-1647/antes-frentes.csv), [frentes después](pruebas/mundo-1647/despues-frentes.csv), [refuerzos antes](pruebas/mundo-1647/antes-mil.csv) y [refuerzos después](pruebas/mundo-1647/despues-mil.csv).

El escenario masivo terminó en ambas versiones con dos guerras activas. Los máximos de combatientes visibles fueron 1.037 y 1.025. La simulación dio 49,96 y 49,92 pasos por segundo respectivamente, frente a un objetivo de 50. La prueba de [ejecución en segundo plano](pruebas/mundo-1647/legion.txt) reprodujo 80 pasos idénticos y 98 heridos. También se verificaron [1.000 llegadas y su recarga](pruebas/mundo-1647/performance_rules.txt), [equipamiento del ejército](pruebas/mundo-1647/army.txt) y [sonidos de oficios](pruebas/mundo-1647/work_audio.txt).

### Límites de la medición y pendientes

- **Quedan tirones en batallas masivas.** En la nueva versión 177 de 733 fotogramas superaron 16,67 ms. El percentil 99 fue 51,31 ms. La prueba no acredita 60 FPS estables.
- Los refuerzos luchan y mueren. El mínimo de supervivientes de los 1.000 refuerzos fue 233 antes y 230 después. En la 16.4.6 el contador global todavía reflejaba solo 13 bajas al final de la ventana. En la 16.4.7 ya registraba 803 acumuladas en la partida de prueba. El escenario mide una batalla con efectivos decrecientes y diferente trabajo de retirada y dibujo. No permite atribuir la diferencia de FPS a una sola optimización ni medir 1.000 vivos constantes.
- Los promedios varían entre ejecuciones. Una pasada previa del escenario masivo dio 51,65 y 66,54 FPS. La tabla usa el par de mediciones consecutivas de los ejecutables finales. Las simulaciones autónomas pueden terminar en estados diferentes incluso con la misma semilla al cambiar las reglas.
- La cobertura incluye dos tamaños de valle en las partidas largas y tres niveles de zoom en el mapa. Quedan por medir sesiones de varias horas con muchas coronas y otras GPU. Las pruebas de restauración incluyen partidas de ejemplo y guardados generados durante los recorridos. No se ensayó cada partida personal existente.

El ejecutable principal y la copia local de la fase tienen el mismo SHA-256, `C89EB5DA986252B7C939F403AA602236578A398461EAEA4D4528DE458775CA90`. El repositorio contiene el código, las pruebas y las evidencias. Los binarios se conservan en la carpeta local `build`.

## Repetir las pruebas

En la raíz del proyecto con Godot 4.6.3 estándar. Sustituye `godot` por la ruta del motor si hace falta. El primer comando importa los recursos. Las dos últimas pruebas de escena necesitan una ventana con GPU. Los datos de prueba y capturas nuevas se escriben en `build/lab/1647`.

```powershell
New-Item -ItemType Directory -Path build/lab/1647 -Force
godot --headless --path . --import
godot --headless --path . --script res://tests/world_growth.gd
godot --headless --path . --script res://tests/world_growth.gd -- --natural
godot --headless --path . --script res://tests/world_explore.gd
godot --headless --path . --script res://tests/communities.gd -- --size=192 --seed=31415 --years=115
godot --headless --path . --script res://tests/communities.gd -- --size=384 --seed=31415 --years=115
godot --headless --path . --script res://tests/world_war.gd
godot --headless --path . --script res://tests/strategic_war.gd
godot --headless --path . --script res://tests/strategy_speed.gd
godot --path . --resolution 1536x864 --script res://tests/world_map.gd
godot --path . --resolution 1536x864 --script res://tests/world_clock.gd
```

Para comparar ejecutables, exporta cada etiqueta con la plantilla Windows correspondiente a Godot 4.6.3. Conserva ambos archivos en `build` con los nombres indicados en [el script de medición](../tests/medir_mundo.ps1). Ejecútalo desde PowerShell 7 con `nvidia-smi` disponible. Cada pasada crea perfiles independientes para proteger partidas y preferencias.

```powershell
.\tests\medir_mundo.ps1 -Phase antes
.\tests\medir_mundo.ps1 -Phase despues
```

Los [registros y capturas](pruebas/mundo-1647/) acompañan el informe. Los datos de los ejemplos de guerra empiezan en una partida avanzada. Para medir las bajas nuevas se descuenta lo acumulado antes de la prueba.
