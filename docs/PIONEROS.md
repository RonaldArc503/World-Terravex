# Fase 15.1 · Aldeas independientes y edad de los habitantes

![Sauceda después de 25 años del mundo](pruebas/pioneros/independiente.png)

## Fundar desde el mapa

1. Abre **Criaturas → Humano** en una partida regional con población humana. Puedes pausar mientras eliges el terreno.
2. Acerca el puntero a un núcleo existente. Si hay camino y estás a 24 m o menos de la plaza o a 10 m o menos de una puerta, el aviso indica a qué aldea se incorporará la persona.
3. Aléjate hasta ver **Fundará una aldea independiente**. El primer clic válido fija la plaza y crea un concejo con su primer habitante. Cada clic cercano suma un adulto. Pulsa **Terminar** para salir.
4. Reanuda el juego y abre **Reinos** para ver el gobierno o **Aldea → Aldeas y rutas** para visitar los asentamientos. Las rutas se muestran al consultarlas.

La comprobación final al pulsar busca espacio para dos refugios con accesos transitables y separación entre edificios. Si falta espacio, el juego avisa y cancela el alta. Un río sin paso puede separar dos fundaciones. Una aldea de interior usa un manantial para beber y regar. La navegación requiere una ribera.

Los fundadores empiezan sin materiales ni cereal almacenado. Al labrar la primera parcela, recogen una semilla silvestre que se contabiliza una sola vez. Las siembras posteriores dependen de las cosechas. El progreso depende de los recursos del terreno. Con un solo habitante el trabajo lleva más tiempo. El segundo adulto añadido a ese asentamiento es del sexo opuesto para que puedan formar una pareja.

Los nuevos vecinos de esas aldeas pueden mudarse más adelante por las reglas de migración familiar, tras al menos ocho años del mundo. Las fundaciones manuales tienen su propio concejo y pueden comerciar, aliarse o entrar en guerra. Se pueden añadir incluso cuando ya existen cuatro asentamientos automáticos.

[Fundación](pruebas/pioneros/fundacion.png) · [Quinta aldea durante una guerra](pruebas/pioneros/quinta.png) · [Concejo](pruebas/pioneros/concejo.png) · [Manantial](pruebas/pioneros/interior.png) · [Territorios](pruebas/pioneros/territorios.png)

## Edad, calendario y descanso

Cada persona conserva su próximo cumpleaños. La investigación, el comercio, la política y la gestación siguen el calendario regional. La simulación ejecuta diez pasos por segundo a ×1 y cuarenta a ×4 si el equipo sostiene ese ritmo.

| Intervalo | Pasos | Duración a ×1 | Duración a ×4 |
| --- | ---: | ---: | ---: |
| Año del mundo | 360 | 36 s | 9 s |
| Cumpleaños hasta los 18 años | 180 | 18 s | 4,5 s |
| Cumpleaños desde los 18 hasta los 60 | 1.440 | 2 min 24 s | 36 s |
| Cumpleaños a partir de los 60 | 1.800 | 3 min | 45 s |

A ×4, un bebé tarda 1 min 21 s en llegar a los 18 años. La longevidad natural se sortea entre los 84 y los 90 años. Desde el nacimiento equivale a unos 44 min 33 s a 49 min 3 s a ×4. Una persona puede morir antes en combate. Al alcanzar la edad límite, termina la tarea o el viaje pendiente y entrega lo que lleva antes de fallecer.

La postura tumbada en exteriores indicaba descanso. Ahora los aldeanos recuperan energía de pie. Quienes duermen en una vivienda siguen entrando en ella. [Descanso al aire libre](pruebas/pioneros/descanso.png)

## Comprobaciones en Godot 4.6.3

- [Prueba desde el menú](pruebas/pioneros/escena.txt). Ocho clics crearon ocho personas en Sauceda. En 9.000 pasos transcurrieron 25 años del mundo y la fundadora pasó de 28 a 34. Se terminaron seis edificios y cinco parcelas. Se completaron talla de sílex y surcos de riego, y el ensamblaje alcanzó el 72 %.
- [Tres aldeas](pruebas/pioneros/aldeas.txt). Se añadieron grupos de ocho, seis y un habitante. Se comprobaron viviendas, cultivos, recursos y continuidad durante 10.800 pasos. Dos vecinos cambiaron de aldea en una expedición en el paso 7.437.
- [Campaña en curso](pruebas/pioneros/quinta.txt) y [fundación durante otra expedición](pruebas/pioneros/expedicion.txt). Se verificaron restauración, destino de los colonos y 640 pasos posteriores a la carga.
- [Cumpleaños](pruebas/pioneros/edades.txt). Se aislaron seis ciclos de vida con edades finales prefijadas para comprobar los cambios de etapa y la muerte natural hasta los 90 años. Se migraron 164 personas vivas de una partida anterior. [Partidas y compatibilidad](PARTIDAS.md).
- [Herencias](pruebas/pioneros/herencia.txt). Se compararon 180 pasos tras cargar antes de la muerte natural de un titular y otros 180 tras la sucesión. Una segunda llamada a la baja dejó intacto el patrimonio.
- [Guardados antiguos](pruebas/pioneros/partidas.txt). Se recuperaron los nueve ejemplos y se compararon 180 pasos por partida. [Reinicio de Windows](pruebas/pioneros/reinicio.txt) con un perfil aislado y dos aperturas del ejecutable.

En las tres simulaciones regionales de 192 m, las cuatro aldeas de cada valle completaron las cinco tecnologías. Son pruebas del ritmo de envejecimiento y del desarrollo autónomo. Las fundaciones por clic se probaron por separado.

| Semilla | Años del mundo | Guerras | Conquistas | Independencias |
| --- | ---: | ---: | ---: | ---: |
| [31415](pruebas/pioneros/valle-31415.txt) | 300 | 20 | 6 | 6 |
| [31416](pruebas/pioneros/valle-31416.txt) | 150 | 3 | 0 | 1 |
| [414](pruebas/pioneros/valle-414.txt) | 150 | 7 | 0 | 1 |

## Rendimiento en Windows

Durante 30 segundos se ejecutó el ejemplo de molino a ×4, con cámara en movimiento, imagen interna de 768 × 432 y sincronización vertical desactivada. La simulación llegó al paso 13437 y se registraron 10671 fotogramas. En la NVIDIA GeForce RTX 2050 se midieron **355,7 FPS de media**, p95 de 4,16 ms, p99 de 5,68 ms y máximo de 39,15 ms. 56 fotogramas superaron los 16,67 ms. La prueba cubre una aldea y una cámara concretas.

| Medida | Media | Máximo |
| --- | ---: | ---: |
| CPU del proceso | 10,4 % | 12,4 % |
| RAM del proceso | 579,1 MiB | 600,0 MiB |
| GPU del equipo | 64,6 % | 85 % |
| Memoria de vídeo del equipo | 767,2 MiB | 779 MiB |
| Temperatura de GPU | 65,0 °C | 68 °C |
| Zona térmica ACPI TZ01 | 92,7 °C | 94,1 °C |

Godot informó de 96,3 MiB de memoria de vídeo al cierre. Las medidas del sistema incluyen el arranque y la actividad de otras aplicaciones en la GPU. El sensor TZ01 corresponde a una zona térmica del equipo. No se obtuvo una temperatura específica de los núcleos de la CPU.

[Medición del ejecutable](pruebas/pioneros/bench-31415.json) · [Muestras de hardware](pruebas/pioneros/hardware-31415.csv)

## Repetir las pruebas

Desde la raíz del proyecto con Godot 4.6.3 en el PATH y un perfil de prueba aislado, ejecuta los siguientes comandos. Las dos últimas pruebas usan la exportación de Windows. La de reinicio usa el guardado creado por la prueba de escena.

```powershell
godot --headless --path . --script res://tests/lifetime.gd
godot --headless --path . --script res://tests/pioneers.gd
godot --headless --path . --script res://tests/pioneers.gd -- --existing
godot --headless --path . --script res://tests/pioneers.gd -- --convoy
godot --headless --path . --script res://tests/mill_saves.gd
godot --headless --path . --script res://tests/trade_save.gd
godot --headless --path . --script res://tests/communities.gd -- --seed=31415 --size=192 --years=300
godot --path . --resolution 1280x720 --script res://tests/pioneer_scene.gd
.\tests\restart.ps1 -Pioneers
.\tests\medir_geografia.ps1 -Pioneers -Seconds 30 -Seeds @(31415)
```
