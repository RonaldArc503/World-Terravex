# Fase 10 · Ejércitos, conquistas e independencia

Esta página describe la versión histórica. La [fase 11](TECNOLOGIA.md) añade equipo fabricado y bajas permanentes a las campañas.

![La expedición sale de Ámbar](pruebas/guerras/marcha.png)

## Ver una conquista

1. Abre **Partida → Ejemplo de guerra**. Se guarda tu mundo y comienza una copia independiente en pausa en el año 147. Sauceda se separó de Ámbar en el año 139.
2. Pulsa **Seguir a Sofía** y reanuda la partida con el triángulo de la barra superior. Cinco habitantes de Ámbar marchan hacia Sauceda. Dos vecinos acuden a defenderla.
3. Sin intervenir, la batalla termina al cabo de unos 34 segundos a ×1. Ámbar gana por 50 a 43 en el año 148. Consulta **Reinos → Ejércitos → Ver fronteras** y compara el mapa [antes](pruebas/guerras/antes.png) y [después](pruebas/guerras/despues.png).
4. Para recuperar el mundo anterior usa **Partida → Cargar, copiar o crear**.

La muestra es una partida de la [fase 9](REINOS.md) que avanzó con las reglas nuevas. En el mismo valle, Olmeda consiguió rechazar un ataque previo. La crónica de Reinos registra los cambios de gobierno y los resultados militares.

![Defensa de la aldea](pruebas/guerras/batalla.png)

## Decisiones de las aldeas

- **Independencia.** Cada año sin expedición militar se revisa la autonomía. Una comunidad de al menos 18 vecinos y siete edificios gana presión para separarse. También influyen la población relativa a la capital, la escasez, el aislamiento comercial y la mala relación. El comercio reciente entre aliados la reduce. Al llegar a 100, con líder y sin tregua pendiente, la aldea se gobierna sola. La reputación con la antigua capital pasa a −55 y comienza una tregua de tres años.
- **Fronteras.** Dos aldeas de dominios distintos pueden disputar una frontera si tienen carretera, están a 78 unidades o menos, ambas tienen al menos 12 habitantes y una alcanza 22. Tres años sin contacto deterioran la relación si no hay acuerdo ni tregua. Con reputación de −15 o inferior se interrumpen los intercambios y mudanzas entre rivales.
- **Levas.** Una capital con líder, casa comunal, al menos 14 habitantes y grano suficiente puede reunir de tres a seis adultos de 18 a 57 años. Se tienen en cuenta sus compromisos, embarazo, energía, hambre y sed. Terminan las tareas pendientes antes de salir. Cada uno carga una unidad real de grano. Si faltan provisiones, se cancela la salida. Hasta cinco vecinos defienden el destino.
- **Batalla.** Tras llegar los atacantes, el combate dura 120 pasos. La fuerza combina energía, viajes y experiencia en tala, minería y construcción. La defensa suma los edificios terminados y los defensores que llegaron a la plaza. El empate favorece a quien defiende. Se consumen las raciones y la expedición regresa a pie. El coste personal es fatiga. En esta fase no hay bajas por combate ni producción de armamento. Los cascos, las lanzas y los escudos son visuales.
- **Conquista.** La aldea vencida y su territorio pasan a la capital vencedora. Se mantienen personas, familias, gobernante local, edificios y almacenes. La autonomía parte de 20. Si cae una capital, las demás aldeas que dependían de ella recuperan su soberanía. Después de una batalla, ambos bandos entran en tregua durante diez años.

Hay una misión regional simultánea entre viajes civiles y militares. La fase 10 admitía tres aldeas de hasta 24 personas. La [fase 12](CULTURAS.md) mantiene tres aldeas y elimina el cupo por aldea. La [fase 13](NAVEGACION.md) permite cuatro aldeas y mantiene las campañas por tierra. El territorio cambia por aldeas completas. [Panel militar](pruebas/guerras/campana.png) · [Resultado](pruebas/guerras/conquista.png) · [Continuidad de las partidas](PARTIDAS.md).

## Colocar criaturas con el ratón

![Menú de criaturas](pruebas/guerras/criaturas.png)

Selecciona **Criaturas** y elige zorro, conejo, ciervo, lobo, jabalí, cabra montés o humano. El [indicador sobre el terreno](pruebas/guerras/colocar.png) señala si el lugar es válido. Cada pulsación del botón izquierdo añade un individuo. La selección sigue activa hasta pulsar **Terminar**, el botón derecho o Esc. Puedes repetir la celda en pausa y los individuos pueden quedar superpuestos hasta moverse.

La fauna necesita suelo transitable. Desde la fase 12 se eliminó el cupo de 10.000 animales y un adulto se integra en la aldea accesible más cercana aunque deba esperar vivienda. Su edad, familia, posición y actividad se conservan al guardar. La intervención no añade alimentos ni materiales.

## Pruebas con Godot 4.6.3

| Semilla y registro | Años | Guerras iniciadas | Conquistas | Independencias |
|---|---:|---:|---:|---:|
| [31415](pruebas/guerras/valle-31415.txt) | 300 | 11 | 7 | 9 |
| [31416](pruebas/guerras/valle-31416.txt) | 180 | 4 | 1 | 2 |
| [414](pruebas/guerras/valle-414.txt) | 180 | 2 | 0 | 1 |
| [42](pruebas/guerras/valle-42.txt) | 180 | 4 | 2 | 3 |
| [8765](pruebas/guerras/valle-8765.txt) | 180 | 4 | 0 | 2 |
| **Total** | **1.020** | **25** | **10** | **17** |

- [Guardado](pruebas/guerras/guardado.txt). Se verificaron 640 pasos posteriores a cada restauración durante movilización, marcha, batalla, regreso, ruptura y conquista. Se rechazaron un defensor de otra aldea y una ración duplicada.
- [Escena gráfica](pruebas/guerras/escena.txt). Diez clics válidos añadieron diez animales, cuatro en la misma celda. Otro clic añadió un adulto. El siguiente aumento de población correspondió a un nacimiento. Se compararon 250 pasos con la copia y los estados completos al volver a abrir las dos partidas. [Reinicio de Windows](pruebas/guerras/reinicio.txt) en dos procesos con perfil aislado.
- Se ejecutaron además las pruebas de [guardados antiguos](pruebas/guerras/legacy.txt), [continuidad](pruebas/guerras/continuity.txt), [agricultura](pruebas/guerras/farm_save.txt), [rutas](pruebas/guerras/route_save.txt), [política](pruebas/guerras/realm_rules.txt) y [gobiernos](pruebas/guerras/realm_save.txt).

### Rendimiento de la exportación de Windows

[Medición de 30 segundos](pruebas/guerras/bench-31415.json) con giro y zoom de cámara a ×4, semilla 31415, RTX 2050, resolución interna de 768 × 432. Terminó con 67 personas y 60 animales. Se registraron 12.302 imágenes, 410 FPS de media, 3,78 ms en el percentil 95 y 5,03 ms en el 99. Es una muestra breve de este escenario.

El [muestreo de hardware](pruebas/guerras/hardware-31415.csv) incluye el arranque. El proceso promedió 9,78 % de CPU y 575,67 MiB de RAM residente. La GPU promedió 68,72 % de uso, con máximos de 61 °C y 432 MiB de VRAM para toda la tarjeta. Godot indicó 102,41 MiB de memoria de vídeo. La zona térmica TZ01 llegó a 75,1 °C. Ese sensor no identifica la temperatura interna de la CPU.

### Reproducir las pruebas

Desde la raíz del proyecto en PowerShell, con Godot 4.6.3 y las plantillas de Windows instaladas. La opción `--example` regenera la partida de muestra. El comando de exportación actualiza el ejecutable local.

```powershell
$godot = (Get-Command godot).Source
New-Item -ItemType Directory -Force build/lab | Out-Null
.\tests\realms.ps1 -Wars -Years 180 -Godot $godot
& $godot --headless --path . --script res://tests/war_save.gd | Out-String
& $godot --path . --borderless --resolution 1280x720 --script res://tests/war_scene.gd -- --example | Out-String
& $godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe | Out-String
.\tests\restart.ps1 -Wars
.\tests\medir_geografia.ps1 -Wars -Seconds 30 -Seeds @(31415)
```
