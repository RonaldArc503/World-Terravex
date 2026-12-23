# Partidas de Cuenca del Ámbar

## Mundos sin humanos

El primer arranque sin partidas y cada mundo nuevo comienzan con fauna y flora, sin habitantes, aldeas ni reinos. Si ya hay un guardado, se reanuda la partida habitual. Usa **F9 → Nueva partida** para empezar otro valle. En **Criaturas → Humano**, el primer clic válido funda una aldea en ese lugar. La simulación conserva el tiempo transcurrido antes de la fundación y cada clic añade solo una persona.

Los nombres locales dependen de los habitantes vivos. A escala regional, una corona sigue representando a sus provincias habitadas aunque la capital esté vacía. Si no queda nadie en sus territorios, el mapa y el Atlas ocultan su nombre. El historial y las ruinas se conservan. Al repoblar un asentamiento, su etiqueta vuelve a aparecer.

El guardado utiliza el indicador de fundación manual de la primera aldea para distinguirla de los mundos anteriores con seis fundadores. La carga respeta las llegadas, los nacimientos y el inventario de semillas propio de cada caso.

- [Inicio sin humanos](pruebas/origen/inicio-vacio.png) · [Primer habitante](pruebas/origen/aldea-inicial.png) · [Después de la extinción](pruebas/origen/sin-reino.png) · [Atlas](pruebas/origen/atlas-sin-reino.png)
- [Prueba de interfaz y guardado en disco](pruebas/origen/vacio3.txt) con `tests/empty_world.gd` en Godot 4.6.3. Incluye cuatro niveles de zoom, repoblación y dos formas de crear otro valle.
- [Dos reinos y partida antigua](pruebas/origen/aldeas-vacias1.txt) con `tests/empty_settlements.gd`. Ámbar perdió sus 12 habitantes, Sauceda conservó 7 y el ejemplo anterior mantuvo sus 35 habitantes.
- [Prueba del ejecutable](pruebas/origen/prueba-origen.json) de 10 segundos en un mapa de 384 × 384 con 60 animales, 0 personas y 0 asentamientos. La RTX 2050 registró 383,57 FPS de media a 768 × 432 internos en esta escena sin población humana. El [muestreo](pruebas/origen/mon-origen.csv) registró 54,36 segundos acumulados de CPU incluyendo el arranque, hasta 1.208 MiB de RAM del proceso, 80 % de uso de GPU, 499 MiB de VRAM total y 57 °C.

## Herramientas de naturaleza

En **Configuración → Partida** puedes guardar, cargar, copiar y crear mundos. La selección de criatura o poder se descarta al cargar. Los efectos sí forman parte del mundo. El bloque opcional `wilderness.ground` indica en qué paso se agota el combustible de cada foco de superficie. Los incendios de árboles y edificios conservan sus registros habituales. Si al fundar en pausa comienza una disputa fronteriza, se incluye el ejército junto con la estrategia desde ese mismo instante.

## Verificación de escritura en la fase 16.6

El hilo de escritura vuelve a leer el temporal, comprueba la cabecera, el resumen y el tamaño, descomprime el cuerpo y compara cada byte con la serialización original antes de rotar el respaldo. Así evita reconstruir todos los objetos durante esta comprobación. Al abrir la partida se mantienen la decodificación completa y las validaciones del mundo y la cámara. El esquema sigue en la versión 1. El índice de entregas de cada aldea se descarta al terminar su turno y queda fuera del archivo.

[Mediciones y prueba de recuperación](ESCALA-16.6.md)

## Guerras simultáneas en la fase 16.4

El formato 1 admite una sección opcional `region.strategy` con versión propia. Incluye las guerras y sus pares hostiles, tratados, participantes, objetivos, pérdidas, crónica, ocupaciones, columnas, asignaciones, daños, costes y proyectiles. Las personas conservan su ID regional y su registro militar en `region.army`. La carga reconstruye el índice de despliegue y las reservas antes de admitir órdenes. Se rechazan integrantes duplicados, destinos incompatibles y proyectiles ajenos al frente. Las capas opcionales del mapa, la pestaña y la página se guardan en `view.strategy_ui`.

Una expedición de una versión anterior conserva su trayecto y combate hasta la vuelta. Las nuevas campañas usan frentes independientes. La ausencia de la sección nueva equivale a un registro vacío. Al perder un refugio por incendio o cerrar una puerta, se revisan las reservas de los evacuados antes del siguiente guardado.

[Continuidad en ocho puntos de una guerra](pruebas/estrategia/campana-validada.txt) · [Dos procesos Windows](pruebas/estrategia/reinicio.txt) · [Informe](ESTRATEGIA.md)

## Guardado incremental en la fase 16.3

El autoguardado y F5 durante la partida fijan el estado entre dos grupos de simulación. Se copian la vista, las aldeas, la fauna, los inventarios, la navegación y el orden de los árboles y de sus turnos. El bosque se serializa en lotes en el hilo principal. Si un árbol cambia antes de su turno de copia, se conserva su registro anterior. Dos árboles que han ocupado la misma celda mantienen identidades distintas.

El escritor recibe los valores cuando están completos. La captura pendiente sigue avanzando en pausa y en el Atlas. Al abrir el menú de partidas, cargar otro mundo o salir, el juego espera a que termine. El cierre normal además guarda el instante de salida. Esas operaciones todavía pueden requerir una espera.

Se conserva el formato 1. El campo opcional `view.pending_time` guarda hasta 0,20 s simulados pendientes de recuperación. Las partidas anteriores empiezan sin tiempo pendiente. Las cachés gráficas y de búsquedas se reconstruyen al cargar.

[Validación de sesión](pruebas/rendimiento/save_session.txt) · [Comparación de la captura con el instante original](pruebas/rendimiento/comparacion.txt) · [Mediciones](RENDIMIENTO-16.3.md)

## Ejército en la fase 16.2

El bloque opcional `region.army` versión 1 guarda el servicio de cada persona, su rango, experiencia, salud, moral, desgaste, destino de evacuación, objetivo, acción en curso y posiciones de combate. Conserva las estadísticas de cada aldea y los proyectiles con salida, destino, tiempo y punto de intercepción. La pantalla de Ejército y su página se guardan en la vista. Los sonidos y partículas se calculan al reproducir la escena.

Las partidas antiguas conservan su economía. Los miembros de una campaña o entrenamiento activo continúan en el ejército con las piezas que ya portaban. El arsenal reconstruye el equipo individual. La siguiente actualización añade el bloque nuevo. La validación comprueba afiliación, capacidad de los refugios, límites de los valores, participantes en el conflicto y proyectiles. [Continuidad de campaña](pruebas/ejercito/war_save.txt) y [pruebas de Ejército](pruebas/ejercito/army.txt).

## Territorios en la fase 16.1

`region.territory`, versión 1, conserva la influencia y aldea de cada celda, los focos de ocupación de cada administración, las extracciones de piedra agrupadas, los colores de origen, el orden de actualizaciones pendientes, la superficie de referencia y la tendencia anual. Las capitales y la reputación siguen en `region.realms`. Al recuperar una partida, el juego deriva los contactos disputados de esas relaciones y de la propiedad local.

El guardado incluye la visibilidad del color, fronteras y nombres, la posición consultada, la aldea seleccionada y las cinco velocidades. Los mundos regionales anteriores calculan una primera distribución al abrirse. El bloque nuevo se incorpora al avanzar la simulación o fundar una aldea. **Configuración → Batallas → Territorios** crea una copia independiente en pausa.

[Pruebas de continuidad](pruebas/territorios/influencia.txt) · [Partidas anteriores](pruebas/territorios/partidas.txt) · [Reinicio en Windows](pruebas/territorios/reinicio.txt)

## Caminos y murallas en la fase 16

El bloque opcional `region.walls`, versión 1, aparece al iniciar la primera obra pública. Por aldea guarda tramos, ubicación y orientación de cada puerta, longitud de ambos lados, materiales según la etapa, daños, encargo, trabajador, alarma y recuentos de asedios, brechas y reparaciones. Los pasos de trabajo pendientes se conservan en el habitante. Las partidas anteriores empiezan sin obras públicas y mantienen sus rutas.

La carga comprueba los enlaces, los obstáculos, la tecnología, las reservas y la posición de los soldados. Reconstruye el pavimento común y el cierre temporal de la entrada. Una obra a medias reserva el tramo una sola vez. Durante la retirada se recupera el recorrido desde el exterior de la puerta. La vista guarda el panel, el enlace y la puerta seleccionados.

**Configuración → Batallas → Asedio** abre una partida independiente en pausa. [Continuidad del asedio](pruebas/murallas/fortificaciones.txt) · [Datos inválidos](pruebas/murallas/reglas.txt) · [Nueve partidas anteriores](pruebas/murallas/partidas.txt) · [Reinicio en Windows](pruebas/murallas/reinicio.txt)

## Aldeas y cumpleaños en la fase 15.1

Los registros de `village.family.members` admiten un dato adicional al final de la fila, el paso del próximo cumpleaños. La edad actual y el paso de nacimiento se conservan. Al reanudar una partida antigua, el primer paso asigna a cada persona viva el tiempo proporcional que le faltaba y adapta su longevidad al intervalo de 84 a 90 años. La conversión conserva el generador aleatorio y el historial de fallecidos. Un guardado antiguo abierto en pausa puede volver a guardarse antes de esta conversión.

La marca opcional de `region.local` identifica las aldeas creadas al colocar personas. Permite fundar en el paso cero, conservar un concejo independiente y tener comunidades sin enlace por tierra. La plaza, la fuente de agua, los caminos, la población, los inventarios y los talleres usan los mismos registros que las demás aldeas. El límite de cuatro asentamientos de origen automático se comprueba por separado.

[Pruebas de migración y edades](pruebas/pioneros/edades.txt) · [Nueve partidas anteriores](pruebas/pioneros/partidas.txt) · [Dos reinicios en Windows](pruebas/pioneros/reinicio.txt)

## Urbanismo y molinos en la fase 15

**Configuración → Ejemplos → Molino** y **Configuración → Batallas → Arqueros** abren copias independientes en pausa del [molino de Ámbar](../examples/molinos.sav) y de la [batalla entre Sauceda y Ámbar](../examples/batalla.sav). Para volver a tu mundo, elige **Configuración → Partida → Cargar**.

El bloque opcional `region.milling` versión 1 guarda en cada aldea los solares, las obras terminadas, el trabajador asignado, la búsqueda en curso, la harina, el pan y sus reservas y totales. Las tareas guardan la ruta y el tiempo restante del adulto que las realiza. `view.milling` y `view.workshop` identifican el panel y el edificio seleccionado. En combate, la hora del ataque y los participantes de la campaña permiten reconstruir las animaciones al cargar.

Las partidas anteriores arrancan sin talleres ni pan añadidos. Se comprueban los accesos, el consumo de materiales, las reservas y la producción al restaurar. Las obras existentes mantienen su ubicación aunque sean anteriores a la regla de separación. El planificador protege sus alrededores al elegir nuevos solares.

## Barrios y defensa en la fase 14

**Configuración → Ejemplos → Barrios** guarda el mundo actual y abre una copia en pausa del [entrenamiento de Ámbar](../examples/barrios.sav). Para volver a tu mundo, usa **Configuración → Partida → Cargar**.

El bloque opcional `region.districts` versión 1 conserva por aldea las posiciones de los pozos, el patio y las torres, los usos de agua, los ejercicios, la participación de arqueros, los arcos y espadas fabricados y perdidos y las identidades de sus portadores. Las prácticas reservan al mismo vecino y se reanudan con su ruta y tiempo restantes. Las nuevas partidas en marcha pueden incluir el tramo entre el puesto de reunión y el camino regional. La cámara recuerda el panel en `view.districts` y los índices de visita en `well_index` y `tower_index`.

Cuando falta el bloque, las obras y las armas nuevas empiezan a cero. El asentamiento conserva sus construcciones y habitantes. El siguiente ciclo de desarrollo decide cuándo puede pagar las mejoras. Al cargar se comprueban las posiciones, las reservas, el reparto del equipo y el balance de materiales.

## Navegación y colonias en la fase 13

**Configuración → Ejemplos → Navegación** abre una copia en pausa de [la Alondra camino de Sauceda](../examples/navegacion.sav). El menú **Mundo → Entorno → Río** permite cambiar de puerto. El guardado conserva la aldea elegida, el panel en `view.port` y el seguimiento del barco en `view.tracking`.

El bloque opcional `region.river` versión 1 guarda el avance del astillero, las identidades de los tripulantes, el destino, el tiempo de viaje, los tramos explorados, las capturas a bordo, las existencias, el consumo y el origen de las colonias. También registra los bancos de peces compartidos que se han reducido y su reposición acumulada. La tripulación usa los mismos habitantes y cargas que la región. Al reanudar se reconstruyen sus reservas y se comprueba el balance.

Los guardados regionales anteriores arrancan con los muelles que ya tenían, sin barcos ni pesca acumulada. Cada comunidad decide cuándo construir. Las partidas con cuatro aldeas requieren el bloque fluvial. [Continuidad de la fase 12](pruebas/fluvial/guardado.txt) · [Pruebas de rechazo](pruebas/fluvial/reglas.txt) · [Reinicio del ejecutable](pruebas/fluvial/reinicio.txt).

## Culturas y ampliación del valle en la fase 12

**Configuración → Ejemplos → Culturas** (F12) guarda el mundo activo y abre una copia independiente de Sauceda. **Reinos → Desarrollo → Cultura** (Z) abre la ficha de la comunidad elegida. La pestaña se conserva en `view.culture`. El punto de referencia del zoom se guarda en `view.wheel` para mantener el encuadre durante una transición.

El bloque opcional `region.culture` versión 1 conserva por aldea la tradición, la creencia, las celebraciones, el fervor, el último rito, el estilo, las tres obras cívicas y los extremos y la fila del puente. Al cargar se validan sus emplazamientos y se reconstruye la altura del paso sobre el agua. El balance incluye la obra ya pagada. Las aldeas de partidas regionales anteriores desarrollan su cultura a partir de los siguientes ciclos anuales.

El lado guardado y los identificadores originales se respetan. Solo al crear un mundo se propone el nuevo lado de 384 m. También se guardan los adultos en espera de cama, las viviendas adicionales y los cultivos más allá de la novena parcela. El archivo mantiene la protección previa de 64 MiB en el almacenamiento y al descomprimir. [Ensayo de continuidad](pruebas/culturas/guardado.txt) · [Ampliación de una partida anterior](pruebas/culturas/casas_anterior.txt).

## Tecnología y bajas de fase 11

**Configuración → Ejemplos → Tecnología** (F10) guarda el mundo activo y crea una copia en pausa. **Reinos → Desarrollo → Tecnología** (I) permite comparar aldeas. Al guardar se conserva la pestaña abierta.

El bloque opcional `region.technology` versión 1 contiene por aldea el progreso, proyecto activo, encargo de taller, cantidades fabricadas y perdidas, portadores de cada tipo de equipo e identificadores de caídos. La carga reconstruye el equipo visible desde esos registros y valida su relación con la campaña y las reservas. Las partidas previas conservan los recursos, soldados y gobiernos. Empiezan sin avances ni equipo acumulado y los soldados ya en marcha continúan sin equipo. [Pruebas de migración, guardado y bajas](pruebas/tecnologia/guardado.txt).

## Campañas y criaturas de fase 10

**Configuración → Batallas → Guerra** (F6) conserva la partida actual y abre una copia en plena marcha. Los habitantes y animales añadidos desde **Criaturas** se guardan con el resto de la población. La especie seleccionada para colocar es temporal.

El bloque opcional `region.campaign` versión 1 guarda autonomía, treguas, defensores, inicio de batalla, contadores y último resultado. La ruta mantiene el grupo movilizado, el objetivo y la etapa del viaje. Cada soldado conserva su identidad, su camino y su carga. También se recuerda la vista de ejércitos. En partidas anteriores, las aldeas arrancan sin campañas, treguas ni presión acumulada. Conservan los acuerdos y cargos que ya existían. Consulta las [pruebas de continuidad](pruebas/guerras/guardado.txt).

## Gobiernos y migración de fase 9

Desde **Configuración → Ejemplos** se puede abrir una copia independiente del ejemplo de aldeas o de [reinos](REINOS.md). **F7** abre el segundo ejemplo y **F8** conserva el primero.

El bloque opcional `region.realms` versión 1 guarda los cargos por aldea, la capital, el inicio de mandato, la reputación bilateral, los trueques completados desde el comienzo del registro político, el último contacto, la fecha de alianza y hasta 80 acontecimientos. También se guardan el panel y el desplazamiento de la crónica. El atlas se reconstruye con las mismas reglas. Los desplegables de la barra se cierran al cargar.

Al abrir un valle regional habitado anterior, cada aldea fundada elige entre sus residentes actuales. Los vínculos comienzan en cero. Los trueques históricos del registro económico permanecen intactos y los viajes pendientes cuentan para la reputación cuando terminan. La carga valida las referencias de gobernantes y capitales, la cronología de los vínculos y el rango de reputación. [Ensayo de migración y continuidad](pruebas/reinos/guardado.txt).

## Continuar una partida

Al abrir el ejecutable sin opciones se reanuda el guardado legible más reciente. Con la carpeta vacía se crea el valle inicial. Si el juego estaba en pausa, vuelve en pausa. Pulsa **Espacio** para continuar. El tiempo que pase con la ventana cerrada no altera el mundo.

| Acción | Resultado |
|---|---|
| **F5** | Escribe el punto manual del mundo activo. La confirmación aparece después de verificar el archivo. |
| **F8** | Guarda automáticamente el mundo actual y abre una copia independiente de [Tres aldeas](ALDEAS.md). La copia empieza en pausa. |
| **F9** | Abre Partidas. El mundo y el reloj de guardado quedan en pausa. Usa el ratón, la rueda o las flechas arriba y abajo para seleccionar un mundo. |
| **Cargar** | Elige el punto manual o automático del mundo seleccionado y confirma. Si vuelves a un punto anterior del mismo mundo, los cambios posteriores en memoria se descartan. |
| **Guardar copia** | Conserva el progreso del original, crea otro mundo con un nombre propio y pasa a jugar en la copia. Útil antes de volver atrás. |
| **Nueva partida** | Permite elegir nombre y semilla. Se guarda el mundo actual antes del cambio. Al crear un mundo se pueden cambiar los parámetros del generador y la población de fauna. |
| **Al azar** | Propone otra semilla y conserva los valores que hayas ajustado en el formulario. |
| **R** | Crea una partida con una semilla aleatoria. |
| **Eliminar** o **Supr** | Muestra la confirmación para la partida anterior seleccionada. La partida activa está protegida. |
| **Esc** | Vuelve al listado o cierra el menú. |

### Eliminar una partida anterior

Abre **F9**, [selecciona el mundo](pruebas/semillas/semillas-lista.png) y pulsa **Eliminar**. Comprueba el nombre, la semilla y la fecha en la [confirmación](pruebas/semillas/semillas-eliminar.png). **Cancelar** vuelve al listado. **Eliminar partida** envía a la papelera de Windows la carpeta de ese mundo, con sus guardados manual y automático y sus respaldos. Si hay archivos ajenos o la papelera no está disponible, el juego conserva la carpeta. Para retirar el mundo en uso, cambia primero de partida.

[Prueba de interfaz en una carpeta temporal](pruebas/semillas/menusemilla1.txt). Se canceló una eliminación y se confirmó otra. La partida activa y el tercer mundo siguieron disponibles y se volvió a cargar el mundo de los lagos.

La [prueba de continuidad](pruebas/semillas/sesion-semilla2.txt) verificó el guardado manual y automático, la recuperación de un respaldo, el reinicio con el último mundo activo y las nueve capas del Atlas. La captura tras cargar la partida en pausa coincidió píxel por píxel con la original.

El guardado regional incluye las reservas de cada aldea, el estudio de nuevas tierras, las rutas, los hogares en tránsito y los dos lotes de cada trueque. Si se guarda durante el regreso, la entrega de ida ya está contabilizada. Al volver a cargar, el mercader continúa con el pago y conserva su posición en el camino. El listado suma los habitantes y edificios terminados de todas las aldeas.

Las partidas regionales de la fase de oficios conservan la aldea existente como primer asentamiento. La expansión se evalúa en los pasos posteriores a la carga. Los mundos clásicos mantienen su simulación original. [Ver las pruebas de continuidad](pruebas/aldeas/guardado.txt).

![Selector de mundos](pruebas/guardado/mundos.png)

[Dos puntos de guardado](pruebas/guardado/partidas.png) · [Confirmar una carga](pruebas/guardado/confirmar.png) · [Nueva partida](pruebas/guardado/nueva.png)

El guardado automático se activa cada 60 segundos de juego activo, a cualquier velocidad de ×1 a ×5. También se realiza al cambiar a otro mundo y al cerrar normalmente la ventana. Al interrumpir el proceso desde el administrador de tareas, detenerlo desde el editor o perder la alimentación, solo se podrá recuperar el último guardado completado. Las ejecuciones con `--benchmark` o `--capture` quedan fuera de las partidas.

## Archivos y recuperación

En Windows, pega esta ruta en la barra del Explorador.

```text
%APPDATA%\Godot\app_userdata\Cuenca del Ámbar\partidas
```

Cada carpeta numérica identifica un mundo, incluso si comparte nombre o semilla con otro. Para hacer una copia externa, cierra el juego y copia la carpeta completa incluyendo su identificador. Los puntos `manual.sav` y `auto.sav` rotan por separado. Al confirmar la escritura, la versión válida anterior pasa a `.bak`. Si el punto principal falta o falla la comprobación, se intenta recuperar ese respaldo y se avisa al jugador.

El cambio a otro mundo se cancela si falla el guardado previo. En un error de cierre, la primera solicitud conserva la ventana abierta y muestra un aviso. Una segunda solicitud de cierre permite salir sin guardar. Evita abrir el mismo mundo en dos procesos a la vez.

## Qué se conserva

- Terreno por semilla y versión del generador, rocas restantes, árboles, edad, especies, frutos, reproducción, inventario del observador y reservas compartidas.
- Animales y personas con sus posiciones actuales y anteriores, rutas, tramos parciales, necesidades, decisiones, objetivos, cargas y tiempos de trabajo.
- Despensa, terrenos reservados, tránsito acumulado, materiales, trabajadores, entregas y progreso de cada obra.
- En los valles regionales se conservan las parcelas, las condiciones de cultivo, el progreso de cada cosecha, los sacos de siembra, los inventarios del granero y el almacén, los encargos, las cargas y la búsqueda de nuevos terrenos.
- Paso de simulación, grupo de fauna, fracción de tiempo entre pasos, orden de actualización y estado de los tres generadores aleatorios cuando hay habitantes.
- Cámara, giro, zoom actual y objetivo, selección, seguimiento, paneles, ocultación de copas, velocidad, pausa, ciclo solar y reloj de los efectos ambientales.

El esquema 1 de `world_state.gd` usa identificadores locales por planta para mantener las referencias compartidas, incluso cuando un árbol talado y una semilla nueva ocupan la misma celda en momentos consecutivos. Las mallas, los índices por sector y las texturas de caminos se reconstruyen. Los avisos temporales y el menú de carga se cierran.

La captura se toma entre pasos. Un hilo recibe datos independientes y realiza la codificación binaria sin objetos, la compresión Zstandard y la escritura en un archivo temporal. El lector verifica la versión, los límites de tamaño y el resumen SHA-256 de la cabecera de datos y del cuerpo comprimido. El escritor vuelve a abrir el temporal antes de rotar el respaldo. Para cargar, se valida la simulación candidata antes de reemplazar la actual. La versión 2 del generador incluye los ajustes del mundo, especies, presas, huidas y retornos. Al cargar, se consulta la versión del generador guardada para reconstruir cada relieve. Los mundos de la versión 1 conservan el terreno original. Se rechazan los esquemas desconocidos.

## Oficios e inventario personal

El registro opcional `village.trades` guarda las seis habilidades de cada habitante, su especialidad, los participantes y los tiempos de una clase, los vínculos de aprendizaje, la fabricación en curso, la última herencia recibida y la titularidad de herramientas y viviendas. Se conserva la selección del panel **O**.

Los guardados regionales anteriores asignan un titular inicial a cada refugio y vivienda privada terminados. Se tienen en cuenta la residencia y los familiares a cargo. No se crean herramientas, materiales ni puntos de experiencia retroactivos. Los recursos compartidos siguen en el almacén y el granero. La validación comprueba los vínculos de las clases, los titulares vivos, el total de bienes heredados y el balance de madera y piedra. [Pruebas de migración y reanudación](pruebas/oficios/continuidad.txt).

## Familias y crecimiento

Se guardan identidad, fecha de nacimiento, edad, generación, padres, pareja, hijos, vivienda, gestación, plazo hasta otra gestación y fallecimientos. Las referencias a familiares que han muerto se mantienen en el registro. El panel de partidas cuenta a los habitantes vivos. Se conservan la página y la persona seleccionada.

Los archivos del generador regional que todavía carecen de registro familiar empiezan el calendario familiar al cargarlos. Cada fundador conserva su edad y el trabajo actual. Se respetan las obras y los recursos que ya tenía la aldea. El calendario familiar avanza con la simulación y se congela en pausa. Se verificó la [migración de una copia del guardado agrícola anterior](pruebas/familias/continuidad.txt).

## Compatibilidad agrícola

El registro opcional `village.farming` de los mundos regionales contiene la información de la [aldea agrícola](AGRICULTURA.md). Al abrir un guardado regional anterior se recuperan primero sus habitantes, obras y recursos. Reciben los tres sacos iniciales de cereal y pueden comenzar la expansión al completar los dos refugios. Los mapas clásicos del generador 1 mantienen su simulación original. Para cultivar en un valle con atlas, elige **F9 → Nueva partida**.

Las pruebas verifican la [continuación en once puntos](pruebas/agricultura/continuidad.txt) y el [reinicio del ejecutable](pruebas/agricultura/reinicio.txt) desde una copia aislada de la aldea en pausa.

## Pruebas

| Prueba | Resultado |
|---|---|
| [Continuidad del modelo](pruebas/guardado/continuidad.txt) | Tres semillas con 120 animales. Datos idénticos al cargar y tras 1, 10, 100 y 1.000 pasos completos. Se incluyeron transporte y construcción simultáneos, una tala durante un trayecto y un valle sin personas con cosecha, tala, siembra y minería. También se comprobó que el estado capturado permaneciera inmutable. |
| [Población ampliada](pruebas/guardado/continuidad.txt) | 2.000 animales con fundadores y el mismo estado tras 50 pasos completos. |
| [Escena en la RTX 2050](pruebas/guardado/sesion.txt) | Teclas y botones, 60 segundos activos acumulados, pausa, tres mundos, respaldo dañado, versión desconocida, fallo de escritura y reintento. |
| [Reapertura del ejecutable en Windows](pruebas/guardado/reinicio.txt) | Dos procesos sucesivos del ejecutable exportado en un perfil aislado. F5 y cierre normal en pausa, reapertura y segundo cierre. Coincidieron los cuerpos de los guardados y se rotó el respaldo. |
| [Regresión](pruebas/guardado/regresion.txt) | Tres semillas, controles de cámara, regeneración y pausa. |

En la escena de seguimiento de Nilo coincidieron los 331.776 píxeles de la imagen de 768 × 432. La comparación se hizo con la misma GPU y sin notificaciones transitorias.

[Antes de guardar](pruebas/guardado/antes.png) · [Después de cargar](pruebas/guardado/despues.png)

La captura de datos en el hilo principal tardó entre 14 y 16 ms en los tres casos con 120 animales y unos 21 ms con 2.000 en la ejecución de desarrollo registrada. El guardado puede producir un pico de tiempo de cuadro. Estas pruebas de continuidad no certifican 60 FPS sostenidos durante el guardado.

### Repetir las pruebas desde la raíz del proyecto

Con Godot 4.6.3 en el PATH de PowerShell y la exportación de Windows actualizada, ejecuta los siguientes comandos. Los archivos temporales del ensayo de sesión y de reinicio se alojan bajo `build/`.

```powershell
godot --headless --path . --script res://tests/continuity.gd
godot --path . --script res://tests/save_session.gd
godot --headless --path . --script res://tests/check.gd
.\tests\restart.ps1
```
