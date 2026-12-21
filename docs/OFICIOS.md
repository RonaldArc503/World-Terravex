# Oficios, enseñanza y herencia

![Los seis adultos del valle con una especialidad distinta cada uno](pruebas/oficios/oficios.png)

En la semilla 31415, Alba se dedicó a la recolección, Nilo a la construcción, Mara a la minería, Ivo al transporte, Lina a la tala y Elio a la agricultura. Es la distribución observada en el paso 6451. En las primeras pruebas nadie elegía transporte. Tras incorporar las vacantes a la decisión, las cinco semillas de control desarrollaron los seis oficios.

## Seguir un oficio

Abre el [juego para Windows](../build/CuencaDelAmbar.exe) y pulsa **O**. El resumen indica cuántos adultos ejercen cada profesión y qué herramienta le corresponde. Pulsa un nombre o usa **1–6** para ver el progreso individual. **Re Pág / Av Pág** cambia la lista y **Esc** vuelve al resumen. **L** abre la familia y **B** encuadra la aldea.

Las barras indican la experiencia acumulada en cada disciplina. El número dorado junto a una barra cuenta las herramientas que posee la persona para ese oficio. En Propiedad, **R** identifica un refugio y **V** una vivienda. Pulsa la etiqueta para centrar el edificio. Desde la ficha del inmueble puedes pulsar el nombre del titular para volver a él.

Para reproducir estas capturas, crea una partida regional con semilla 31415 y los ajustes predeterminados. Con **G** dos veces desde ×1, la primera clase se observa cerca del minuto tres y la primera herencia de un inmueble hacia los seis minutos y 22 segundos. Los tiempos cambian al intervenir en el mundo.

## Experiencia y herramientas

Cada tarea completada aumenta una habilidad. La búsqueda, los recorridos interrumpidos y las reservas fallidas no conceden experiencia. Los habitantes priorizan sus necesidades, las entregas en curso y la comida escasa antes de elegir una tarea de su especialidad. Si el oficio tiene poca demanda, colaboran con otros trabajos.

| Oficio | Práctica | Puntos | Herramienta |
|---|---|---:|---|
| Agricultura | Arar, sembrar, regar o segar | 5 | Hoz |
| Construcción | Completar una etapa de obra | 8 | Martillo |
| Tala | Cortar un árbol y recoger la madera | 6 | Hacha |
| Minería | Extraer piedra | 6 | Pico |
| Recolección | Recoger fruta | 6 | Canasto |
| Transporte | Entregar una carga o retirar materiales de una reserva | 2 o 3 | Carretilla |

La primera disciplina que alcanza 12 puntos se convierte en especialidad. El máximo es 100. Los adultos alcanzan la maestría a los 70 puntos. Un oficio nuevo puede desplazar al principal al superarlo en 24 puntos. Un especialista que todavía no ha alcanzado la maestría puede cubrir una vacante a partir de 18 puntos de práctica si otro adulto ya cubre su actividad actual.

El trabajo avanza más deprisa con la práctica. La especialidad aporta ocho puntos porcentuales adicionales y la herramienta adecuada suma doce. La bonificación máxima de trabajo es del 40 %. Dos herramientas iguales no multiplican la ventaja. El transporte especializado también aumenta la velocidad con carga.

Tras terminar la casa comunal, los especialistas pueden acudir al almacén para [fabricar una herramienta](pruebas/oficios/taller.png) con dos unidades de madera y una de piedra. Primero se intenta reutilizar una herramienta sin dueño. Se comprueban los materiales ya reservados por transportistas antes de autorizar la fabricación y de nuevo al terminarla. La aldea admite 24 herramientas duraderas. No se simula el desgaste.

[Maestría de Nilo](pruebas/oficios/maestro.png) · [Vista de la aldea](pruebas/oficios/aldea.png)

## Enseñanza en familia

![Alba y su hija junto a la vivienda durante una clase de recolección](pruebas/oficios/clase.png)

Entre los 8 y los 17 años, los hijos pueden recibir lecciones de sus padres. Ambos se desplazan hasta el hogar del menor. La lección comienza cuando han llegado los dos. Dura 24 pasos de simulación y otorga hasta seis puntos. Se respeta el conocimiento real del docente y el límite de 36 puntos por disciplina durante esta formación. Hay un intervalo de medio año entre clases. Una ruta cancelada libera a los dos participantes sin conceder puntos.

Los menores continúan sin encargos de producción. Al cumplir 18 años conservan lo aprendido y pueden especializarse por su cuenta. La ficha identifica al último familiar que enseñó a la persona y conserva la cantidad de clases.

## Sucesión de bienes

![Herencia de Elio y aviso de la hoz que pasó de Alba a Vega](pruebas/oficios/herencia.png)

Cada herramienta tiene un identificador permanente. Cada vivienda y refugio puede tener un titular. La asignación de camas favorece a la familia propietaria cuando cabe en el edificio. Los habitantes pueden alojarse en una casa diferente a la que poseen. El granero, el almacén, la casa comunal, los campos y sus recursos son colectivos.

El reparto ocurre una sola vez al fallecer el titular, después de entregar cualquier carga pendiente y antes de retirar los vínculos de pareja.

1. Se considera a la pareja y a los hijos vivos. Los descendientes de un hijo fallecido pueden representarlo. Si faltan candidatos, se considera a los padres vivos.
2. Para el inmueble cuentan la residencia, la mayoría de edad y las otras propiedades de cada candidato. Se conserva el inmueble completo, incluida su posición y su estado.
3. Para cada herramienta se prioriza a quien conoce el oficio, con preferencia por quien aún no tiene ese útil. Recibir una herramienta no transfiere automáticamente la experiencia del titular anterior.
4. Cuando no hay herederos, la herramienta vuelve al almacén público y la casa queda disponible para alojamiento comunal. Los bienes anteriores del fallecido quedan fuera de su inventario.

En la prueba, [Mara recibió la carretilla de Ivo](pruebas/oficios/herramienta.png). Tras la muerte de Alba, [Elio pasó a ser titular del refugio 1](pruebas/oficios/propiedad.png) y recibió el canasto. Vega heredó la hoz. Se verificó el acceso desde la ficha de Elio al refugio y el regreso desde el nombre del titular.

## Validación

### Cinco simulaciones de 45 años

[Registro de los cinco valles](pruebas/oficios/valles.txt). La cantidad de oficios es acumulada a lo largo de cada prueba. Una sucesión puede incluir varios bienes. En la semilla 414 no hubo fallecimientos durante este intervalo.

| Semilla | Oficios | Clases | Hijos que aprendieron | Sucesiones | Herramientas heredadas | Inmuebles heredados |
|---|---:|---:|---:|---:|---:|---:|
| 31415 | 6 | 14 | 6 | 4 | 6 | 4 |
| 31416 | 6 | 16 | 8 | 2 | 5 | 2 |
| 414 | 6 | 21 | 9 | 0 | 0 | 0 |
| 42 | 6 | 13 | 5 | 1 | 1 | 1 |
| 8765 | 6 | 19 | 8 | 2 | 2 | 2 |

### Reglas y continuidad

- [Pruebas controladas de herencia](pruebas/oficios/reglas.txt). Se verificaron la cancelación de una clase, el límite de enseñanza, las reservas de materiales, la entrega del martillo al hijo especializado, la transmisión de una vivienda en dos sucesiones y la reutilización de una herramienta sin herederos.
- [Migración y continuidad](pruebas/oficios/continuidad.txt). Una copia de la fase anterior con 15 habitantes y siete edificios recibió titulares iniciales sin crear herramientas. Se comparó el estado byte a byte al cargar y después de 180 pasos. La prueba abarca fabricación, clase en curso, sucesión y patrimonio heredado. Una segunda baja de la misma persona dejó intacto el estado. También se rechazaron un propietario inexistente, una herramienta duplicada sin coste y un nivel de conocimiento inválido.
- [Escena de Godot](pruebas/oficios/escena.txt). Tras guardar, avanzar y cargar, las imágenes [anterior](pruebas/oficios/antes.png) y [posterior](pruebas/oficios/despues.png) coincidieron en los 331 776 píxeles. El [reinicio del ejecutable](pruebas/oficios/reinicio.txt) se realizó en dos procesos y con un perfil de prueba aislado.
- Se repitieron las pruebas de [fundadores](pruebas/oficios/fundadores.txt), [balance de recursos](pruebas/oficios/balance.txt), [reanudación agrícola](pruebas/oficios/agricultura.txt) y [compatibilidad del generador clásico](pruebas/oficios/clasico.txt).



### Trescientos años simulados

La [aldea de la semilla 31415](pruebas/oficios/linajes.txt) llegó a la generación 13 con 80 nacimientos, 15 llegadas y 77 fallecimientos. Al terminar había 24 habitantes, siete parejas, siete menores y nueve parcelas. Cada 20 pasos se comprobaron, entre otros aspectos, las propiedades de los habitantes, el inventario y las actividades permitidas para los menores.

| Año | Habitantes vivos | Generación | Clases | Alumnos | Sucesiones | Traspasos de herramientas | Traspasos de inmuebles | Bienes devueltos a la aldea |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 100 | 21 | 5 | 41 | 19 | 14 | 30 | 13 | 0 |
| 200 | 24 | 9 | 87 | 39 | 40 | 79 | 20 | 24 |
| 300 | 24 | 13 | 160 | 66 | 76 | 128 | 24 | 30 |

Las clases, alumnos, sucesiones, traspasos y devoluciones se acumulan desde la fundación. Una misma herramienta puede pasar por varias generaciones. Al acabar había 24 herramientas en total.

### Rendimiento en Windows

El [ejecutable de Windows](../build/CuencaDelAmbar.exe) se midió en una NVIDIA GeForce RTX 2050, con resolución interna de 768 × 432, cámara en movimiento y el panel de oficios abierto. Se avanzaron 17 700 pasos antes del calentamiento y se midieron 18 segundos a velocidad ×4 sin límite de fotogramas. Al terminar había 21 personas, 60 animales, 16 herramientas y ocho edificios.

El [registro de Godot](pruebas/oficios/bench-31415.json) muestra 9 557 fotogramas, una media de 530,9 FPS, un percentil 95 de 2,79 ms y un máximo de 13,81 ms. Ningún fotograma superó los 16,67 ms. El motor informó de 92,65 MiB de memoria de vídeo. La medición cubre una sola aldea con un máximo de 24 habitantes en esta fase. La [prueba posterior de tres aldeas](ALDEAS.md) registra el desempeño de varias comunidades simultáneas.

Las [muestras del sistema](pruebas/oficios/hardware-31415.csv) incluyen el arranque y el avance inicial. La memoria y el uso de GPU de esta tabla corresponden a toda la tarjeta.

| Indicador | Media | Máximo |
|---|---:|---:|
| CPU del juego sobre el total del equipo | 9,37 % | 11,53 % |
| RAM del proceso | 520,37 MiB | 563,00 MiB |
| Utilización de GPU | 44,43 % | 91 % |
| VRAM ocupada en la tarjeta | 422,51 MiB | 479 MiB |
| Temperatura de GPU | 55,84 °C | 62 °C |
| Zona térmica de Windows TZ01 | 80,88 °C | 82,10 °C |

Windows expuso la zona térmica TZ01. No se obtuvo una lectura específica del procesador.

### Repetir las pruebas

Ejecuta estos comandos en PowerShell desde la raíz del proyecto, con Godot 4.6.3 disponible como `godot`. La prueba visual crea la partida aislada que utiliza la prueba de reinicio. Las dos últimas órdenes necesitan el ejecutable exportado y la medición de GPU utiliza `nvidia-smi`. Las capturas y las mediciones se vuelven a escribir en `docs/pruebas/oficios`.

```powershell
godot --headless --path . --script res://tests/trade_rules.gd
godot --headless --path . --script res://tests/trade_save.gd
godot --headless --path . --script res://tests/demography.gd -- --many --years=45
godot --headless --path . --script res://tests/demography.gd -- --years=300
godot --path . --script res://tests/trade_scene.gd
.\tests\restart.ps1 -Trades
.\tests\medir_geografia.ps1 -Trades -Seconds 18 -Seeds @(31415)
```
