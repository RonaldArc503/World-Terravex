# Fase 12 · Culturas, creencias y arquitectura

![Sauceda, año 240](pruebas/culturas/cultura.png)

## Recorrido por Sauceda

En **Partida → Ejemplo de culturas** se abre una copia en pausa del año 240. Selecciona **Puente** para ir al paso sobre el río y **Fogata** para acercarte a la plaza. En **Mundo → Día o noche** puedes ver el resplandor del fuego. Cambia de aldea en la fila superior de la ficha para comparar los estilos locales. Puedes volver a esta vista desde **Aldea → Cultura y religión** o **Reinos → Cultura**.

[Puente](pruebas/culturas/bridge.png) · [Muelle](pruebas/culturas/dock.png) · [Estatua](pruebas/culturas/statue.png) · [Fogata de noche](pruebas/culturas/noche.png) · [Otra aldea](pruebas/culturas/vecinos.png)

## Cómo nace una tradición

Cada año, una aldea habitada con los dos refugios terminados evalúa su entorno y sus oficios. La fertilidad, el bosque, los minerales y la cercanía del agua dan ventaja a distintas tradiciones. La semilla y la posición resuelven diferencias locales. Cuando se abre el almacén, la aldea puede escoger una creencia. También influyen las reservas de grano, los nacimientos, las muertes y los riegos. Las tradiciones cercanas favorecen la diversidad. Dos comunidades pueden compartir cultura o religión.

| Tradición | Creencia afín | Ceremonia de esa creencia |
|---|---|---|
| Espigas de oro | Sol de la siega | Danza del grano |
| Gente del aliso | Árbol de la vida | Noche de las brasas |
| Manos de roca | Ancestros de piedra | Vigilia ancestral |
| Pueblo del junco | Espíritu del río | Canto del agua |

La elección cultural y la religiosa se hacen por separado y se conservan en la aldea, incluso al cambiar de reino. En la semilla 414, por ejemplo, la Gente del aliso adoptó el Espíritu del río. Hay una tradición y un culto común por comunidad. El modelo aún no contempla la conversión individual.

La fogata permite celebrar un rito anual si queda comida libre tras las reservas. La comprobación de comida no consume una ración. La devoción sube seis puntos por ceremonia, cuatro adicionales con estatua y tres adicionales si hay muelle y se venera al Espíritu del río. Sin ceremonia desciende cuatro. Los vecinos disponibles a tres metros o menos recuperan energía según la devoción. La crónica registra las decisiones, el primer rito y los cambios arquitectónicos.

## Obras y estilos

Las obras cívicas se resuelven en la revisión anual y se descuentan del almacén. Sus ubicaciones, materiales y requisitos se conservan en la partida. Las viviendas siguen requiriendo trabajadores y entregas.

| Obra | Madera | Piedra | Emplazamiento y condiciones |
|---|---:|---:|---|
| Fogata | 2 | 1 | Plaza despejada con acceso desde el almacén. |
| Muelle | 6 | 0 | Toma de agua de la aldea después de la casa comunal. |
| Estatua | 1 | 4 | Junto a la aldea, con comunal, tres ritos y al menos 50 de devoción. |
| Puente | 5 más la mitad entera de la distancia entre extremos | 2 | Comunal, nueve habitantes, al menos 12 maderas libres y un cruce viable. |

La aldea conserva un margen de cuatro maderas al decidir una obra de plaza o un muelle. Para el puente busca orillas accesibles hasta 30 m río arriba o abajo, con una separación de hasta 19 m, poco desnivel y sin cascadas ni obstáculos en el paso. Al construirlo, los caminos usan la altura de las tablas, los personajes y animales pueden cruzar y la influencia territorial puede pasar a la otra orilla. El muelle acompaña la toma de agua y puede reforzar el culto fluvial. La navegación en barcos queda pendiente.

Las casas empiezan con **Madera y paja**. Tras dos ceremonias y una casa comunal aparecen las **Vigas talladas**. Con estatua, poleas y 65 de devoción se alcanzan **Torres y tejas**. Se actualiza el aspecto de los edificios conservando su ubicación, titular, materiales entregados y habitantes.

## Población y vivienda

![Ampliación de Ámbar](pruebas/culturas/barrio.png)

En **Criaturas** cada clic válido añade un individuo, incluso en pausa. Ya no se aplican los cupos de 10.000 animales, 24 habitantes, tres viviendas familiares o nueve parcelas. Para un adulto hace falta una aldea regional conectada con la casilla elegida. Se incorpora a la más próxima y puede esperar vivienda antes incluso de que se terminen los primeros refugios.

El censo incluye a los recién llegados, los embarazos y las mudanzas en marcha. Los vecinos alternan viviendas y parcelas según la demanda. Cuando una ubicación bloquearía un paso, la búsqueda con déficit de camas prueba alternativas. Si faltan materiales cercanos, los trabajadores pueden buscar más lejos y tienen que recorrer el trayecto. La intervención del jugador no añade comida ni materiales.

El panel de habitantes indica camas ocupadas y reservadas o cuántas faltan. **Aldea → Viviendas** recorre todas las casas y **Aldea → Cultivos** todas las parcelas. El tamaño del terreno, la disponibilidad de recursos y el coste de simular cada individuo siguen condicionando el crecimiento. En esta fase se mantienen tres aldeas por región y la protección de 64 MiB de los archivos de partida. La [fase 13](NAVEGACION.md) permite fundar una cuarta aldea por río. El selector de fauna inicial se aplica al crear el mundo.

## Cámara y mundo ampliado

- Los nuevos mundos proponen **384 × 384 m** frente a los 192 × 192 anteriores. Se duplica cada lado y se cuadruplica la superficie. En [el formulario de creación](pruebas/culturas/opciones.png) se puede ajustar el lado desde 144 m. Las partidas anteriores mantienen su geografía.
- La rueda conserva el punto bajo el cursor durante la transición, dentro de los límites del valle. Arrastra con el botón izquierdo o central para moverte. El izquierdo distingue un clic de un desplazamiento a partir de cuatro píxeles internos. El derecho permite girar o abandonar la colocación de criaturas.
- Al superar 68 m de altura de la vista ortográfica se activan mallas de menor densidad y copas agrupadas. Se omiten las figuras pequeñas, los detalles de los cultivos, las sombras y la oclusión ambiental. El reloj, la navegación y el modelo siguen activos. Las ventanas de rutas se crean bajo demanda.
- A zoom 128, con la misma cámara e iluminación, la [vista lejana](pruebas/culturas/lejano.png) usó 110 llamadas y 96.632 primitivas frente a 2.309 y 1.186.841 al forzar [las mallas detalladas](pruebas/culturas/detalle.png). Son reducciones del 95,2 % y 91,9 %. Al volver a acercar se recuperó el detalle y el estado fue idéntico. [Medición de dibujo](pruebas/culturas/lod.txt).

## Resultados en Godot 4.6.3

En cinco valles de 192 m se simularon 900 años en total. Cada 20 pasos se comprobaron el censo, la residencia, los cargos, las familias, los materiales, las campañas, las tecnologías y los estados culturales. Los cinco ensayos terminaron con cero errores. Las 15 aldeas adoptaron una creencia y 13 llegaron a torres y tejas. Dos conservaron madera y paja al cierre. La disponibilidad de espacio, los recursos y el momento de la fundación influyen en los resultados.

| Semilla y registro | Años | Población final por aldea | Trueques | Guerras | Conquistas | Independencias |
|---|---:|---|---:|---:|---:|---:|
| [31415](pruebas/culturas/valle-31415.txt) | 300 | 28, 28, 6 | 29 | 12 | 6 | 7 |
| [31416](pruebas/culturas/valle-31416.txt) | 150 | 31, 32, 24 | 26 | 3 | 0 | 1 |
| [414](pruebas/culturas/valle-414.txt) | 150 | 25, 23, 24 | 12 | 3 | 0 | 1 |
| [42](pruebas/culturas/valle-42.txt) | 150 | 26, 29, 5 | 24 | 1 | 0 | 1 |
| [8765](pruebas/culturas/valle-8765.txt) | 150 | 26, 19, 19 | 22 | 3 | 2 | 2 |

- [En 384 m](pruebas/culturas/casas_384.txt), 26 llegadas a los seis fundadores dieron lugar a 34 plazas, cinco viviendas familiares y diez campos en 9.978 pasos. La [prueba de interfaz](pruebas/culturas/barrio.txt) recorrió esas viviendas y parcelas y añadió otros diez adultos con diez clics.
- [En 192 m](pruebas/culturas/multitud.txt), 50 llegadas llevaron la población a 56 personas. En el paso 14.859 quedaban 53 residentes, 54 plazas, nueve viviendas familiares y 17 campos. Las pruebas de población también colocaron 10.010 animales y restauraron el modelo. Esta cifra comprueba la admisión y el guardado en memoria. El rendimiento con esa población queda por medir.
- Sobre una partida de la fase 9 se ensayaron [15 llegadas](pruebas/culturas/casas_anterior.txt) y [26 llegadas](pruebas/culturas/casas_anteriores_26.txt). En el segundo caso se alcanzaron 44 plazas y 13 parcelas.
- [Ocho configuraciones de terreno](pruebas/culturas/geography.txt), [4.000 cambios de conectividad](pruebas/culturas/regions.txt) y [continuidad en 384 m](pruebas/culturas/continuity_lod.txt) con tres casos de 120 animales durante 1.000 pasos y uno de 2.000 durante 50 pasos.
- [Migración de fase 11](pruebas/culturas/guardado.txt) con reanudación idéntica tras 1.000 pasos y rechazo de datos inválidos. [Prueba de escena](pruebas/culturas/escena.txt) con errores de zoom y arrastre inferiores a 0,001 píxeles. [Prueba de partidas](pruebas/culturas/partidas.txt) con copias independientes, autoguardado y recuperación del respaldo por fallo de integridad. [Dos reinicios de Windows](pruebas/culturas/reinicio.txt) con guardados manual y automático idénticos.
- [Agricultura](pruebas/culturas/farm_save.txt), [oficios](pruebas/culturas/trade_rules.txt), [reinos](pruebas/culturas/realm_save.txt), [guerra](pruebas/culturas/war_save.txt), [criaturas y batalla](pruebas/culturas/criaturas.txt) y [tecnología](pruebas/culturas/tech_save.txt). El ensayo de conquista utiliza la campaña archivada de fase 10 porque al cambiar la población puede variar quién gana una guerra.

### Rendimiento del ejecutable de Windows

Se midieron 30 segundos sin límite de cuadros en una RTX 2050, con la semilla 31415, 384 m, 60 animales y seis personas. La cámara giró entre vistas cercanas y lejanas a velocidad de simulación ×4. El área interna fue de 768 × 432. La generación tardó 4,85 s.

El [registro del motor](pruebas/culturas/bench-31415.json) dio 480,6 FPS medios, p95 de 6,23 ms y p99 de 8,53 ms. Ocho de 14.419 cuadros superaron 16,67 ms y el máximo fue 27,93 ms. Es una medición breve, con una aldea inicial. Las simulaciones largas sin renderizado tuvieron pasos aislados de hasta 155 ms.

Las [muestras del sistema](pruebas/culturas/hardware-31415.csv) incluyen el arranque. El proceso utilizó un 10,2 % de CPU de media y hasta 907,8 MiB de RAM residente. La GPU alcanzó 80 % y 62 °C. El motor indicó 166,5 MiB de memoria de vídeo y el controlador registró hasta 519 MiB de uso total. La zona térmica TZ01 alcanzó 89,1 °C. Windows no identifica ese valor como temperatura directa del procesador.

## Repetir las pruebas

Con Godot 4.6.3 en el PATH, ejecutar desde la raíz. Las pruebas de escena usan los estados generados por los ensayos previos. El reinicio y la medición requieren la exportación local de Windows.

```powershell
New-Item -ItemType Directory -Path build/lab -Force
godot --headless --path . --script res://tests/culture_save.gd
godot --path . --script res://tests/culture_scene.gd
godot --headless --path . --script res://tests/population.gd -- --wide --snapshot
godot --path . --script res://tests/urban_scene.gd
godot --headless --path . --script res://tests/population.gd -- --crowd
godot --headless --path . --script res://tests/population.gd -- --previous --crowd
godot --headless --path . --script res://tests/regions.gd
godot --path . --script res://tests/world_lod.gd
.\tests\realms.ps1 -Culture -Years 150 -Size 192 -Godot (Get-Command godot).Source
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
.\tests\restart.ps1 -Culture
.\tests\medir_geografia.ps1 -Culture -Seconds 30 -Seeds @(31415)
```
