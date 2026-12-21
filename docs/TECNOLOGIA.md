# Fase 11 · Investigación, armas, armaduras y bajas

![Arsenal de Ámbar con cuatro lanzas y cuatro corazas en uso](pruebas/tecnologia/arsenal.png)

## Acompañar al ejército de Ámbar

1. Abre **Partida → Ejemplo de tecnología**. Se guarda tu mundo y se abre una copia en pausa en el año 231. Selecciona Ámbar u Olmeda para comparar sus arsenales.
2. En **Ejércitos**, pulsa **Seguir a Fran** y reanuda el tiempo. Cuatro habitantes de Ámbar llevan lanzas y corazas. Verás su equipo en el mapa y en la ficha de seguimiento.
3. Sin intervenir, la batalla termina en unos 37 segundos a ×1. Olmeda resiste por 85 a 72. Fran y Nora mueren. Dos supervivientes emprenden el regreso. Consulta **Reinos → Gobierno** para leer la crónica y **Tecnología** para ver el inventario y el último caído.

[Marcha](pruebas/tecnologia/marcha.png) · [Defensa de Olmeda](pruebas/tecnologia/defensa.png) · [Resultado](pruebas/tecnologia/resultado.png) · [Crónica](pruebas/tecnologia/cronica.png)

## Cómo aprende cada aldea

**Aldea → Tecnología** muestra el avance de los proyectos. Una vez construida la casa comunal, los adultos eligen un proyecto a la vez. Cada año aportan conocimientos según su experiencia profesional y las lecciones impartidas. Una reserva de grano inferior al número de habitantes favorece la agricultura. Las relaciones negativas dan prioridad a la defensa. Cada comunidad conserva sus descubrimientos aunque cambie de reino.

| Avance | Condición adicional | Efecto |
|---|---|---|
| Talla de sílex | La piedra almacenada aumenta su prioridad | Permite fabricar lanzas |
| Ensamblaje | Talla de sílex | Permite fabricar corazas de madera |
| Surcos de riego | — | Suma 20 puntos porcentuales al ritmo de trabajo agrícola |
| Poleas | — | Suma 25 puntos porcentuales al trabajo de carga y entrega |
| Formaciones | Ensamblaje y al menos dos piezas fabricadas de cada tipo | Suma dos puntos de fuerza y reduce cuatro puntos porcentuales el riesgo de morir |

## Taller y combate

Un trabajador con oficio se desplaza al almacén y ocupa el taller durante la fabricación. Una lanza cuesta dos unidades de madera y una de piedra. Una coraza cuesta cuatro de madera. Se respetan las reservas para construcción y se comprueba el stock al terminar. Si faltan materiales, el encargo se cancela sin generar equipo. [Raúl trabajando en la primera lanza](pruebas/tecnologia/taller.png).

Cada aldea mantiene hasta seis piezas de cada tipo, contando las entregadas. La lanza suma cuatro puntos de fuerza. La coraza suma dos y reduce a la mitad el riesgo de muerte antes de aplicar la mejora de formaciones. Un combatiente sin equipo puede participar. Los defensores devuelven el equipo al terminar el combate y los atacantes, al regresar. Las piezas de los caídos se pierden y reponerlas requiere nuevos materiales.

![Soldados equipados durante la defensa de Olmeda](pruebas/tecnologia/batalla.png)

Solo corren peligro los combatientes presentes cuando hay defensores en la plaza. El riesgo base es del 12 % para el vencedor y del 36 % para el vencido. Una lanza en el bando contrario añade ocho puntos porcentuales. La tirada depende de la semilla, el inicio de la batalla y la identidad de cada persona. Volver a cargar la misma batalla conserva su resultado.

Para limitar el impacto en comunidades de hasta 24 habitantes, pueden morir como máximo dos combatientes por bando en cada batalla. Se excluyen del reclutamiento los embarazos y sus parejas. Se conservan los registros familiares de los fallecidos. Las viviendas y herramientas siguen las reglas de herencia, se reorganizan los hogares y se revisa la sucesión política. [Compatibilidad y guardado](PARTIDAS.md).

## Cinco simulaciones desde cero

| Semilla | Años | Aldeas | Guerras | Bajas | Lanzas fabricadas | Corazas fabricadas |
|---|---:|---:|---:|---:|---:|---:|
| [31415](pruebas/tecnologia/valle-31415.txt) | 300 | 3 | 6 | 8 | 26 | 26 |
| [31416](pruebas/tecnologia/valle-31416.txt) | 180 | 2 | 1 | 1 | 13 | 13 |
| [414](pruebas/tecnologia/valle-414.txt) | 180 | 2 | 1 | 2 | 14 | 14 |
| [42](pruebas/tecnologia/valle-42.txt) | 180 | 2 | 4 | 3 | 15 | 15 |
| [8765](pruebas/tecnologia/valle-8765.txt) | 180 | 3 | 6 | 4 | 21 | 21 |
| **Total** | **1.020** | **12** | **18** | **18** | **89** | **89** |

Las doce comunidades completaron los cinco avances. Se perdieron 18 lanzas y 18 corazas. Los balances incluyen el material de todas las piezas fabricadas, también las perdidas. Los cinco ensayos terminaron sin errores de inventario, población, propiedad, gobierno ni campaña.

### Persistencia y rendimiento

- [Guardado de tecnología](pruebas/tecnologia/guardado.txt). La partida de la fase 10 conservó sus datos al migrar. Se compararon 640 pasos posteriores a cada restauración durante investigación, fabricación, marcha equipada, batalla y bajas. Se rechazaron una asignación duplicada y un progreso imposible.
- [Escena gráfica](pruebas/tecnologia/escena.txt) y [campaña anterior](pruebas/tecnologia/escena_guerra.txt). Se comprobaron la fabricación, la selección de aldeas, el seguimiento, la desaparición de los caídos, las criaturas y la restauración del estado y de la pestaña. El [ejecutable de Windows](pruebas/tecnologia/reinicio.txt) conservó el guardado en pausa al reiniciar.
- También se probaron [agricultura](pruebas/tecnologia/farm_save.txt), [oficios](pruebas/tecnologia/trade_rules.txt), [rutas](pruebas/tecnologia/route_save.txt), [gobiernos](pruebas/tecnologia/realm_save.txt), [campañas](pruebas/tecnologia/campana.txt), [continuidad](pruebas/tecnologia/continuity.txt) y [formato antiguo](pruebas/tecnologia/legacy.txt).
- [Rendimiento de Windows](pruebas/tecnologia/bench-31415.json). En 30 segundos a ×4 con giro y zoom, resolución interna de 768 × 432 y RTX 2050, se registraron 11.544 imágenes, 384,77 FPS de media, 4,16 ms en el percentil 95 y 5,94 ms en el 99. El motor indicó 104,61 MiB de memoria de vídeo. Es una medición breve de la partida de ejemplo.
- [Muestreo del equipo](pruebas/tecnologia/hardware-31415.csv), incluido el arranque. El proceso promedió 10,03 % de CPU y 578,05 MiB de RAM residente. La GPU promedió 67,44 % de uso y alcanzó 63 °C y 493 MiB para toda la tarjeta. La zona térmica TZ01 llegó a 76,1 °C. Ese sensor no identifica la temperatura interna de la CPU.

### Reproducción en PowerShell

Desde la raíz del proyecto con Godot 4.6.3 en el PATH y sus plantillas de Windows instaladas. La opción `--example` actualiza la partida de muestra. El último ensayo requiere los contadores de Windows y `nvidia-smi`.

```powershell
$godot = (Get-Command godot).Source
New-Item -ItemType Directory -Force build/lab | Out-Null
.\tests\realms.ps1 -Tech -Years 180 -Godot $godot
& $godot --headless --path . --script res://tests/tech_save.gd | Out-String
& $godot --path . --borderless --resolution 1280x720 --script res://tests/tech_scene.gd -- --example | Out-String
& $godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe | Out-String
.\tests\restart.ps1 -Tech
.\tests\medir_geografia.ps1 -Tech -Seconds 30 -Seeds @(31415)
```
