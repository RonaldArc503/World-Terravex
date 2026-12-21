# Fase 16.4.1 · Murallas y movimiento de tropas

## Qué cambia al jugar

Abre **Partida → Dos guerras**, reanuda la simulación y visita Olmeda desde **Aldea → Caminos y murallas**. Los dos caminos pasan muy cerca. Al completarse la unión verás un portón con torres y un segundo paso cubierto. Ambos mantienen sus propios accesos.

![Los dos caminos de Olmeda bajo la defensa de piedra](pruebas/muros/olmeda.png)

- Al proyectar un segundo acceso, la aldea busca una unión desde el extremo de una de sus alas hasta el otro tramo. Si no encuentra un trazado seguro, aplaza la ampliación. La unión forma parte de la obra de madera y de su posterior refuerzo de piedra.
- La búsqueda admite hasta 40 metros de unión y un cruce de camino de hasta cuatro casillas. El muro reserva suelo, respeta las distancias a campos y edificios, y deja paso bajo los cruces. La aldea descarta trazados que aíslen terreno accesible.
- Los dos extremos pueden tener torres. Cuando dos accesos distan menos de ocho metros comparten un solo portón principal. En las partidas con tres accesos se conserva el rastrillo intermedio bajo un dintel. Los arqueros solo ocupan torres existentes.
- Las aldeas anteriores revisan sus tramos cada 90 pasos de simulación fuera de un asedio. La adaptación conserva sus accesos, daño, inversiones y obras en curso. Un río, un edificio o una pendiente sin alternativa pueden impedir la unión. No hace falta reiniciar el mundo.

## Por qué se detenían las tropas

La columna esperaba al último soldado. Después, la simulación de combate situaba al grupo en una formación distinta de las casillas de marcha. Al terminar la batalla, el asedio y la ocupación seguían avanzando en el calendario mientras dejaban quietas las figuras. Al retirarse, los soldados recuperaban la casilla antigua.

Ahora la vanguardia puede combatir al llegar. El resto se incorpora a pie y solo cuenta al alcanzar el frente. Durante el asedio siguen los movimientos, los disparos y los ataques. Al capitular, se despeja la entrada, la guarnición retrocede y los ocupantes toman puestos cerca de la plaza. Cada superviviente comienza el regreso desde su última posición en tierra.

En grupos grandes, el intervalo de decisión podía coincidir siempre con el turno de retroceder. Espadachines y arqueros pueden abrir espacio y preparar su ataque en la misma decisión. Los soldados caídos o en repliegue dejan de ocultar a otros adversarios en la búsqueda por proximidad.

[Combate en Sauceda](pruebas/muros/combate.png) · [32 pasos después](pruebas/muros/avance.png)

## Comprobaciones

| Prueba | Resultado |
| --- | --- |
| [Uniones](pruebas/muros/uniones.txt) y [defensa](pruebas/muros/reglas.txt) | Obstáculos, caminos, extremos, coste de la obra, cimientos, guardado y rechazo de tramos discontinuos. |
| [Obras autónomas](pruebas/muros/obras.txt) | 16 138 pasos, dos campañas, construcción, intercepción, reapertura y reparación. |
| [Movimiento de tropas](pruebas/muros/movimiento.txt) | En 520 pasos de Dos guerras se midieron 10 374 desplazamientos, 160 ataques y 16 salidas del combate. El mayor desplazamiento observado fue de 0,531 m por paso. |
| [Campaña](pruebas/muros/guerra.txt) | Ocho guardados, desde la reunión hasta el cambio de soberanía. Cada copia coincidió al recuperarla y tras 640 pasos adicionales. |
| [Velocidades](pruebas/muros/velocidades.txt), [ejército](pruebas/muros/ejercito.txt) y [diplomacia](pruebas/muros/diplomacia.txt) | Mismo estado a ×1, ×2, ×3, ×4 y ×5, con comprobaciones de equipo, reservas y alianzas. |
| [Formaciones](pruebas/muros/formaciones.txt) | Hubo contacto de 20 a 1 000 soldados. El ensayo aislado con 1 000 midió 32,53 ms de media por paso táctico, por encima de los 20 ms disponibles a ×5. |
| [Escena](pruebas/muros/escena.txt) y [Windows](pruebas/muros/reinicio.txt) | Cambio de detalle, guardado, dos aperturas y cierres con el mundo en pausa y coincidencia de los datos manuales y automáticos. |

Para repetir las pruebas específicas con Godot 4.6.3 desde la raíz del proyecto, ejecuta los siguientes comandos. La prueba de Windows usa la partida de prueba que genera la escena.

```powershell
godot --headless --path . --script res://tests/curtains.gd
godot --headless --path . --script res://tests/field_motion.gd
godot --headless --path . --script res://tests/forts.gd
godot --headless --path . --script res://tests/strategic_war.gd
godot --path . --script res://tests/curtain_scene.gd
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
.\tests\restart.ps1 -Walls
```
