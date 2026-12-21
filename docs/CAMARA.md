# Fase 16.4.4 · Cámara y bordes

![Vista del mundo de 384 unidades](pruebas/camara/mundo-384.png)

## Cómo explorar

- Arrastra con el botón izquierdo o central. También puedes desplazarte con **WASD**, incluso en diagonal. La velocidad visual se mantiene al cambiar la escala.
- Usa la rueda sobre el punto de interés. La cámara suelta el seguimiento automático y mantiene ese lugar bajo el cursor durante la transición. El ancla es una posición del mundo. Si un personaje camina, sigue su recorrido.
- Gira con **Q/E** o arrastrando con el botón derecho. **Vista → Mundo completo** o **Inicio** ajusta el encuadre al giro y al espacio bajo la barra superior. Para volver a explorar, arrastra o usa la rueda.
- **Vista → Margen exterior** alterna 14 % (inicial), 22 %, 30 % y 8 %. El ajuste modifica la holgura de navegación y del encuadre completo. El porcentaje se aplica a la escala, por lo que el espacio visible por cada lado también depende del giro y de la ventana.
- **Vista → Volver al río** o **H** recupera la vista del río. Desde el exterior también puedes abrir el Atlas con **M** y elegir un destino.

[Menú Vista](pruebas/camara/vista.png) · [Esquina](pruebas/camara/esquina.png) · [Edificio cercano al límite](pruebas/camara/edificio.png) · [Atlas desde fuera](pruebas/camara/atlas.png)

## Límites y coste

El encuadre anterior restaba el tamaño visible al semilado del mapa. Al alejarse, el intervalo válido para el centro se encogía. El recorte posterior movía el punto elegido con la rueda. Las rutas tenían además su propio tope de zoom.

`render/world_camera.gd` calcula la posición del foco desde un ancla fija y la escala interpolada. Proyecta el rectángulo de la ventana sobre el suelo y suma sus esquinas al perímetro del mapa, con holgura para el relieve y el margen elegido. El contorno convexo resultante limita el desplazamiento exterior. Al llegar al tope se toma el punto más cercano. Dentro del mapa se omite esa comprobación. Se reutilizan los límites mientras se mantienen el mundo, la escala, el giro, el margen y el tamaño del lienzo.

La línea discontinua se aplica en los materiales de tierra y agua. El azul oscuro es el fondo de la escena. El exterior no añade mallas, celdas ni trabajo de simulación. La línea marca el final del terreno. Se mantienen las reglas de transitabilidad y siembra de cada celda, incluida la franja interior original. El Atlas oculta el indicador cuando el foco está fuera de su área.

La partida conserva el ajuste de margen y el encuadre general. Al recuperar un zoom en curso se reconstruye el ancla. Las partidas anteriores usan el margen inicial si no lo especifican.

## Validación

Godot 4.6.3, Forward+, Windows y GeForce RTX 2050. Las resoluciones de la tabla son las medidas en la ventana del juego. El juego mantiene su lienzo de píxeles y lo adapta a la proporción. Windows ajustó la ventana solicitada de 1920 × 1080 a 1920 × 1061.

| Lado del mundo | Ventana | Lienzo | Error máximo sobre el lienzo | Captura |
|---|---|---|---|---|
| [144](pruebas/camara/144.txt) | 1280 × 720 | 768 × 432 | 0,00715 px | [Ver](pruebas/camara/mundo-144.png) |
| [192](pruebas/camara/192.txt) | 1024 × 768 | 768 × 576 | 0,00626 px | [Ver](pruebas/camara/mundo-192.png) |
| [288](pruebas/camara/288.txt) | 1680 × 720 | 1007 × 432 | 0,01397 px | [Ver](pruebas/camara/mundo-288.png) |
| [384](pruebas/camara/384.txt) | 1920 × 1061 | 781 × 432 | 0,01003 px | [Ver](pruebas/camara/mundo-384.png) |

La prueba de cámara centra las cuatro esquinas y los cuatro lados, coloca cada punto fuera del centro y recorre ambos extremos del zoom. Alterna 96 veces la posición del cursor con transiciones en curso. Comprueba el arrastre, el desplazamiento diagonal con teclado, el tope sin rebote, la recuperación de la vista y el encuadre de todo el perímetro. La ejecución de 144 incluye además la carga del ejemplo de dos guerras, con un tejado a 16 unidades del borde, un soldado y un aldeano.

Los clics de animal, humano y siembra en el exterior dejaron el estado de la simulación idéntico byte a byte. También pasaron las pruebas de [controles y cultura](pruebas/camara/culturas.txt), [territorios](pruebas/camara/territorios.txt) y [captura, nueve capas del Atlas y 1200 pasos](pruebas/camara/rendimiento.txt).

### Rendimiento y temperatura

En el mundo de 384, con la simulación activa, vista completa y giro continuo, se descartaron 60 cuadros de calentamiento y se midieron 360 con el límite habitual de 60 FPS. La media fue de 60,00 FPS, el percentil 95 de 16,73 ms, el percentil 99 de 17,03 ms y el máximo de 17,33 ms. Los registros incluyen por separado 180 cuadros en pausa por vista fija y otros 180 en giro sin límite de FPS. Son mediciones breves en ventanas fuera de pantalla y dependen de la escena, la máquina y el lienzo interno.

[Telemetría de la GPU](pruebas/camara/gpu.csv) · 646 muestras de NVIDIA SMI entre 45 y 52 °C durante la sesión, incluidos los intervalos entre ejecuciones. Los dos registros, a intervalos aproximados de uno y dos segundos, se combinaron por marca de tiempo. La utilización y la memoria reflejan toda la GPU.

La [prueba del ejecutable de Windows](pruebas/camara/reinicio.txt) se realizó en un perfil aislado, con la cámara fuera de la esquina y el margen ajustado al 22 %. En los dos inicios y cierres normales coincidió el contenido de los estados manual y automático. También se generó la copia de respaldo.

### Repetición

Con Godot en el PATH, desde la raíz y con el monitor de temperatura de la GPU activo, ejecuta las pruebas gráficas en serie. Las capturas se escriben en `docs/pruebas/camara` y las partidas de prueba en `build/lab`.

```powershell
godot --path . --resolution 1280x720 --script res://tests/camera_scene.gd -- --measure --size=144 --seed=31415 --village
godot --path . --resolution 1024x768 --script res://tests/camera_scene.gd -- --measure --size=192 --seed=31416 --rivers=2
godot --path . --resolution 1680x720 --script res://tests/camera_scene.gd -- --measure --size=288 --seed=414 --rivers=3 --lakes=2
godot --path . --resolution 1920x1080 --script res://tests/camera_scene.gd -- --measure --size=384 --seed=31415 --rivers=3 --mountains=30 --live
godot --path . --resolution 1280x720 --script res://tests/performance.gd -- --fixture=res://examples/estrategia.sav
```

Para repetir la reapertura, exporta Windows en `build/CuencaDelAmbar.exe` y ejecuta `.\tests\restart.ps1 -Strategy` mientras la última muestra de estrategia siga siendo la creada por `--village`.
