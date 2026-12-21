# Fase 9 · Gobiernos, reinos y fronteras

Estas reglas describen la fase 9. Desde la [fase 10](GUERRAS.md) las uniones pueden romperse por independencia o conquista.

![Ámbar y Sauceda comparten corona](pruebas/reinos/reinos.png)

## Visitar el reino con el ratón

1. En la [barra superior](pruebas/reinos/menu.png), abre **Partida → Ejemplo de reinos**. El juego guarda el mundo activo y crea una copia del [ejemplo de la semilla 31415](../examples/reinos.sav). Los 54 habitantes y las relaciones proceden de 41 400 pasos de simulación. El valle se abre en pausa al comenzar el año 116.
2. Abre **Reinos** y elige una pestaña o un estandarte. En Ámbar gobierna Elsa. En [Sauceda](pruebas/reinos/sauceda.png), Luis representa al concejo y el botón de la corona conduce a Elsa. [Olmeda](pruebas/reinos/diplomacia.png) es independiente. Pulsa un retrato para [seguir a la persona y ver su familia](pruebas/reinos/gobernante.png).
3. Usa las flechas para recorrer la [crónica](pruebas/reinos/cronica.png). **Ver fronteras** abre la novena capa del atlas. Pasa el puntero por el territorio para ver la autoridad y la aldea que aporta la influencia. Haz clic en el mapa para viajar hasta allí.
4. El triángulo reanuda la simulación y el botón contiguo cambia la velocidad. **Partida → Cargar, copiar o crear** permite regresar al mundo anterior. Los atajos siguen disponibles, entre ellos **K** para Reinos y **F7** para crear la copia.

## Cómo se organiza la población

Cada aldea fundada tiene un nombre, un pueblo, una insignia y un concejo. Los albares, sálvaros y olmedanos se identifican por el sol, la hoja y el árbol. La aldea conserva su identidad local cuando pasa a usar el estandarte del reino. Un solar al que todavía viajan los colonos espera a que lleguen para elegir representante.

El [sistema de gobierno](../simulation/realms.gd) elige entre adultos residentes. Suma los conocimientos de los seis oficios, hasta 50 puntos por edad y hasta 30 por viajes. En un empate prevalece el menor identificador global. El concejo renueva el cargo cada ocho años, con reelección posible. Ante una muerte o un cambio de residencia, el relevo se resuelve en el mismo paso. Sin adultos elegibles, el cargo permanece vacante.

La sede de la corona se elige por población al constituirse el reino. Si hay empate prevalece el primer asentamiento de la pareja. Si ya existe una corona, conserva la sede. Su titular gobierna mientras viva y siga residiendo en la capital. Los hijos adultos residentes tienen prioridad en la sucesión, según el mismo criterio de méritos. En su ausencia se hace una elección abierta. Las demás aldeas siguen eligiendo a sus portavoces. Las personas mantienen sus tareas y patrimonio.

## Diplomacia y acuerdos

La relación bilateral entre aldeas va de −100 a 100. Un trueque completo añade 10 puntos y una mudanza terminada añade 6 por hogar. La fundación y las salidas canceladas no conceden puntos. Una vez al año, tras tres años sin trato, la reputación se acerca un punto a cero. Si ambas comunidades disponen de menos raciones libres que la mitad entera de su población, pierden cinco puntos en su lugar.

| Condición | Efecto |
|---|---|
| −15 o menos | Rivalidad y menor prioridad comercial |
| 18 o más | Pacto comercial y preferencia de mercado |
| 36 o más | Alianza y comienzo de la cuenta de estabilidad |
| 60 o más, cuatro trueques y al menos cinco años consecutivos de alianza | Unión al revisar el año si ambas aldeas tienen casa comunal y hay titulares en las dos sedes |

Los mercados alternan rondas preferentes con rondas abiertas. La oferta, el comprador, la capacidad libre y la disponibilidad del mercader se comprueban igualmente. Se conservan los depósitos, las reservas y los viajes físicos de [Aldeas](ALDEAS.md). Una primera variante que aceleraba los viajes retrasó la tercera fundación de la semilla 31415. La versión publicada mantiene los plazos y elige entre ofertas viables. Olmeda volvió a fundarse en el paso 30 422.

## Influencia territorial

![Atlas de Ámbar y Olmeda](pruebas/reinos/atlas.png)

La [influencia](../world/territory.gd) parte de cada plaza habitada, crece con residentes y edificios terminados y recibe un refuerzo por pertenecer a un reino. Se propaga en ocho direcciones con coste adicional por diagonales, pendientes y densidad forestal. Se detiene en agua y terreno intransitable. Cada celda corresponde a la aldea que llega con más influencia restante. Al agrupar por capital desaparecen las fronteras interiores. El gris representa suelo sin reclamar.

La capa se calcula al abrirla con la simulación en pausa y se descarta al cerrar el atlas. Las fronteras son de influencia civil. No bloquean el paso ni transfieren inventarios. Los acuerdos se miden por pareja de aldeas. La unión política es permanente en esta entrega. Quedan pendientes las secesiones, los ejércitos y las conquistas. Siguen vigentes tres aldeas, 24 habitantes y 24 herramientas fabricadas por aldea, y un viaje regional simultáneo.

## Resultados en Godot 4.6.3

| Semilla | Años simulados | Habitantes finales por aldea | Trueques | Personas trasladadas después de la fundación |
|---|---:|---|---:|---:|
| [31415](pruebas/reinos/valle-31415.txt) | 300 | 24, 24, 23 | 54 | 25 |
| [31416](pruebas/reinos/valle-31416.txt) | 150 | 23, 22, 9 | 23 | 8 |
| [414](pruebas/reinos/valle-414.txt) | 150 | 23, 20 | 20 | 7 |
| [42](pruebas/reinos/valle-42.txt) | 150 | 23, 21 | 17 | 7 |
| [8765](pruebas/reinos/valle-8765.txt) | 150 | 24, 22, 9 | 28 | 14 |

Los cinco mundos formaron el mismo núcleo político, Ámbar y Sauceda. Olmeda siguió independiente en los tres donde apareció. Se completaron 142 trueques y 61 traslados posteriores. Cada 20 pasos se comprobaron recursos, población, parentesco, propiedad, residencia, gobernantes y capitales. Los picos de paso en los ensayos simultáneos sin renderizado llegaron a 119,25 ms. La rivalidad se verificó en un [ensayo controlado](pruebas/reinos/reglas.txt), junto con reconciliación, sucesión y vacante por mudanza. No apareció en las crónicas finales de estas cinco semillas.

- [Guardado político](pruebas/reinos/guardado.txt). La migración mantuvo el modelo previo byte a byte al excluir el bloque político nuevo. El estado restaurado reprodujo las fronteras y los 1 200 pasos posteriores. Se rechazaron cinco alteraciones de datos. La crónica conserva los últimos 80 acontecimientos.
- [Guardado en viaje](pruebas/reinos/viajes.txt). Se comprobaron fundación, mudanza, trueque, la tercera aldea y 160 pasos de continuidad en cada punto.
- [Prueba gráfica](pruebas/reinos/escena.txt). Se usaron clics en la barra superior, ejemplos independientes, las nueve capas del atlas, el acceso desde Sauceda a la reina y el seguimiento de la portavoz de Olmeda. Tras avanzar 50 pasos y cargar, hubo cero píxeles diferentes entre la [vista original](pruebas/reinos/reinos.png) y la [restaurada](pruebas/reinos/restaurado.png) a 768 × 432. El [ejecutable de Windows](pruebas/reinos/reinicio.txt) conservó el guardado en dos procesos con perfil aislado.
- También pasaron [agricultura](pruebas/reinos/farm_save.txt), [continuidad y fauna](pruebas/reinos/continuity.txt), [generador clásico](pruebas/reinos/legacy.txt) y [regresión general](pruebas/reinos/check.txt).

## Rendimiento en Windows x64

[Medición del ejecutable](pruebas/reinos/bench-31415.json) en Forward+ y Vulkan con RTX 2050, vista de Reinos, cámara en movimiento, tres aldeas, 60 animales y velocidad ×4. El ejemplo pasó de 54 a 52 habitantes. Tras dos segundos de calentamiento se midieron 12 257 cuadros en 30 segundos sin limitador. Media de 408,51 FPS, p95 de 3,79 ms, p99 de 5,22 ms y máximo de 21,34 ms. Un cuadro superó 16,67 ms. Godot informó de 101,46 MiB de memoria de vídeo.

| [Muestreo de hardware](pruebas/reinos/hardware-31415.csv) | Media | Máximo |
|---|---:|---:|
| CPU del proceso normalizada | 10,19 % | 12,22 % |
| RAM del proceso | 570,11 MiB | 590,10 MiB |
| Uso de GPU | 71,62 % | 88 % |
| VRAM total de la tarjeta | 478,22 MiB | 492 MiB |
| Temperatura de GPU | 59,62 °C | 64 °C |
| Zona térmica TZ01 | 74,85 °C | 80,10 °C |

Las muestras incluyen la carga inicial y el uso global de la tarjeta. Windows no identificó una temperatura específica del procesador. Esta prueba breve excluye autoguardado, sesiones largas con renderizado y poblaciones de cientos o miles de personas.

## Repetir desde PowerShell

Las pruebas generan archivos en `build/lab` y `docs/pruebas/reinos`. La opción `--example` regenera la muestra jugable desde el resultado del ensayo de guardado. Para revisar una muestra ya creada se puede omitir esa opción.

```powershell
$godot="$HOME\Desktop\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe"
New-Item -ItemType Directory -Path build/lab -Force | Out-Null
.\tests\realms.ps1 -Godot $godot
foreach ($test in 'realm_rules','realm_save','route_save','farm_save','legacy','continuity','check') {
    & $godot --headless --path . --script "res://tests/$test.gd" | Out-String
}
& $godot --path . --borderless --resolution 1280x720 --script res://tests/realm_scene.gd -- --example | Out-String
& $godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe | Out-String
.\tests\restart.ps1 -Realms
.\tests\medir_geografia.ps1 -Realms -Seconds 30 -Seeds @(31415)
```
