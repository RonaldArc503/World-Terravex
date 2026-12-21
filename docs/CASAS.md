# Fase 16.4.5 · Fase C

## Ver la guerra civil

Abre **Reinos → Ejemplo de guerra civil**. El valle empieza en pausa, justo después del alzamiento de Ámbar y Olmeda. La casa Ribera sigue al servicio de Sauceda. El escenario prepara la escasez y el descontento iniciales. La simulación decide quién combate, qué barrios se pierden y quién acaba gobernando.

1. Desde la [vista mundial](pruebas/casas/coronas.png), pulsa el nombre de Sauceda. También puedes usar **Reinos → Casas y población**. Los 68 habitantes del reino incluyen a los 39 de la sede y los 29 de Ribera. Entre ambos reúnen 50 civiles y 18 soldados.
2. Acércate hasta ver [las casas](pruebas/casas/casas.png). Pulsa Ribera y selecciona la fila de Sauceda para pasar de la [casa vasalla](pruebas/casas/censo.png) a la [corona](pruebas/casas/corte.png). El panel distingue al señor inmediato del soberano, muestra las tropas y permite visitar la aldea.
3. Reanuda la partida. En el [asedio de Ribera](pruebas/casas/asedio.png), Ámbar controla el 21 % y la barra muestra la dirección del avance. Si los defensores recuperan terreno, el porcentaje baja hasta que desaparece la ocupación.
4. Usa **Reinos → Guerras** para seguir los frentes y **Reinos → Diplomacia** para comprobar las alianzas. Puedes guardar el ejemplo como partida independiente.

![Ámbar invade Ribera](pruebas/casas/asedio.png)

## Cómo se reparten la población y el poder

Una casa conserva su sede, sus ciudadanos, líder, color, cultura, almacenes y soldados. Si cae una capital, las casas que le juraron lealtad mantienen ese vínculo bajo la nueva corona. Si una rama se separa, se lleva a sus subordinadas. La crónica registra los cambios de gobierno, conquistas, pactos, alzamientos y bajas.

Cada habitante vivo tiene una única aldea de origen o residencia. Un soldado desplegado cuenta en su propia casa aunque defienda otra. Cada casa suma su población local y la de sus ramas. Para calcular el total del mundo se suman solo los soberanos. Una baja sale del censo al perder el último punto de salud, incluso si su cuerpo sigue en el campo de batalla.

- **Capacidad militar** suma soldados con al menos 55 de salud, incluidos los ya desplegados, cuando toda la cadena de vasallaje acepta la leva. Los efectivos listos para salir se comprueban aparte, según sus tareas, víveres y reservas.
- **Lealtad** usa la escala de 0 a 100. Una conquista empieza en 42 y una rebelión sofocada en 46. Cada año influyen la escasez, la prosperidad, las pérdidas, el tiempo de ocupación, la protección recibida, la cultura, la fe, los vínculos y ambiciones de los líderes y la fuerza de la corona.
- **Leva y rebelión**. Por debajo de 40, la casa puede seguir defendiendo su sede aunque rechace la leva. Con 22 o menos y sin tregua, puede alzarse si hay dirección, fuerzas y condiciones favorables. La tregua tras la conquista dura tres años. Varias casas pueden unirse, aceptar ayuda exterior, someterse, independizarse o tomar la capital.
- **Censo y guardado**. Las altas, muertes, migraciones y cambios militares invalidan el recuento local afectado. Los cambios políticos y de lealtad actualizan los agregados. Las partidas anteriores conservan los vínculos directos y usan la autonomía ya guardada para calcular la lealtad. Se validan los juramentos indirectos, los bandos y los refuerzos al cargar.

## Leer el mapa

| Encuadre | Información |
| --- | --- |
| [Mundo](pruebas/casas/coronas.png) | Soberanos, población total y color de cada corona. Una casa sublevada aparece como reino rebelde mientras disputa su independencia. |
| [Casas](pruebas/casas/casas.png) | Corona y casas con el total de cada rama. **Mostrar territorios** y **Mostrar fronteras** permiten distinguir las divisiones internas. |
| [Aldea o ciudad](pruebas/casas/aldea.png) | Población local, estado del conflicto, invasor y porcentaje de conquista. Una ciudad tiene al menos 50 residentes locales. |
| [Local](pruebas/casas/local.png) | Rótulo compacto con nombre y habitantes. |

Los rótulos cambian por franjas de zoom, con un margen al volver sobre cada umbral y un fundido breve. Se separan para evitar cruces. **Mostrar alianzas** tiene prioridad sobre los matices de cada casa mientras esté activado. Las rutas conservan su control independiente.

## Combate y contraofensivas

El mando considera las fuerzas disponibles, los defensores, la distancia por carretera, los puestos fronterizos, las fortificaciones, la comida y las guerras simultáneas. Las casas coordinan el objetivo y marchan desde sus propias sedes. Primero atienden una defensa urgente. Para nuevas ofensivas reservan como mínimo un soldado y aproximadamente el 21 % del ejército local, con reservas adicionales si hay varios enemigos. Un destacamento de dos aún es posible en una aldea pequeña.

La ración inicial se descuenta al reunir la columna. En batalla, las bajas, heridas y desventajas numéricas por sí solas no cancelan la ofensiva. Los soldados mantienen el contacto con un rival que se aleja hasta 29 unidades de distancia, frente a 21 para iniciar una persecución. Si se bloquean, vuelven a evaluar los objetivos y los puestos del frente. Los civiles conservan sus refugios, evacuación y defensa con piedras.

Al expulsar a los invasores, los supervivientes recuperan los barrios y se reagrupan. El mando espera al menos 45 pasos y revisa sus opciones cada 90. Si faltan efectivos puede volver a reclutar y evaluar la contraofensiva mientras dure la guerra. Los tratados, las rendiciones y los cambios de bando cancelan las hostilidades correspondientes. Las partidas antiguas con un duelo ya iniciado en el formato histórico completan ese encuentro con su plazo original.

## Pruebas en Godot 4.6.3 y Windows

| Escenario | Resultado observado |
| --- | --- |
| [Incursión y persecución](pruebas/casas/pursuit.txt) | La pareja invasora combatió hasta caer. Tras una segunda oleada, Olmeda envió cinco soldados a Ámbar, con reserva y víveres contabilizados. La paz canceló los ataques y los proyectiles. |
| [Guerra estratégica](pruebas/casas/strategic_war.txt) y [barrios](pruebas/casas/invasion.txt) | Tres casas coordinaron el ataque y Olmeda conquistó Sauceda al 100 %. En la prueba de recuperación el control bajó de 55 a 30 y a 0. Se compararon otros 640 pasos tras restaurar cada fase del combate. |
| [Casas y pactos](pruebas/casas/houses.txt) | Se comprobaron dos niveles de vasallaje, leva, negativa, defensa de la capital, dos rebeldes en el mismo conflicto, guerra externa y alianza extranjera. A partir de copias del estado se ensayaron la independencia, la rendición y el cambio de dinastía. |
| [Diez años del mundo](pruebas/casas/house_continuity.txt) | 3.600 pasos, 23 comparaciones contra los registros de ciudadanos y soldados y seis restauraciones idénticas byte a byte. |
| [Mapa](pruebas/casas/mapa.txt) y [Atlas](pruebas/casas/atlas.txt) | Cuatro franjas de zoom, selección desde el mapa y el menú, censo, ejemplo y asedio. Se comprobó la repetición de imagen, las nueve capas y la identidad de la captura repartida. |
| [Movimiento](pruebas/casas/field_motion.txt), [ejército](pruebas/casas/army.txt) y [civiles](pruebas/casas/civilians.txt) | 13.720 movimientos con un máximo de 0,581 m por paso y 224 ataques. También se comprobaron instrucción, ascensos, refugios, defensa con piedras y regreso. |
| [Velocidades](pruebas/casas/strategy_speed.txt) y [batalla masiva](pruebas/casas/legion.txt) | Mismo estado a los 180 pasos de ×1 a ×5. Con 1.000 refuerzos y 214 heridos, los estados tras 80 pasos en primer y segundo plano fueron idénticos. |
| [Diplomacia](pruebas/casas/diplomacy.txt), [guardado regional](pruebas/casas/realm_save.txt) y [reinicio](pruebas/casas/reinicio.txt) | Comprobaciones de tratados, relaciones y validación de datos. Dos procesos independientes abrieron la guerra civil en un perfil temporal de Windows. |

## Rendimiento

Windows x64, Godot Forward+, Intel Core i5-12450H y NVIDIA GeForce RTX 2050. Se solicitaron ocho segundos a ×5 por ejecución con ventana de 1536 × 864 y área lógica de 768 × 432. La prueba de [dos frentes](pruebas/casas/dos-frentes.json) alcanzó 24 combatientes y registró 1.083 fotogramas en 8,02 s, **135 FPS** de media y 16,03 ms en el percentil 95.

La carga de 1.000 refuerzos alcanzó 1.028 combatientes. Estos fueron todos los ensayos del ejecutable en ambas versiones. Cada enlace lleva al informe del motor.

| Versión y ensayo | FPS medios | Tiempo por fotograma p95 | Pasos por segundo | Mínimo de refuerzos vivos |
| --- | ---: | ---: | ---: | ---: |
| [16.4.4 · 1](pruebas/casas/anterior.json) | 4,26 | 208,23 ms | 23,18 | 855 |
| [16.4.4 · 2](pruebas/casas/anterior-repeticion.json) | 10,56 | 132,47 ms | 30,62 | 687 |
| [16.4.4 · 3](pruebas/casas/anterior-3.json) | 7,85 | 179,53 ms | 22,74 | 765 |
| [16.4.5 · 1](pruebas/casas/masivo.json) | 14,48 | 90,82 ms | 42,61 | 364 |
| [16.4.5 · 2](pruebas/casas/masivo-repeticion.json) | 8,89 | 161,07 ms | 25,74 | 582 |
| [16.4.5 · 3](pruebas/casas/masivo-3.json) | 7,27 | 196,40 ms | 20,89 | 690 |

La mediana de FPS pasó de 7,85 a 8,89. Quedan tirones en este extremo y la simulación no sostuvo los 50 pasos/s de ×5. El primer ensayo de 16.4.4 incluyó un fotograma de 4,84 s y duró 10,10 s. La variación entre ensayos y las distintas bajas impiden atribuir la diferencia solo al cambio de código. El motor conserva el detalle gráfico y el número de habitantes.

La [telemetría](pruebas/casas/telemetria.csv) incluye preparación, pruebas simultáneas, periodos de reposo y reinicios. La GPU se midió para todo el equipo. Durante los cuatro ensayos gráficos de 16.4.5, incluida la carga, se observaron máximos de 25,88 % de CPU del proceso, 950 MiB de RAM, 99 % de uso de GPU, 715 MiB de memoria gráfica y 47 °C. La GPU llegó a 53 °C en toda la sesión. El monitor de procesos excluye el ejecutable de referencia con sufijo de versión. Una muestra negativa de CPU al cambiar procesos se descarta del análisis.

## Reproducir las pruebas

Desde la raíz del proyecto con Godot 4.6.3, ejecuta primero las pruebas de lógica. La primera genera la partida temporal que usa la prueba gráfica. Esta última vuelve a generar las capturas de la carpeta de pruebas.

```powershell
godot --headless --path . --script res://tests/houses.gd
godot --headless --path . --script res://tests/pursuit.gd
godot --headless --path . --script res://tests/house_continuity.gd
godot --headless --path . --script res://tests/strategic_war.gd
godot --headless --path . --script res://tests/legion.gd
godot --path . --resolution 1280x720 --script res://tests/houses_scene.gd
godot --path . --resolution 1280x720 --script res://tests/performance.gd -- --fixture=res://examples/estrategia.sav
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
.\tests\restart.ps1 -Strategy
.\build\CuencaDelAmbar.exe --resolution 1536x864 -- --benchmark=8 --benchmark-strategy=5
.\build\CuencaDelAmbar.exe --resolution 1536x864 -- --benchmark=8 --benchmark-legion=1000
```

La prueba de reinicio selecciona el guardado de estrategia más reciente en `build/lab`. Ejecútala después de la escena de casas para usar la guerra civil. La prueba masiva usa una copia del ejemplo de dos frentes, añade 500 residentes armados por bando y prolonga la primera ronda de suministros. Las bajas son reales, por lo que el número de combatientes cambia durante el ensayo.
