# Cuenca del Ámbar · Movimiento nativo en dos reinos

Con **4.000 personas por reino y ×5 seleccionado**, la cámara cercana promedió **54,69 FPS** durante 60,05 s. El mundo avanzó **58,5 segundos** frente a 54,8 en la versión anterior. La diferencia relativa en el ritmo fue del 6,7 %. Se mantuvieron los 8.000 habitantes hasta el final de ambos recorridos. El avance real de ×0,97 sigue por debajo del objetivo de ×5.

## Comparación en Windows

Se comparó con el código de la fase inmediatamente anterior, que ya separaba la cámara de los turnos. Ambas versiones se exportaron a partir de sus respectivos scripts de juego, con una escena de entrada para controlar la cámara y registrar los tiempos. El ejecutable normal se comprobó por separado y se verificó la carga de su DLL en Windows.

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 60,0 s | 55,01 | 65,46 | 84,70 | 129,44 | 3,05 | 54,8 s | ×0,91 |
| Cerca · C++ | 60,1 s | 54,69 | 68,06 | 85,61 | 94,68 | 3,25 | 58,5 s | ×0,97 |
| Zoom · Anterior | 5,0 s | 54,73 | 18,04 | 107,68 | 128,14 | 2,60 | 3,9 s | ×0,78 |
| Zoom · C++ | 5,1 s | 54,84 | 18,07 | 101,49 | 118,36 | 2,77 | 4,2 s | ×0,83 |
| Lejos · Anterior | 5,0 s | 60,04 | 17,61 | 22,51 | 27,37 | 2,99 | 4,5 s | ×0,90 |
| Lejos · C++ | 5,0 s | 60,02 | 18,37 | 23,15 | 25,78 | 3,19 | 4,8 s | ×0,96 |
| Desplazar en pausa · Anterior | 2,0 s | 59,97 | 18,19 | 18,70 | 19,44 | 59,97 | 0,0 s | ×0,00 |
| Desplazar en pausa · C++ | 2,0 s | 59,97 | 18,19 | 18,42 | 18,86 | 59,97 | 0,0 s | ×0,00 |

**Cómo leer los datos.** FPS cuenta los cuadros presentados por el motor. Vistas/s cuenta las sincronizaciones de la vista completa. Entre dos actualizaciones de la vista, la cámara sigue respondiendo y la GPU interpola el movimiento. El ritmo divide el tiempo simulado por los segundos medidos con el reloj monotónico. Se comprobó contra los pasos completos y parciales del modelo. Los percentiles p95 y p99 expresan el tiempo que respetaron el 95 % y el 99 % de los cuadros.

Con la cámara cerca, el 5,91 % de los cuadros superó los 50 ms. La actualización completa de la vista costó 54,94 ms de CPU de media frente a 54,80 ms. Para sostener ×5 son necesarios 50 pasos de 100 ms del mundo por segundo real. La prueba alcanzó el equivalente a 9,74 pasos por segundo. Persisten tirones al publicar los estados completos.

### Segundos del mundo confirmados por tramo de 10 segundos reales

| Versión | 0–10 | 10–20 | 20–30 | 30–40 | 40–50 | 50–60 y cierre |
|---|---:|---:|---:|---:|---:|---:|
| Anterior | 10,1 | 10,2 | 9,3 | 9,0 | 8,4 | 7,8 |
| C++ | 11,4 | 11,1 | 10,2 | 9,6 | 8,4 | 7,8 |

En los diez segundos finales, las dos versiones confirmaron 7,8 segundos de mundo. La ventaja del promedio se concentró en los primeros tramos y no se mantuvo al final. El zoom y la panorámica se ejecutan después de la vista cercana y pueden empezar en pasos del mundo diferentes. Las dos partidas parten de la misma instantánea. El p95 de cámara cercana aumentó de 65,46 a 68,06 ms y el peor cuadro bajó de 129,44 a 94,68 ms. Las mediciones son secuenciales y dependen de la carga de la máquina. En los controles de procesos se registraron otras dos instancias de Godot, incluida una con este proyecto abierto, sin interrumpirlas.

## Control con 500 habitantes por reino

| Tramo | Duración | FPS | p95 ms | p99 ms | Máx. ms | Vistas/s | Avance | Ritmo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cerca · Anterior | 15,0 s | 59,45 | 42,40 | 53,77 | 56,44 | 16,73 | 65,6 s | ×4,37 |
| Cerca · C++ | 15,0 s | 59,92 | 38,26 | 42,41 | 45,91 | 18,93 | 67,2 s | ×4,48 |

El crecimiento de la población continuó durante el ensayo. La versión anterior terminó con 712 + 717 personas y la versión con GDExtension con 712 + 717.

## Qué se ejecuta en paralelo

- La extensión nativa calcula posiciones, avance, altura, energía, hambre y sed de los recorridos civiles de exploración sin carga seleccionados por el juego. Prepara hasta diez muestras de un solo tramo por persona. El motor despacha bloques de 48 registros en un máximo de cuatro tareas por lote. Los trabajadores operan sobre números y cada uno escribe en una región distinta de la memoria.
- Se registraron 470086 trayectos preparados en 1356 lotes durante el recorrido completo con 8.000 personas. De ellos, 1356 lotes programaron varias tareas. Es una medida de trabajo enviado. El número de tareas no indica cuántos núcleos físicos las ejecutaron simultáneamente.
- La revisión del calendario familiar en aldeas grandes se reparte entre hasta tres tareas mientras el distrito procesa sus reservas. Los eventos se reúnen en el orden de los habitantes. Los nacimientos, los fallecimientos, las decisiones, el combate y los cambios de recursos se resuelven en la secuencia del juego.
- La simulación comprueba las condiciones del tramo antes de usar cada resultado. Si hay cambios en el camino, terreno, pavimento, alerta o estado del habitante, se vuelve al cálculo individual. Los trabajos con carga, las emergencias y las rutas que dependen del tráfico mantienen sus reglas. Se evita retirar y volver a reservar la misma celda al llegar.
- El motor mantiene su búsqueda A* de Godot. En la medición aislada sin gráficos, 80 pasos de 8.000 personas pasaron de 95,38 a 76,57 ms por paso de media. El coste incluye las decisiones todavía en GDScript. Estas pruebas de diagnóstico usan el editor en modo sin ventana y no equivalen al rendimiento del ejecutable de lanzamiento.

## Calidad y mecánicas

- Sin cambios en resolución, texturas, animaciones, sombreadores ni umbrales de detalle. Los dos PNG de la misma vista en pausa coincidieron byte por byte. Es una comprobación estática.
- Se contrastaron los datos guardados y las posiciones mediante SHA-256 en 20 puntos con coincidencia completa. El escenario de 8.000 se verificó tras 1, 5, 15, 35, 80, 120, 240, 360, 480, 600 y 680 pasos. El de 1.000 se verificó después de 1, 40, 90, 150, 240, 360, 480, 600 y 680. Los últimos diez controles se hicieron con el mismo guion de paridad y una lista ampliada de pasos.
- Se comprobaron cambios de pavimento, ralentización del suelo y energía durante un trayecto. También se probaron 1.500 rutas contra A*, terreno, recursos, edades, daño de la Zar con 4.000 personas y guardado durante un turno seguido de recarga con 8.000.
- Las mediciones de cámara no cubren una batalla masiva ni el impacto de la Zar durante el recorrido. El daño de la Zar se verificó por separado.

## Reproducción

Windows x86-64, i5-12450H, GeForce RTX 2050, Godot 4.6.3, Vulkan Forward+, ventana de 1.536 × 864 con lienzo de 768 × 432, tope de 60 FPS y VSync desactivado. Se usaron dos islas aliadas con puente, semilla 54421, luz fija, audio Dummy, sin autoguardado durante el muestreo y sin fauna ni tropas activas. Se descartaron ocho cuadros de calentamiento en cada tramo. El juego normal conserva el audio y el autoguardado.

La DLL de Windows se incluye con el ejecutable. Para recompilarla se utilizó Zig 0.14.1 con su compilador de C++ y la cabecera que genera el propio Godot. El archivo de la extensión y el código fuente viven en `native/`. Para reproducir las pruebas desde la raíz se pueden usar los siguientes comandos de PowerShell, con Godot y Zig disponibles en PATH. Las ejecuciones directas con el editor sirven para diagnóstico.

```powershell
.\tools\build_motion.ps1 -Godot godot -Zig zig
godot --headless --editor --path . --import
godot --headless --path . -s res://tests/kingdom_fixture.gd
godot --headless --path . -s res://tests/native_parity.gd
godot --headless --path . -s res://tests/native_motion.gd
godot --path . --resolution 1536x864 --audio-driver Dummy res://tests/kingdom_load.tscn -- res://build/lab/kingdom_load 4000 prueba 60 image native
```

El compilador utilizado quedó en la carpeta local de trabajo `build/lab/native/tools/ziglang/zig.exe`. Se puede pasar su ruta a `-Zig` si no está en PATH. La comparación de paridad acepta como argumentos la carpeta de las dos islas y el archivo de referencia `baseline.log`. Para reproducir la medición de lanzamiento se debe exportar una copia de prueba con `tests/kingdom_load.gd` y su escena como entrada, fuera de la carpeta de pruebas excluida por el preset. Los 135 archivos de código, configuración y bibliotecas contrastados, incluida la DLL, coincidieron con la versión del juego.

- SHA-256 del juego · `aefb3e96780b774196839b7285b22e46d8b20efe6e09607f1149eb0d554a065c`
- SHA-256 de la biblioteca · `969aebb9b9de36bbce124eab8d8e81b7167adab4c9957e737b20f948b8bc6d67`
