# Cuenca del Ámbar · 16.5.2

[Ver el lanzamiento en el juego](pruebas/1652/cubeta.mp4) · [Ver el tejado](pruebas/1652/tejado.png) · [Ver la huida](pruebas/1652/huida.png)

## Cómo probarlo

Elige **Mundo → Prender fuego** y pulsa un árbol cerca de una vivienda terminada. Después de cinco segundos de simulación, las chispas pueden llegar al tejado y saltar a otras casas. El alcance se mide desde el borde del edificio. Las orillas, la humedad y el pavimento frenan la propagación. Los daños afectan al uso de la casa y requieren materiales para repararla.

Los aldeanos de la brigada buscan un lugar desde el que puedan lanzar el agua sin quedarse pegados a un árbol o un edificio en llamas. El agua apaga el fuego al caer. Los tejados mojados quedan protegidos de las chispas durante al menos 18 segundos. **Mundo → Apagar incendio** permite intervenir en un radio de cinco casillas.

Las llamas pequeñas sobre los personajes indican que están recibiendo daño. La simulación comprueba la exposición cada medio segundo. Los animales y vecinos que pueden interrumpir su tarea buscan una salida a pie. Los bebés aún no caminan y los soldados en combate siguen sus órdenes. Una exposición prolongada puede causar la muerte. El panel **Mundo → Ecosistema** distingue las bajas humanas y animales de las capturas de caza. Los animales que mueren por el fuego siguen el ciclo de repoblación del valle.

## Animación y sonido

La manga y la mano forman parte del personaje. El [generador de Blender](../tools/blender/bucket.py) usa el giro del modelo para elegir cinco siluetas de píxeles y exportar las 45 posiciones del gesto. La madera, el borde y el agua usan los colores de la cubeta agrícola. El agua se separa del borde en una décima de segundo y llega al foco en medio segundo a velocidad normal.

![Lanzamiento de la cubeta](pruebas/1652/cubeta.png)

El vídeo recoge 80 fotogramas del juego a 25 FPS, sin pista de audio. En la [prueba a ×5](pruebas/1652/agua.txt), con pasos de cámara de 1/60 s, se detectaron seis fotogramas de agua en vuelo y cinco de salpicaduras al comprobar los píxeles de la imagen.

La pista **FIREBurn-Intense_fire_burning- house-tree-Elevenlabs** corresponde al recurso `incendio.ogg` del banco existente. Un foco pequeño utiliza el crepitar de la fogata. Cada árbol cercano suma hasta una unidad de intensidad y cada inmueble hasta tres, según la distancia y el fuego restante. La grabación intensa entra al superar tres unidades y alcanza su volumen de mezcla con nueve. El zoom también atenúa el sonido. Se mantienen los cuatro canales de ambiente compartidos.

La [prueba de audio](pruebas/1652/sonido2.txt) comprueba la reproducción del bucle con catorce árboles, la atenuación al alejarse y el apagado. Se midió la señal de Godot antes de la salida a los altavoces.

## Verificación

- [Fuego y evacuación](pruebas/1652/riesgo.txt). Un vecino y un ciervo consiguen salir, mientras que otra pareja queda encerrada. Se comprobaron la continuidad al recargar, el daño a viviendas y las bajas de transportistas y soldados.
- [Brigada](pruebas/1652/apagado.txt). Siete vecinos en acción simultánea como máximo en esta prueba, dieciséis focos apagados y cuatro momentos de guardado.
- [Escena de fuego](pruebas/1652/escena.txt). Llamas sobre quienes huyen, propagación a un edificio y apagado manual con la simulación en pausa.
- [Bosque](pruebas/1652/v2wilderness.txt), [invasiones](pruebas/1652/v2invasion.txt), [defensa civil](pruebas/1652/v2civilians.txt) y [once partidas anteriores](pruebas/1652/v2mill_saves.txt).

### Reproducir las pruebas

Desde la raíz del proyecto, con Godot 4.6.3, ejecuta las pruebas en este orden. Las dos primeras preparan los escenarios de las siguientes. Para regenerar la cubeta utiliza `blender -b --factory-startup --python tools/blender/bucket.py` antes de importar el proyecto.

```powershell
godot --headless --path . --import
godot --headless --path . --script res://tests/brigade.gd
godot --headless --path . --script res://tests/fire_risk.gd
godot --resolution 1536x864 --path . --script res://tests/water_scene.gd -- --sin-audio
godot --resolution 1536x864 --path . --script res://tests/fire_scene.gd -- --sin-audio
godot --resolution 1536x864 --path . --audio-driver Dummy --script res://tests/sound_scene.gd -- --prueba-incendio
```
