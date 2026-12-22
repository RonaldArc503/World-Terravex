# Fase 16.5.3 · Lluvia y tormentas eléctricas

[Ver la tormenta con audio](pruebas/1653/tormenta.mp4) · [Menú](pruebas/1653/menu.png) · [Impacto](pruebas/1653/rayo.png) · [Árbol después del aguacero](pruebas/1653/despues.png)

## Cómo probarlo

1. Centra la cámara en unos árboles secos y abre **Mundo → Clima → Tormenta**. Si la partida está en pausa, reanúdala. La primera descarga llegará tras 1,7 segundos de simulación. Busca una copa a diez casillas o menos del centro de la vista.
2. Usa **Ir al último rayo** para visitar el impacto y saber si provocó fuego. Las descargas siguientes pueden caer en cualquier zona del valle, incluso sobre agua.
3. Elige **Lluvia** para seguir mojando el terreno sin nuevas descargas, o **Despejado** para que deje de llover gradualmente.
4. Vuelve a **Automático** para recuperar el ciclo natural. Las selecciones manuales duran hasta que las cambies y se guardan con la partida. Ajusta el volumen en **Vista → Sonido → Ambiente**.

## Simulación

En los mundos con ecosistema, el clima abarca el valle entero. El modo automático comienza despejado. Tras unos 68 a 117 segundos de simulación llega una lluvia o una tormenta. Las tormentas duran entre 28 y 41 segundos, seguidas de lluvia. La semilla y el paso de simulación determinan los cambios y los impactos naturales con independencia de la cámara. Una partida previa sin datos meteorológicos arranca despejada. Los mapas antiguos sin ecosistema mantienen su comportamiento.

Una copa seca puede arder. La humedad reduce las igniciones y la propagación de chispas, incluso entre árboles y edificios. Cada segundo de simulación, la lluvia enfría los tejados en llamas y puede apagar por separado los árboles que llevan al menos dos segundos ardiendo. Los focos que apaga el agua quedan temporalmente protegidos. Los aldeanos siguen usando sus cubetas y sus intervenciones se contabilizan por separado.

El juego dibuja las gotas en dos capas mediante un shader y las atenúa al alejar la cámara. El río recibe pequeñas ondas. El rayo se proyecta sobre el punto real del impacto y la interfaz queda por encima del efecto. Las [cinco grabaciones](SONIDO.md) se cargan al iniciar. La distancia al impacto controla el volumen y el retardo de los truenos en tiempo real, incluso a ×5.

## Pruebas en Godot 4.6.3

| Prueba | Resultado observado |
|---|---|
| [Clima e incendios](pruebas/1653/clima.txt) | En 4.600 pasos del ciclo automático hubo seis rayos, una ignición y un apagado por lluvia. Dos copias del mismo estado con 40 árboles en llamas y un tejado incendiado terminaron a los 11 segundos con 122 focos forestales en seco y 16 bajo la lluvia. |
| [Escena interactiva](pruebas/1653/visual.txt) | El árbol se encendió en el fotograma del impacto y el aguacero apagó el foco. Con pasos de 40 ms el trueno cercano tardó tres fotogramas y el lejano, 22. Se probaron pausa, visita al rayo, lluvia a ×5 y vuelta al modo automático. |
| [Sonido](pruebas/1653/audio.txt) | 51 recursos cargados. La grabación de la tormenta contiene dos canales a 48 kHz. |
| [Partidas anteriores](pruebas/1653/mill_saves.txt) | Once partidas cargadas y guardadas con continuidad y balance durante 180 pasos. También se comprobó la carga justo antes de un impacto. |
| [Bosque](pruebas/1653/bosque.txt), [brigadas](pruebas/1653/brigade.txt) y [riesgos](pruebas/1653/fire_risk.txt) | Pasaron las pruebas de fuego, cubetas, daños en edificios, fauna y evacuación. |

Se exportó el ejecutable Windows x64 y se comprobó su arranque durante 260 fotogramas con un perfil de prueba. La prueba de audio usa la mezcla capturada en el motor.

### Repetir las pruebas

Ejecuta las órdenes desde la raíz del proyecto con un perfil de prueba. La escena gráfica crea las capturas en `build/lab/1653/`.

```powershell
godot --headless --path . --import
foreach ($test in 'weather','wilderness','brigade','fire_risk','mill_saves') {
    godot --headless --path . --script "res://tests/$test.gd"
}
godot --path . --resolution 1536x864 --audio-driver Dummy --script res://tests/sound_scene.gd -- --prueba-incendio
godot --path . --resolution 1536x864 --write-movie build/lab/1653/clima.avi --fixed-fps 25 --disable-vsync --script res://tests/weather_scene.gd
```
