# La Zar en un reino de 4.000 habitantes

La prueba crea una copia de Molinos con 4.000 personas alrededor del almacén y lanza la Zar sobre él. Se usó Godot 4.6.3 para Windows con Vulkan, una RTX 2050, ventana de 1536 × 864, vista interna de 768 × 432 y zoom 51. Las pruebas de rendimiento usan ejecutables de ensayo con los mismos scripts del juego y una escena que automatiza el lanzamiento.

## Comparación a velocidad ×5

La prueba avanza el reloj del juego en pasos de 1/60 s para comparar la misma secuencia. Los tiempos de la tabla son de reloj real e incluyen el dibujo de la escena y la simulación. Cada columna corresponde a una ejecución de 242 cuadros durante la expansión. Un tiempo menor indica menos espera.

| Tiempo por cuadro | [Antes](antes-fijo.txt) | [Después](despues-fijo.txt) |
| --- | ---: | ---: |
| Media | 71,96 ms | 23,50 ms |
| Percentil 95 | 180,22 ms | 78,31 ms |
| Máximo | 481,31 ms | 94,19 ms |
| Cuadros por encima de 16,67 ms | 173 | 99 |

Ambas ejecuciones terminaron con cero personas vivas en el reino y 36 estructuras destruidas. Antes, dos habitantes murieron por otras causas durante la onda. El incendio y los trabajos simultáneos también pueden cambiar cuántos árboles alcanza la explosión. Con la economía en pausa se comprobaron 4.000 bajas, 35 estructuras y 2.752 árboles a 60 y 20 Hz, incluida una recarga a mitad del efecto.

## Tiempo real

En la [comprobación con tiempo real](tiempo-real.txt), el último daño llegó a los 6,86 s desde el lanzamiento. La onda se dibujó en 177 cuadros, con un máximo de 139 ms por cuadro. Persiste algún tirón. La prueba anterior en tiempo real se interrumpió al superar los dos minutos y se excluyó de la comparación.

El radio sigue siendo de 77 casillas y el cráter de 22. Si hay más de 1.000 habitantes y la simulación se retrasa durante la Zar, se da prioridad a la onda y a los controles. El mundo puede avanzar temporalmente por debajo de la velocidad seleccionada. La velocidad elegida se conserva.

## Cómo repetir la prueba

Desde la raíz del proyecto, con Godot en el PATH y una carpeta de pruebas para los datos de usuario, ejecuta los comandos siguientes.

```powershell
godot --headless --path . -s tests/population_limit.gd
godot --headless --path . -s tests/zar_4000.gd
godot --path . --audio-driver Dummy -s tests/zar_perf.gd -- 5 51
godot --path . --audio-driver Dummy -s tests/zar_perf.gd -- 5 51 live
```

El editor puede dar tiempos distintos al ejecutable de Windows. [Comprobaciones de población](poblacion.txt) · [Aviso de cupo](limite.png) · [Menú abierto](territorio.png) · [Información territorial](informacion.png)

## Observaciones

La comprobación de refuerzos en guerra civil de `tests/houses.gd`, línea 107, falló también en la copia previa a estos cambios. Los resultados de esa prueba se guardaron en [versión anterior](casas-antes.txt) y [versión nueva](casas-despues.txt).

Godot avisó de pistas OGG todavía en uso al terminar algunas ejecuciones automáticas con el controlador de audio Dummy. La prueba de sonido completó la reproducción y la prueba gráfica de la Zar terminó sin ese aviso tras detener el audio antes de salir.
