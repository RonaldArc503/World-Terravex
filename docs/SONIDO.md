# Música del valle y caza de conejos

[Escuchar una muestra de las tres canciones](pruebas/sonido/musica/temas.mp3) · [Escuchar el conejo](pruebas/sonido/musica/conejo.mp3) · [Reproducción en Windows](pruebas/sonido/musica/windows.json)

En **Configuración → Audio → Sonido**, ajusta **Música** para las canciones y **Fauna** para el conejo. **Ambiente** sigue controlando el río, el viento y los demás sonidos del paisaje.

La primera pieza entra con un fundido entre 5 y 12 segundos después de empezar a jugar. Cada aldea comparte la misma banda sonora del mundo. El juego elige las tres canciones en orden aleatorio y evita repetir la última al iniciar la tanda siguiente. Entre temas se oyen solo los sonidos del mundo durante 50 a 115 segundos. Los intervalos se miden en tiempo real incluso a ×5.

La pausa, el Atlas, el menú de partidas y el silencio detienen la canción o la espera. Un frente cercano da prioridad a la música de batalla. Cuando termina el combate o alejas la cámara, la pieza ambiental se reanuda donde se quedó.

| Archivo original | Recurso | Duración |
|---|---|---:|
| Musica Ambiente 01.mp3 | ambiente01.ogg | 3 min 30 s |
| Musica Ambiente 02.mp3 | ambiente02.ogg | 3 min |
| Musica Ambiente 03.mp3 | ambiente03.ogg | 3 min 30 s |
| scared rabbit cazado.mp3 | conejo.wav | 0,72 s |

El conejo suena cuando lo atrapa un aldeano, un zorro o un lobo a un máximo de 18 casillas de la cámara. El sonido se atenúa con la distancia y solo se reproduce la captura más cercana de cada fotograma, con un mínimo de 1,4 segundos entre avisos.

La [prueba de reproducción](pruebas/sonido/musica/pistas.txt) adelantó las esperas y saltó al final de cada pista para comprobar la señal de fin de Godot. La muestra reúne tres fragmentos de siete segundos del canal Música con breves fundidos entre ellos y volumen de escucha ajustado. El [mezclador](pruebas/sonido/musica/sonido.txt) se probó por separado. Las [pruebas de caza](pruebas/sonido/musica/rabbit_hunt.txt), [bosque](pruebas/sonido/musica/wilderness.txt) y [fauna](pruebas/sonido/musica/wildlife.txt) comprueban la simulación y el descarte de eventos lejanos.

Para regenerar estos cuatro recursos ejecuta `node tools/prepare_audio.cjs "ruta de los MP3" --musica` y después `godot --headless --path . --import`. El preparador identifica los originales por su contenido y aplica una ganancia fija por canción para conservar su dinámica. Los niveles finales se registran en [niveles.csv](pruebas/sonido/niveles.csv).

# Prueba de combate · Sword fight v1

[Escuchar la batalla grabada en Godot](pruebas/sonido/espadas/sword-fight-v1.mp4). Para repetirla en Windows, abre `build/CuencaDelAmbar_espadas_v1.exe`, elige **Configuración → Batallas → Arqueros** y pulsa **▶** a ×1 con la cámara cerca de los combatientes. Ajusta **Configuración → Audio → Sonido → Combate**. El primer choque se oye a los 3 s. La pelea de fondo entra hacia los 3,7 s.

De la grabación `sword fight v1.mp3` se extrajeron el golpe aislado del final (`filo.wav`, 1,22 s) y un bucle estéreo de la pelea (`espadas.ogg`, 17,98 s). Los golpes y paradas con espada cercanos activan el efecto, con un mínimo de 0,62 s entre reproducciones. Las flechas y las esquivas quedan fuera. Dos contactos cercanos en menos de 1,45 s activan un único bucle compartido. El sonido se desvanece al cesar los golpes o al alejar la cámara.

La [prueba de escena](pruebas/sonido/espadas/escena.txt) comprobó también la pausa, el Atlas, el volumen, mil contactos simultáneos y la conservación del estado de la partida. El [mezclador](pruebas/sonido/espadas/mezcla.txt) cargó los 53 recursos y la [exportación de Windows a ×5](pruebas/sonido/espadas/juego-x5.json) reprodujo ambos clips.

Para regenerar los dos recursos, ejecuta `node tools/prepare_audio.cjs "ruta de los MP3" --espadas` y luego `godot --headless --path . --import`. Para repetir la captura, usa `godot --path . --write-movie res://build/lab/espada/toma.avi --fixed-fps 30 --script res://tests/sword_scene.gd` con la carpeta de destino ya creada.

# Fase 16.5.3 · Lluvia y truenos

**Configuración → Audio → Sonido → Ambiente** regula las cinco tomas del clima. La lluvia suave da paso al aguacero con un fundido. Cada rayo tiene su propio trueno, con retraso y volumen según la distancia desde el centro de la vista. El mezclador comparte los cuatro canales de ambiente y los seis reproductores de efectos con los demás sonidos del valle.

| Grabación original | Recurso | Uso | Duración |
|---|---|---|---:|
| rain-realistic_ASMR_sound-Elevenlabs | lluvia.ogg | Lluvia suave | 28,50 s |
| STORM-Heavy_rain_falling_s-Elevenlabs | aguacero.ogg | Lluvia intensa | 18,00 s |
| STORM-Realistic_thundersto-Elevenlabs | retumbo.wav | Trueno lejano | 9,67 s |
| THUN-powerful_divine_ligh-Elevenlabs | trueno1.wav | Descarga cercana | 3,08 s |
| THUN-Sharp_lightning_stri-Elevenlabs | trueno2.wav | Segunda descarga cercana | 3,00 s |

Los bucles estéreo usan un fundido de 1,5 s en la unión. Para regenerar solo estos cinco recursos desde las descargas originales, ejecuta `node tools/prepare_audio.cjs "ruta de los MP3" --clima` y después `godot --headless --path . --import`. El [registro de niveles](pruebas/sonido/niveles.csv) incluye los 51 recursos de esta fase. Consulta la [prueba de la tormenta](CLIMA-16.5.3.md).

# Fase 16.4.8 · Tala y labores del campo

Los cuatro efectos se controlan desde **Configuración → Audio → Sonido → Oficios**. Al acercarte a los trabajadores oirás el golpe de hacha y, cuando el árbol realmente cae, el crujido de las ramas. Al preparar la tierra se alternan dos azadas. Al terminar de segar el trigo se oye el corte de las espigas. La cebada, la siembra y el riego conservan su comportamiento anterior.

| Toma | Archivo en el juego | Duración | Sonoridad | Pico verdadero | Ganancia de proximidad | Intervalo mínimo |
|---|---|---:|---:|---:|---:|---:|
| 30 · Complete fall of trees, with branches breaking | caida.wav | 3,000 s | −19,18 LUFS | −4,58 dBTP | 40 % | 2,00 s |
| 31 · hoe 01 | azada1.wav | 1,302 s | −27,43 LUFS | −2,43 dBTP | 64 % | 0,52 s |
| 32 · hoe 02 | azada2.wav | 1,312 s | −26,96 LUFS | −2,75 dBTP | 64 % | 0,52 s |
| 33 · wheat harvest | siega.wav | 0,820 s | −17,80 LUFS | −4,90 dBTP | 30 % | 0,72 s |

Las ganancias de la tabla se aplican antes de la distancia y de los controles del mezclador. Las dos azadas comparten un solo intervalo. El ataque se alineó a unos 35 ms y se controlaron los picos al preparar los archivos para conservar el roce con el suelo. Se conservó la caída completa. La [tabla de niveles](pruebas/sonido/niveles.csv) incluye los 46 recursos de esa fase.

## Activación y coste

- La tala manual y la automática pasan por la misma operación en [el ecosistema](../simulation/ecosystem.gd). Solo se envía una caída cuando se obtiene madera. Los golpes de hacha siguen teniendo su propio ritmo.
- [La aldea](../simulation/settlement.gd) emite la azada durante el arado y la siega al entregar el grano de trigo al trabajador. Los trabajos cancelados antes de completar la cosecha no reproducen la siega.
- [La cola](../simulation/sound_events.gd) conserva un candidato por tipo de sonido y da preferencia al personaje seguido dentro del radio audible. [El mezclador](../render/soundscape.gd) reutiliza los seis reproductores de efectos e inicia como máximo dos sonidos de oficios por tanda. Si coinciden muchos trabajos se omiten los sobrantes para evitar que se oigan tarde.
- Las cuatro muestras son WAV mono de 16 bits a 32 kHz. Suman 412.088 bytes en disco y se cargan al iniciar. La simulación no lee archivos ni busca trabajadores adicionales para decidir qué reproducir. Los intervalos usan tiempo real a todas las velocidades. Al pausar, mirar el Atlas o alejar la cámara se descartan los avisos de trabajo pendientes.

## Comprobaciones

En [5.200 pasos de simulación](pruebas/sonido/1648/work_audio.txt) hubo 24 avisos de caída, 32 de azada y tres de siega de trigo. Las dos cosechas de cebada no dispararon siega. La partida terminó con el mismo estado serializado con y sin avisos. Se comprobó también que intentar talar dos veces el mismo árbol solo emite una caída. En una ráfaga de 3.000 avisos de mil trabajadores quedaron tres candidatos y se iniciaron dos voces. La [prueba agrícola](pruebas/sonido/1648/agriculture.txt) verificó cosecha, siembra y balance de recursos.

La [captura de oficios](pruebas/sonido/1648/campo.txt) reprodujo las cuatro muestras a través de los canales de Godot con el resto de grupos silenciados. Se verificaron la alternancia, el tiempo mínimo entre repeticiones, la pausa, el zoom mundial y el control de Oficios. El pico de la captura fue 0,156 sobre 1. La [prueba general](pruebas/sonido/1648/mezcla.txt) incluyó ambientes, herramientas, música, batalla y el menú de volumen. Su pico fue 0,404 sobre 1.

## Medición a ×5

Se usó el ejecutable de Windows x64 de la 16.4.8, una RTX 2050, Vulkan Forward+, una ventana de 1.536 × 864 y un valle de 192 m con semilla 31415. Se midieron dos perfiles aislados, primero nuevos y luego con sus cachés. Había otra instancia del juego abierta durante las pruebas. Los parámetros del motor fueron `--audio-driver Dummy -- --benchmark=12 --seed=31415 --size=192 --benchmark-village=5`, añadiendo `--sin-audio` en los controles. Ese controlador evita emitir sonido por los altavoces durante la medición. La captura del mezclador de la prueba anterior se hizo aparte con salida de audio real.

| Perfil | FPS medios | Fotograma p95 | Máximo | Gestión de audio por fotograma |
|---|---:|---:|---:|---:|
| [Nuevo con audio](pruebas/sonido/1648/aldea-con.json) | 168,42 | 7,69 ms | 3.145,88 ms | 0,027 ms |
| [Nuevo sin audio](pruebas/sonido/1648/aldea-sin.json) | 225,06 | 7,12 ms | 21,93 ms | 0 ms |
| [Repetición con audio](pruebas/sonido/1648/aldea-con-caliente.json) | 222,35 | 6,98 ms | 22,65 ms | 0,023 ms |
| [Repetición sin audio](pruebas/sonido/1648/aldea-sin-caliente.json) | 239,04 | 6,68 ms | 22,07 ms | 0 ms |

Los cuatro efectos aparecen entre las dos ejecuciones con audio. En la primera hubo un fotograma de 3,15 s. El contador incluyó ese pico y registró 14 s. Su causa no se aisló. Con caché, ambas pruebas midieron 12 s, alcanzaron el paso 5606 y terminaron con once habitantes. No se reprodujo la pausa larga. El tiempo de gestión mide el método de actualización del mezclador en el hilo principal. Quedan fuera el trabajo interno del motor de audio y la preparación de los eventos en la simulación. Son ensayos breves en una aldea pequeña. El ensayo de 1.000 trabajadores verifica la agrupación, no los FPS de una ciudad de ese tamaño.

Para repetir las pruebas desde la raíz del proyecto, usa las órdenes de Godot que figuran al final de esta guía con un perfil de prueba y añade `godot --path . --resolution 1536x864 --script res://tests/harvest_audio.gd`. La captura de los cuatro efectos se guarda en `build/lab/1648/campo.wav`. [El preparador](../tools/prepare_audio.cjs) usa las 26 grabaciones originales identificadas por contenido y deja fuera del repositorio los MP3.

# Fase 16.4.6 · El sonido del valle

**Configuración → Audio → Sonido** abre el mezclador. Arrastra una barra o pulsa en un punto de la escala. **Silenciar** conserva los valores. **Restablecer** recupera los niveles iniciales. El juego escribe los ajustes en `user://sonido.cfg`, al margen de las partidas y del volumen de Windows.

![Mezclador dentro del valle](pruebas/sonido/mezclador.png)

## Recorrido

1. En **Configuración → Vista → Panorámica** se oye el viento. Acércate a los árboles y sigue el río hacia un salto. Los pájaros de la ribera ceden espacio a la cascada.
2. En **Mundo → Entorno → Día / noche**, escucha el cambio a insectos y agua sin pájaros. Acerca la cámara a una fogata. La corriente baja para que se distingan las brasas.
3. Sigue a un leñador, un cantero o un constructor. El sonido se origina cuando trabaja. Los pasos entre hojas corresponden a animales en movimiento. El sonido de la tala manual se dispara después de obtener madera.
4. Abre **Configuración → Batallas → Dos guerras**, reanuda y visita un frente. La música entra al acercarte. Se desvanece al salir del combate y tiene un intervalo mínimo de dos minutos. Una única pieza cubre las guerras simultáneas.
5. La pausa y el Atlas reducen el ambiente y detienen los efectos de trabajo. El cambio de partida limpia la cola y los reproductores. El audio conserva el tono y la duración de las acciones a ×5.

## Banco de sonidos

El banco procede de las 22 grabaciones aportadas para las etapas 1 y 2. Se incluyen ocho ambientes en bucle y una pieza musical en Ogg Vorbis estéreo a 44,1 kHz. Los otros 33 recursos son cortes WAV mono de 16 bits a 32 kHz. Los MP3 originales permanecen fuera del repositorio. Las cinco tomas meteorológicas se incorporaron en la fase 16.5.3. Las dos de animales de corral siguen en reserva.

| Origen del catálogo | Recurso en el juego | Cuándo se oye |
| --- | --- | --- |
| 01 | amanecer | Aves del bosque con luz diurna |
| 02, 03 | ulula, claro | Llamadas aisladas en arboledas |
| 04, 06 | corriente, ribera | Agua neutra o agua con aves según la luz y el bosque |
| 05, 08 | noche, grillo | Insectos continuos y respuestas espaciadas |
| 09, 27 | vuelo, alas | Detalles de vuelo al máximo acercamiento |
| 11, 13 | rana, hojas | Orillas nocturnas tranquilas y pisadas de fauna |
| 12, 29 | tabla, sierra, remate | Construcción de madera, muelle, barco o puente |
| 14, 15 | incendio, fogata | Incendios grandes, focos pequeños y brasas de la aldea. [Mezcla desde la 16.5.2](INCENDIOS-16.5.2.md) |
| 16, 17 | yunque, piedra | Equipo, cantera, cimientos y obra pública |
| 18 | guerra | Entrada musical de un frente cercano |
| 24, 28 | astilla, hacha | Diez variantes para la tala |
| 25, 26 | cascada, viento | Desnivel del río y vista lejana |

[Mediciones del banco actual](pruebas/sonido/niveles.csv). Se eliminaron graves residuales y se ajustaron la ganancia y los transitorios. Los cruces de los bucles se prepararon antes de importar. Se comprobó el pico verdadero al volver a decodificar cada archivo. El mayor fue −2,04 dBTP. En las muestras breves se añadieron 420 ms de silencio únicamente para la medición de sonoridad. El limitador del bus general queda a −1 dB.

Para repetir la preparación a partir de las descargas originales, usa Node.js con FFmpeg en el PATH y ejecuta `node tools/prepare_audio.cjs "ruta de los MP3"`. El script identifica cada fuente por su contenido, genera de nuevo los cortes en `audio/` y actualiza la tabla de niveles. Después ejecuta `godot --headless --path . --import`.

## Rendimiento

El mezclador carga los recursos al inicio. La simulación comunica el trabajador más cercano de cada tipo de trabajo y da prioridad al personaje seguido. La cola transitoria admite seis tipos de impacto y descarta los lejanos. La reproducción ocurre en el hilo principal. La búsqueda de ambientes se hace unas cinco veces por segundo, con nueve sectores de árboles, los cauces y los focos de fuego. Para los pasos de fauna se rota una muestra de hasta 48 animales por consulta.

Se reutilizan cuatro reproductores de ambiente, seis de efectos próximos, uno de música y uno de interfaz. El combate conserva su grupo de ocho voces sintéticas y su control independiente. Los incendios usan la grabación en lugar del efecto de fuego anterior. El límite de voces no afecta a la población, la calidad visual ni la velocidad de simulación.

Se probó el ejecutable Windows x64 con Godot 4.6.3, Vulkan Forward+, RTX 2050, ventana de 1536 × 864 y resolución lógica de 768 × 432. Cada ensayo duró unos ocho segundos a ×5 con la semilla 31415. La columna Mezclador mide la gestión del nuevo sonido en el hilo principal, incluido el arranque de las voces y los fundidos. Quedan fuera la mezcla interna de Godot, la decodificación y el envío de eventos desde la simulación.

| Ensayo | FPS medios | Tiempo de fotograma p95 | Pasos/s | Mezclador por fotograma |
| --- | ---: | ---: | ---: | ---: |
| [Dos frentes · con audio](pruebas/sonido/frentes-con.json) | 84,25 | 20,28 ms | — | 0,056 ms |
| [Dos frentes · sin audio](pruebas/sonido/frentes-sin.json) | 29,97 | 72,43 ms | — | 0,000 ms |
| [1.000 refuerzos · con audio](pruebas/sonido/mil-con.json) | 7,74 | 193,82 ms | 22,31 | 0,201 ms |
| [1.000 refuerzos · sin audio](pruebas/sonido/mil-sin.json) | 8,21 | 175,38 ms | 23,69 | 0,000 ms |

**Límite observado.** Con 500 refuerzos por bando, el juego todavía presenta tirones en ambas configuraciones. La simulación consumió 104,39 ms por fotograma con audio y 99,79 ms sin él. Los frentes de guerra son el primer candidato para optimizar. El número de supervivientes y de pasos completados varió entre las dos ejecuciones.

Se registró una ejecución por configuración de esta compilación con otros procesos activos. Los FPS de dos frentes variaron mucho entre arranques. Estos ensayos cortos permiten estimar el coste del mezclador en el hilo principal. Para atribuir diferencias de FPS al sonido harían falta más repeticiones bajo carga estable.

## Comprobaciones

- En la [escena con captura de audio](pruebas/sonido/escena.txt) se abrió el ejemplo de dos guerras y se muestreó el bus del juego después del limitador. Se escucharon viento, cascada, ribera de día y de noche, fogata, hacha, cantera, taller y frente de guerra. El pico de esa grabación fue 0,397 sobre 1. La captura recorre posiciones de prueba con cambios rápidos de cámara. El volumen de Windows queda intacto.
- La misma escena comprueba la entrada de la música, el intervalo de repetición, la extinción del incendio, las voces agrupadas, la pausa, el modo de Atlas y los controles de **Configuración → Audio → Sonido** por clic. También guarda y vuelve a leer el volumen en un perfil aislado.
- En la [prueba de oficios](pruebas/sonido/oficios.txt) dos copias de la partida avanzaron 80 pasos, una con eventos sonoros y otra sin ellos. La simulación produjo estados idénticos byte por byte. La prueba distingue los materiales y verifica la preferencia del trabajador seguido entre 1.000 candidatos.
- La [prueba de velocidades](pruebas/sonido/velocidad.txt) comparó 180 pasos a cada velocidad de ×1 a ×5, incluyendo equipo, heridas y reservas.

Para repetir las pruebas en Windows usa un perfil temporal. La escena gráfica guarda una captura del mezclador y escribe el audio de prueba en `build/lab/audio/mezcla.wav`. La variable de entorno se cambia solo dentro de esta sesión de PowerShell y se repone al terminar.

```powershell
$previo = $env:APPDATA
try {
    $env:APPDATA = Join-Path $PWD 'build/lab/audio/perfil-prueba'
    New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
    godot --headless --path . --script res://tests/work_audio.gd
    godot --headless --path . --script res://tests/strategy_speed.gd
    godot --path . --resolution 1280x720 --script res://tests/sound_scene.gd
    $exe = Join-Path $PWD 'build/CuencaDelAmbar.exe'
    foreach ($nombre in 'frentes-con','frentes-sin','mil-sin','mil-con') {
        $env:APPDATA = Join-Path $PWD "build/lab/audio/$nombre"
        New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
        $opciones = @('--resolution','1536x864','--position','-5200,-5200','--','--benchmark=8')
        if ($nombre.StartsWith('mil')) { $opciones += '--benchmark-legion=1000' }
        else { $opciones += '--benchmark-strategy=5' }
        if ($nombre.EndsWith('sin')) { $opciones += '--sin-audio' }
        Start-Process -FilePath $exe -ArgumentList $opciones -WindowStyle Hidden -Wait
    }
} finally {
    $env:APPDATA = $previo
}
```

En las pruebas comparativas se usaron procesos consecutivos y carpetas separadas. El motor escribe `bench-60.json` en la carpeta de datos del juego, por lo que conviene guardar el informe después de cada ejecución.
