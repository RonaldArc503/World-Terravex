# Fase 16.3 · Rendimiento en valles habitados

## Qué cambia al jugar

La cámara deja de actualizar las figuras que quedan fuera de la vista. Al regresar, los aldeanos muestran la tarea, la orientación y el equipo actuales. Se mantiene un margen de seis metros para las sombras y los desplazamientos de quienes comparten una celda. Los pasajeros y los combatientes activos usan las posiciones de su barco o su formación. Al pasar de la panorámica al detalle, se preparan las mallas de los edificios y cultivos que cambiaron. La resolución, las sombras, la oclusión ambiental y los umbrales de detalle siguen siendo los de la fase 16.2. No se añadió un límite de población.

**Atlas** conserva sus nueve capas mientras siga abierto el mismo mundo. La primera visita a una capa muestra su progreso. Cada fotograma se destinan unos 4 ms a dibujar bloques de 16 × 16 celdas. Puedes salir o cambiar de capa en cualquier momento. Una capa incompleta conserva sus cambios pendientes. El mundo y el reloj de autoguardado permanecen detenidos hasta salir del Atlas.

El **autoguardado** se activa cada minuto de juego activo. El bosque se copia en lotes de unos 1,8 ms y la simulación puede seguir avanzando. El instante guardado sigue siendo el de activación. [Detalles de persistencia](PARTIDAS.md). Al cargar el mismo valle, el juego reutiliza el relieve si coinciden generador, semilla y ajustes. La pantalla de carga indica la etapa en curso. La reconstrucción del modelo y la escena sigue siendo síncrona.

[Carga del bosque](pruebas/rendimiento/carga.png) · [Progreso de la capa](pruebas/rendimiento/preparando.png) · [Atlas terminado](pruebas/rendimiento/atlas.png)

## Mediciones en Windows

Se compararon dos exportaciones de lanzamiento con temporizadores, la revisión `3f2d079` y esta fase. Se usaron Godot 4.6.3, Vulkan Forward+, una RTX 2050 de 4 GiB, un i5-12450H y 32 GiB de RAM. La ventana medía 1536 × 864 y el lienzo interno 768 × 432. La sincronización vertical y el máximo de 60 FPS estaban activos. Cada serie empezó en un proceso independiente con dos segundos de calentamiento en pausa.

Se trabajó sobre una copia local de la semilla 31419, paso 113774, con 487 personas en siete aldeas, 24 animales, 15.956 árboles y un valle de 384 m de lado. La copia permanece fuera del repositorio. La partida avanzó desde la auditoría original, así que se volvió a medir la fase anterior. La vista cercana está centrada en la aldea de 227 habitantes con zoom 39,28. La panorámica reproduce el zoom 240 del guardado.

| Escenario | Fase | FPS | p95 ms | p99 ms | Máximo ms | >33,33 ms | Pasos |
|---|---|---:|---:|---:|---:|---:|---:|
| Aldea ×4 · 22 s | 16.2 | 37,7 | 42,04 | 53,90 | 72,94 | 128 / 830 | 880 |
| Aldea ×4 · 22 s | 16.3 | 59,9 | 18,07 | 21,86 | 33,70 | 1 / 1319 | 881 |
| Aldea ×5 · 18 s | 16.2 | 33,3 | 44,49 | 52,77 | 81,06 | 181 / 600 | 900 |
| Aldea ×5 · 18 s | 16.3 | 59,9 | 17,95 | 21,42 | 32,83 | 0 / 1078 | 901 |
| Panorámica ×4 · 66 s | 16.2 | 59,7 | 20,53 | 26,86 | 60,88 | 11 / 3942 | 2641 |
| Panorámica ×4 · 66 s | 16.3 | 60,0 | 16,68 | 16,80 | 29,14 | 0 / 3961 | 2641 |
| Panorámica ×5 · 18 s | 16.2 | 59,6 | 19,88 | 28,21 | 45,21 | 5 / 1074 | 902 |
| Panorámica ×5 · 18 s | 16.3 | 60,0 | 16,68 | 17,03 | 28,38 | 0 / 1081 | 901 |
| Atlas en pausa · 9 s | 16.2 | 57,2 | 16,70 | 50,04 | 166,12 | 6 / 515 | 0 |
| Atlas en pausa · 9 s | 16.3 | 60,0 | 16,69 | 16,73 | 16,85 | 0 / 541 | 0 |
| Zoom y giro ×4 · 12 s | 16.3 | 60,0 | 16,68 | 17,09 | 32,34 | 0 / 721 | 481 |

Los tiempos son intervalos entre comienzos de fotograma, incluidas las esperas. El p99 indica el tiempo dentro del que se completó el 99 % de los fotogramas. Las comparaciones usan una ejecución por escenario y versión. La carga del equipo, los acontecimientos del mundo y la posición de la cámara pueden cambiar los resultados. El objetivo de 60 FPS equivale a 16,67 ms por fotograma.

En la vista cercana a ×5 se completaron 900 pasos en la 16.2 y 901 en la 16.3 y en la sesión de 66 s a ×4 se completaron 2.641. La cola terminó en cero en todas las series. La prueba de zoom cruzó siete veces el umbral de detalle mientras giraba la cámara. El peor fotograma de ese recorrido fue de 32,34 ms.

En la panorámica a ×4, el inicio del autoguardado pasó de 58,84 a 15,40 ms de trabajo del hilo principal. El fotograma correspondiente pasó de 60,88 a 17,18 ms. La preparación y la escritura terminaron unos 0,42 s después. El Atlas en pausa alternó geografía, territorios y recursos, cerró y repitió la secuencia. El máximo medido de 16,85 ms por fotograma incluye la preparación gradual. La primera capa requiere varios fotogramas para completarse.

[Mediciones por serie](pruebas/rendimiento/metricas.csv) · [Fotogramas del guardado con más de 0,15 ms de trabajo](pruebas/rendimiento/guardado.csv) · [Uso del equipo y temperaturas](pruebas/rendimiento/hardware.csv). Los identificadores que empiezan por `antes` corresponden a la 16.2. Las series `fase` se midieron durante la integración, repitiendo el escenario afectado tras ajustar la captura, el zoom y las aldeas cercanas.

En la panorámica de 66 s, el uso medio de CPU del proceso bajó del 5,95 al 4,88 % y la memoria residente media de 961 a 859 MiB. El uso medio de la GPU subió del 28 al 35 %. La VRAM media del equipo pasó de 887 a 770 MiB. La GPU alcanzó 49 °C y la zona térmica ACPI TZ01 llegó a 67,1 °C en la 16.3. Esa lectura no mide directamente la temperatura de los núcleos de CPU. El muestreo incluye la carga del proceso y otras aplicaciones pueden afectar las cifras de la GPU.

Estas pruebas no garantizan 60 FPS con cualquier población. Las operaciones de carga, los cambios grandes en la simulación y la espera de un guardado al salir todavía pueden causar pausas.

## Cómo se reparte el trabajo

- Las aldeas comparten las búsquedas locales sin resultado según origen, recurso y presupuesto. Cada consulta vuelve a comprobar el crecimiento, las reservas de fruta y los recursos reclamados. Si aparece una opción se repite la búsqueda con la puntuación original. Los cambios de obstáculos y los puentes invalidan las zonas afectadas. La caché admite 128 recorridos y se descarta al cargar.
- La simulación conserva los grupos de 20 ms simulados y su orden. Tras 8,5 ms de trabajo puede posponer el siguiente grupo de aldeas al fotograma siguiente. Con más de 200 ms pendientes de simulación fuerza la recuperación. **F3** indica el coste acumulado de los grupos del fotograma y la cola de tiempo simulado.
- Se sube la textura común de caminos una vez por fotograma con cambios. Las semillas de altura constante evitan actualizaciones de malla. Si solo cambia la fruta de un árbol adulto se actualizan sus datos de instancia. Las copas lejanas y la textura de contacto conservan la geometría anterior.
- El Atlas usa avisos propios para los recursos y el dominio territorial. Al cambiar una frontera incluye una celda adicional en torno al bloque para que el contorno del vecino también se actualice.

## Comprobaciones

- [1.000 llegadas](pruebas/rendimiento/performance_rules.txt) en un valle independiente. Se comprobó la recuperación de todas las identidades y el estado completo. Este ensayo de integridad no mide la fluidez con 1.000 personas. La misma prueba revisa reservas liberadas, madurez de la madera, bloqueos y sustitución de una planta durante una captura.
- [Reinicio de Windows](pruebas/rendimiento/reinicio.txt) en dos procesos con perfil aislado, [partida del generador original](pruebas/rendimiento/legacy.txt), [controles](pruebas/rendimiento/check.txt) y [comparación del ejemplo de batalla](pruebas/rendimiento/demo.txt).
- [Ocho imágenes del combate](pruebas/rendimiento/combate.csv) idénticas a las de la fase 16.2, incluidas las de [impacto](pruebas/ejercito/impacto.png) y [vuelo](pruebas/ejercito/vuelo.png).

- [Referencia 16.2](pruebas/rendimiento/referencia.txt) y [resultado 16.3](pruebas/rendimiento/comparacion.txt). Se compararon las huellas SHA-256 de tres vistas, las nueve texturas del Atlas y seis estados completos del mundo, cada 200 pasos hasta 1.200. Se comprobaron las capas dinámicas al final contra un cálculo completo y contra la fase anterior.
- [Guardado y recuperación](pruebas/rendimiento/save_session.txt), [campañas](pruebas/rendimiento/army.txt), [escena de combate](pruebas/rendimiento/escena.txt) y [territorios](pruebas/rendimiento/territories.txt).
- En 160 años de simulación por semilla con valles de 192 m, [31415](pruebas/rendimiento/valle-31415.txt) terminó con dos aldeas y 62 personas, [31416](pruebas/rendimiento/valle-31416.txt) con tres y 76, y [8765](pruebas/rendimiento/valle-8765.txt) con cuatro y 126. Las tres pruebas se ejecutaron en paralelo sin ventana. Sus tiempos por paso no son mediciones de FPS.

Para repetir las comprobaciones desde la raíz con Godot 4.6.3, el primer comando usa el ejemplo de batalla incluido. Admite una copia de otro valle mediante `-- --fixture=ruta/partida.sav`. La prueba genera huellas de comparación sin escribir en esa partida.

```powershell
godot --path . --resolution 1280x720 --script res://tests/performance.gd
godot --headless --path . --script res://tests/performance_rules.gd
godot --headless --path . --script res://tests/save_session.gd
godot --headless --path . --script res://tests/communities.gd -- --size=192 --years=160 --seed=31415
```
