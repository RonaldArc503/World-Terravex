# Territorio y fauna · Generador regional

Esta fase se sitúa entre el primer asentamiento con persistencia y las fases de construcción avanzada, agricultura, familias y reinos. El objetivo es que la expansión disponga de suelo continuo, agua y recursos accesibles.

![Pradera con tres lagos aislados](pruebas/semillas/semillas-lagos.png)

## Para explorar

1. Pulsa **F9 → Nueva partida** y elige un nombre y una semilla. Los mundos anteriores se cargan con su generador original para mantener las casas, los árboles, las rutas y las reservas en su sitio.
2. Pulsa **Al azar** o escribe una semilla. Los parámetros modificados a mano se conservan al cambiar de semilla. **Restablecer valores** recupera la propuesta de esa semilla. Para obtener una llanura completamente plana, baja a cero las ondulaciones, colinas y montañas. Con **Ríos = 0**, puedes elegir entre tierra firme y lagos aislados.
3. Abre el **atlas con M**. La rueda, los botones y las teclas **1–8** cambian de capa. La casa marca el asentamiento y el círculo blanco la cámara. Pasa el cursor por el mapa para consultar bioma, coordenadas, altura, fertilidad y pendiente. Un clic en el terreno lleva la cámara al lugar. El atlas pausa la simulación.
4. Usa **F2** para ver la población viva y el número de capturas. Selecciona un animal o pulsa **Tab** para seguirlo. Al observar un cazador en plena persecución podrás ver la ruta y la presa marcada.

[Crear partida](pruebas/semillas/semillas-formulario.png) · [Pradera](pruebas/geografia/31415-pradera.png) · [Campamento](pruebas/geografia/31415-campamento.png) · [Sierra](pruebas/geografia/31415-sierra.png) · [Cascada](pruebas/geografia/31416-cascada.png) · [Dos ríos](pruebas/geografia/414-valle.png) · [Ciervo](pruebas/geografia/ciervo.png)

## Parámetros de las partidas nuevas

| Ajuste | Intervalo en F9 | Inicial | Parámetro de arranque |
|---|---|---|---|
| Semilla | Entero de 32 bits con signo | Aleatoria | `--seed` |
| Lado del mundo | 144–384 en pasos de 48 | 384 | `--size` |
| Ríos / lagos | 0–3 / 0–3 | 0–3 / 0–2 según semilla | `--rivers`, `--lakes` |
| Animales | 12–120 | 60 | `--fauna` |
| Llanuras / ondulaciones | 10–100 / 0–80 | 85–100 / 0–15 | `--plains`, `--rolling` |
| Colinas / montañas | 0–80 / 0–60 | 0 / 0 | `--hills`, `--mountains` |
| Bosque | 30–150 % | 100 % | `--trees` |
| Afloramientos de piedra | 50–180 % | 100 % | `--resources` |
| Fertilidad | 50–150 % | 100 % | `--fertility` |

Los cuatro valores de relieve son pesos relativos. El generador los modula con la semilla y los normaliza. La vista previa muestra las proporciones previstas. El 100 % de bosque corresponde a la nueva densidad, ya reducida. El borde visual reserva ocho metros por lado fuera del terreno de simulación. La opción de diagnóstico `--count` sigue permitiendo ensayos de fauna más numerosos.

```powershell
.\build\CuencaDelAmbar.exe -- --seed=414 --size=240 --rivers=2 --lakes=2 --mountains=15 --trees=90 --fauna=48
```

## Llanuras y lagos independientes

[Formulario](pruebas/semillas/semillas-formulario.png) · [Mapa seco](pruebas/semillas/semillas-seco.png) · [Orilla de un lago](pruebas/semillas/semillas-orilla.png)

El perfil de cada semilla propone cero ríos el 35 % de las veces, uno el 45 %, dos el 15 % y tres el 5 %. El relieve empieza sin colinas ni montañas. Se puede ajustar a mano. Con los mismos parámetros y la misma semilla, el terreno es reproducible. La marca opcional `layout` distingue los cauces nuevos de los guardados anteriores.

Sin cauces, la malla de tierra es continua y los lagos se excavan en el terreno. La distancia a sus orillas controla la navegación terrestre, los hábitats y la humedad. Los poblados de interior se abastecen de manantiales. Los puertos, los puentes fluviales y las rutas de barcos requieren un río.

La [prueba geográfica](pruebas/semillas/semillas1.txt) evaluó 1.024 propuestas y generó seis mapas completos. En los seis se comprobó que la elevación, la distancia al agua y la geografía coincidían al recargar. También se cargó un mundo anterior.

Dos arranques de prueba del ejecutable de Windows sin semilla explícita produjeron [130390365](pruebas/semillas/arranque-semillas1.png) y [90249973](pruebas/semillas/arranque-semillas2.png). La [medición de diez segundos](pruebas/semillas/prueba-semillas.json) con un lago y cero ríos, en 384 × 384 con 60 animales y sin humanos, registró 390,11 FPS de media a 768 × 432 internos en una RTX 2050. Esta prueba mide una escena sin ciudades. El [muestreo de recursos](pruebas/semillas/mon-semillas.csv) registró 62,56 s acumulados de CPU incluyendo la generación, hasta 1.189 MiB de RAM del proceso, 84 % de uso de GPU, 1.064 MiB de VRAM total y 62 °C.

## Generación y simulación

![Atlas de la semilla 414 con dos ríos](pruebas/geografia/atlas-2.png)

- **Relieve.** Una máscara de regiones de baja frecuencia, modificada por la distancia al cauce, el valle abierto y los pasos rocosos, se divide por percentiles de la tierra emergida. El detalle de altura se activa por tipo de terreno. Los fondos planos y las coronas de meseta pueden tener una altura constante. Las texturas de césped y las sombras siguen dando variación visual.
- **Agua.** Cada cauce usa perfiles de centro, márgenes, altura y profundidad. Las zonas altas pueden generar pasos estrechos y saltos. Los tramos bajos pueden ensancharse en lagos fluviales con una zona central a nivel y corriente más lenta. Los ríos atraviesan franjas independientes. Quedan pendientes las confluencias y la erosión hidráulica.
- **Clima y vegetación.** La humedad, la temperatura, la fertilidad, la pendiente y la geografía modifican los hábitats. El mapa forestal asigna distintas probabilidades de germinación y limita la expansión espontánea en los claros. El observador puede seguir plantando manualmente. La capa de bosque muestra la densidad potencial. La de recursos consulta los depósitos, la madera y la fruta disponible de la simulación.
- **Asentamiento.** Los fundadores puntúan superficie llana y libre, suelo fértil, proximidad del agua y provisiones. Se comprueban el acceso por caminos reales, los recursos alcanzables, las dos puertas y la conexión entre parcelas después de bloquear las huellas de ambas casas.
- **Fauna.** Cada especie utiliza hábitats de aparición preferentes. Los zorros cazan conejos. Los lobos también pueden perseguir ciervos, cabras y jabalíes. Las presas intentan escapar. La captura exige contacto, libera la fruta y el tramo ocupado y retira al animal. Tras 47–92 segundos de simulación puede inmigrar otro de la misma especie en una celda adecuada de la misma ribera. Es una reposición limitada, sin genealogía ni reproducción animal.
- **Guardado.** Se conservan versión de generación, parámetros, especies y acciones parciales, incluidas persecuciones y retornos pendientes. El atlas construye las texturas bajo demanda y las libera al cerrarse.

[Elevación](pruebas/geografia/atlas-1.png) · [Fertilidad](pruebas/geografia/atlas-5.png) · [Bosque](pruebas/geografia/atlas-6.png) · [Recursos](pruebas/geografia/atlas-8.png)

## Resultados con valores iniciales

| Semilla | Llanura / suave / colina / montaña (%) | Plano estricto | Mayor cuadrado libre | Árboles antes → ahora | Reducción | Cobertura estimada |
|---|---|---:|---:|---:|---:|---:|
| 31415 | 45,5 / 26,9 / 18,4 / 9,2 | 36,2 % | 46 × 46 | 6.254 → 4.328 | 30,8 % | 46,5 % |
| 31416 | 45,6 / 22,4 / 20,8 / 11,2 | 35,8 % | 39 × 39 | 6.020 → 4.357 | 27,6 % | 47,1 % |
| 414 | 45,5 / 26,8 / 18,4 / 9,2 | 38,2 % | 46 × 46 | 6.010 → 4.351 | 27,6 % | 49,1 % |
| 8765 | 46,8 / 22,2 / 19,7 / 11,3 | 35,9 % | 39 × 39 | 6.178 → 4.324 | 30,0 % | 46,3 % |
| 42 | 45,6 / 22,4 / 20,8 / 11,1 | 34,2 % | 40 × 40 | 6.199 → 4.225 | 31,8 % | 47,5 % |

Las regiones incluyen transiciones y orillas. La prueba de suelo estrictamente plano descarta los primeros 2,8 m junto al agua y exige una diferencia máxima de altura de 0,00001 m frente a las celdas vecinas. El cuadrado libre también excluye troncos, rocas, parcelas ocupadas y puntos intransitables. No precisa talar ni nivelar. La cobertura es una aproximación en planta con discos basados en el ancho de cada copa y unión de celdas para evitar contar solapamientos dos veces.

La [prueba geográfica](pruebas/geografia/geografia.txt) también cubrió configuraciones pequeñas y grandes, tres ríos con tres lagos y un mundo sin colinas ni montañas. En este último hubo cero cascadas. Se verificó el descenso o nivel constante de cada perfil y el desnivel de cada salto.

- [25 semillas](pruebas/geografia/parcelas.txt) encontraron parcelas, acceso al agua y posición inicial para seis fundadores. En las [tres simulaciones completas](pruebas/geografia/aldeas.txt) terminaron los dos refugios. Al retirar la piedra, las obras se detuvieron.
- [Fauna](pruebas/geografia/fauna.txt) registró 33 capturas en tres ejecuciones de 155 segundos simulados. Se revisaron las reservas del terreno y la reproducción del estado 200 pasos después de guardar durante una persecución. [Ecología](pruebas/geografia/ecologia.txt) comprobó crecimiento, tala, cosecha, consumo y navegación.
- [Continuidad](pruebas/geografia/continuidad.txt) obtuvo igualdad de datos después de 1.000 pasos en tres mundos y 50 pasos con 2.000 animales. Un [estado de la versión anterior](pruebas/geografia/v1_original.txt) produjo [la misma firma](pruebas/geografia/v1_lectura.txt) 300 pasos después de restaurarlo.
- [Sesión gráfica](pruebas/geografia/sesion.txt) comprobó los controles de generación, las ocho capas, la navegación por clic y la reanudación de una partida de 240 × 240. La comparación visual del punto manual en pausa dio cero píxeles diferentes entre [antes](pruebas/geografia/antes.png) y [después](pruebas/geografia/despues.png).

## Rendimiento del ejecutable

Godot 4.6.3, Forward+, NVIDIA GeForce RTX 2050, resolución interna 768 × 432, seis personas y 60 animales. Cada prueba mueve la cámara y cambia el zoom durante 18 segundos medidos tras dos de calentamiento. El perfil de medición desactiva el límite de FPS y la sincronización vertical. El juego normal conserva el límite de 60 FPS.

| Semilla | Lado | FPS medios sin límite | p99 / máximo (ms) | CPU media del proceso | RAM máxima (MiB) | GPU media | VRAM motor / total pico (MiB) | GPU / TZ01 máximas |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| [31415](pruebas/geografia/bench-31415.json) | 192 | 657,23 | 2,93 / 11,77 | 12,14 % | 725,5 | 73,57 % | 76,85 / 647 | 63 / 75,1 °C |
| [31416](pruebas/geografia/bench-31416.json) | 192 | 682,77 | 2,56 / 10,51 | 9,94 % | 541,9 | 80,19 % | 77,06 / 494 | 66 / 76,1 °C |
| [414](pruebas/geografia/bench-414.json) | 240 | 620,03 | 3,33 / 14,06 | 10,57 % | 578,4 | 76,00 % | 94,87 / 521 | 67 / 82,1 °C |

Ninguno de los 35.284 cuadros medidos superó los 16,67 ms. La prueba de 414 utilizó dos ríos, dos lagos y peso de montaña 15. Las muestras de hardware abarcan el proceso completo, incluida la carga. La VRAM del motor es una lectura al finalizar. La VRAM total y la utilización de GPU incluyen otras aplicaciones. TZ01 es la zona térmica que publica Windows. Su relación con el procesador no está confirmada. Las pruebas son cortas y excluyen el guardado automático. La validación térmica prolongada sigue pendiente.

[Mediciones](pruebas/geografia/rendimiento.txt) · [Hardware 31415](pruebas/geografia/hardware-31415.csv) · [Hardware 31416](pruebas/geografia/hardware-31416.csv) · [Hardware 414](pruebas/geografia/hardware-414.csv)

## Repetir la validación

Desde la raíz del proyecto, con Godot 4.6.3 en el PATH y el ejecutable recién exportado para Windows, usa PowerShell.

```powershell
foreach ($test in 'geography','plots','founders','wildlife','ecology','continuity','legacy','check') {
    godot --headless --path . --script "res://tests/$test.gd"
}
godot --path . --script res://tests/save_session.gd
godot --path . --script res://tests/valleys.gd -- --seed=31415
.\tests\medir_geografia.ps1 -Seconds 18
```
