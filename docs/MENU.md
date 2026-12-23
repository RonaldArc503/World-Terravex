# Barra de herramientas · Cuenca del Ámbar

## Navegar sin cerrar la barra

Puedes activar varias capas seguidas en **Reinos → Territorio**, cambiar de pestaña y volver. El borde dorado identifica las opciones activas. Si abres **Información**, los botones se distribuyen en dos filas para dejar libre la ficha del reino.

Toca fuera de la barra para cerrarla o pulsa **Esc**. Si acabas de elegir una herramienta que necesita un destino, el primer toque en el mundo también la aplica. Si vuelves a navegar por las pestañas, tocar el suelo solo cierra el menú. El zoom, el movimiento de cámara y la pausa mantienen la barra abierta.

[Capas de Territorio](pruebas/reinos4000/territorio.png) · [Información junto al menú](pruebas/reinos4000/informacion.png)

## Inventario previo y destino

Se revisaron las diez entradas y los comandos de `top_menu.gd` y `main.gd`. Las teclas siguen usando el mismo despachador. La barra queda en el orden Mundo, Criaturas, Armas, Reinos, Mapa, Configuración, Pausa/Reanudar y multiplicador.

| Antes | Ahora | Acciones |
|---|---|---|
| Mundo | Mundo · Entorno | Ecosistema, seguir fauna, sembrar manzano, recoger fruta, talar o extraer, día o noche y ciclo solar |
| Mundo · Clima | Mundo · Clima | Automático, despejado, lluvia, tormenta e ir al último rayo |
| Río | Mundo · Entorno y Reinos · Aldeas | Puerto y navegación (0). Las dos entradas llamaban al mismo panel fluvial. No había una herramienta que excavara cauces. |
| Mundo · Prender y apagar | Armas · Naturaleza | Incendiar (F15) y apagar (F16), junto con Rayo |
| Nuevos poderes | Armas · Poderes | [Agujero negro, Bomba Zar, bomba nuclear y Guantelete del Eclipse](IMPACTOS.md) |
| Criaturas | Criaturas | Zorro, conejo, ciervo, lobo, jabalí, cabra montés y humano. Se conservan los recuentos y la colocación repetida |
| Reinos | Reinos · Gobierno | Gobierno, casas y población, guerras, incitar a guerra, paz, diplomacia, ejército y anales |
| Reinos | Reinos · Territorio | Territorios, fronteras, nombres, información, alianzas, enemigos, guerras activas, regiones disputadas y ejércitos |
| Aldea | Reinos · Aldeas | Centrar aldea, aldeas y rutas, seguir viaje, habitantes, familias, oficios, puerto, cultivos y viviendas |
| Aldea | Reinos · Desarrollo | Tecnología, cultura y religión, barrios y defensa, caminos y murallas, molino, establo y mansión |
| Atlas | Mapa | Acceso directo al Atlas (M) |
| Partida | Configuración · Partida | Guardar ahora, cargar, copiar o crear, nueva partida con otra semilla |
| Partida y Reinos | Configuración · Ejemplos y Batallas | Aldeas, reinos, tecnología, culturas, navegación, barrios, molino, guerra, arqueros, asedio, territorial, dos guerras y guerra civil |
| Vista | Configuración · Gráficos y Vista | Pantalla completa, rendimiento, despejar copas, mundo completo, margen exterior y volver al río |
| Vista | Configuración · Audio y Controles | Mezclador con música, ayuda y soltar selección |
| Pausa y velocidad | Dos botones separados | Espacio pausa o reanuda. El selector ofrece ×1 a ×5. G conserva el cambio cíclico |

Mundo conserva las herramientas existentes. Las próximas funciones de terreno se podrán añadir como entradas o pestañas del mismo catálogo.

## Paz

En [Reinos → Gobierno → Paz](pruebas/archipielago/paz.png), elige dos coronas distintas tocando sus nombres o territorios. Si estaban en guerra entre sí, el conflicto termina. Quedan aliadas incluso si las separa el mar. La alianza se guarda y puede dar lugar a un [puente construido por ambos reinos](ARCHIPIELAGO.md). Para salir de la selección, pulsa Esc o haz clic derecho.

## Incitar a guerra

1. Abre [Reinos → Gobierno → Incitar a guerra](pruebas/guerras_ui/menu_guerra.png). Elige primero al atacante por su nombre o territorio. Si tocas una aldea vasalla, eliges la corona a la que pertenece. Puedes cancelar con Esc, clic derecho o pulsando otra vez la herramienta.
2. Elige otra corona. La declaración es inmediata, incluso durante una tregua o un pacto de no agresión. Con el juego pausado, las tropas esperan a que reanudes la simulación. Una pareja ya enfrentada conserva su guerra.
3. Activa **Reinos → Territorio → Guerras** para [ver las flechas en movimiento](pruebas/guerras_ui/guerra.mp4). Cada ruta muestra quién declaró la guerra y a quién. En [este ejemplo](pruebas/guerras_ui/alianza.png), Ámbar ataca a Sauceda y Olmeda interviene contra Ámbar. Al [ocultarlas](pruebas/guerras_ui/oculto.png) la guerra continúa. Para seguir los desplazamientos reales, usa **Ejércitos**.

Los aliados directos, los miembros de un pacto defensivo y los protectores del atacado responden también a las guerras iniciadas por la simulación. Las fuerzas aliadas suman el control de los puntos estratégicos y pueden tomar la plaza juntas.

Una guerra incitada sigue hasta la conquista de una capital o hasta que uses **Paz** entre los contendientes. Si un aliado toma la capital agresora, la victoria corresponde al reino defendido. Cuando una tercera corona conquista a un contendiente, hereda su frente pendiente. Si los dos sucesores ya se enfrentaban, las campañas se unen. El historial de **Gobierno → Guerras** registra al vencedor. Las guerras ordinarias conservan la negociación de paz.

### Ataques simultáneos

Para ordenar dos ataques, pausa el juego, incita a A contra B y repite A contra C. Al reanudar, A envía dos columnas. Se redistribuyen los soldados que todavía se están reuniendo. Quienes ya están en marcha siguen su ruta. Activa **Reinos → Territorio → Ejércitos** y pulsa cada bandera para ver el destino y el estado de la columna.

La guardia apunta al 75 % de los adultos, conservando trabajadores civiles. Se reserva alrededor de una cuarta parte de los soldados para la defensa local. El resto se reparte según el tamaño del ejército de cada rival. Con 1.000 soldados disponibles para marchar, dos rivales iguales reciben 500 cada uno. Si uno triplica al otro, salen grupos de 750 y 250. Cada columna necesita al menos dos soldados aptos. La orden se vuelve a evaluar cada 60 pasos, incluso durante un asedio. Las marchas necesitan una ruta terrestre transitable. El grano disponible se reparte al movilizarse. La escasez afecta a la moral durante el combate.

En la [prueba a ×5 con tres reinos](pruebas/guerras_ui/dos_frentes.mp4), Ámbar reunió 100 soldados entre 134 adultos. Quedaron 25 en casa y salieron 48 a Sauceda y 27 a Olmeda. Ambos rivales contraatacaron. Ámbar conquistó Sauceda en el paso 284 y Olmeda en el 697.

## Uso y extensiones

[Recorrido del juego con sonido](pruebas/menu/recorrido.mp4) · [Barra](pruebas/menu/barra.png) · [Criaturas](pruebas/menu/criaturas.png) · [Naturaleza](pruebas/menu/naturaleza.png) · [Rayo](pruebas/menu/rayo.png) · [Territorio](pruebas/menu/territorio.png) · [Gráficos](pruebas/menu/configuracion.png)

Cada ficha de `render/tool_catalog.gd` define título corto, comando, símbolo y nombre completo opcional. Los iconos de `render/tool_icons.gd` se generan una sola vez por símbolo. El panel reutiliza el despachador del teclado, los sprites de la partida y el mezclador. La rueda y las flechas desplazan la fila cuando supera el ancho disponible. Los recuentos de fauna se actualizan solo mientras se ve su panel. La apertura dura 120 ms y el cierre 85 ms.

En **Armas → Naturaleza**, otro clic en la misma herramienta o Esc la desactiva. Puedes cambiar de poder sin pasar por Esc. La pausa, el zoom, el desplazamiento y la velocidad mantienen la selección.

- **Rayo** emplea la intersección del cursor con la superficie sin buscar otra copa. Reutiliza el destello, el trueno y las ramificaciones de la tormenta. Añade chispas y una onda de impacto. Afecta a habitantes y edificios a dos casillas o menos, a la fauna hasta 1,5 casillas y a la vegetación próxima. No cambia el modo de clima.
- **Incendiar** permite prender un árbol, un edificio o el suelo. Un foco de superficie dura entre 1,5 y 12 segundos de simulación según humedad y pavimento. Las llamas se reducen al agotarse el combustible. El agua impide la ignición del suelo. Se conservan la propagación por chispas, la huida, las brigadas y el enfriamiento por lluvia.
- **Apagar** enfría los focos en un radio de cinco casillas. Los ajustes de sombras y oclusión se guardan en `user://graficos.cfg`. La vista panorámica conserva el ahorro de efectos a distancia.

## Pruebas en Windows

Godot 4.6.3, Vulkan Forward+, RTX 2050. Perfiles de prueba independientes. Se midió la barra en el lienzo interno, con 292 píxeles de ancho incluidos los ocho de separación, frente a los 499 anteriores.

| Prueba | Resultado |
|---|---|
| [1024 × 768](pruebas/menu/final-1024.txt), [1536 × 864](pruebas/menu/final-1536.txt) y [1920 × 800](pruebas/menu/final-1920.txt) | Cero errores. Impacto a 0 píxeles del clic de prueba. Fila adicional de 405 píxeles para forzar el desbordamiento y verificar rueda y flechas |
| [Rendimiento de la interfaz](pruebas/menu/ritmo.txt) | Dos intervalos de 480 fotogramas sobre el mismo estado a ×1. Con la barra en reposo y alternando paneles se midieron 60,00 FPS, 80 pasos y 0 ms pendientes. El p99 pasó de 16,81 a 16,82 ms |
| [Batalla antes](pruebas/menu/antes.json) y [después](pruebas/menu/despues.json) | Ejecutables con Sword Fight V1, 20 s a ×5 sin límite de FPS. 305,14 frente a 301,00 FPS y p99 de 10,14 frente a 10,31 ms. Ambas sesiones terminaron en el paso 117818, con 128 personas. Una muestra por ejecutable no permite atribuir la diferencia a la barra |
| [Reloj](pruebas/menu/reloj.txt) y [partidas antiguas](pruebas/menu/anteriores.txt) | Pausa y velocidades, carga y continuación de las partidas de ejemplo |
| [Reinos](pruebas/menu/realm_scene.txt), [guerra y colocación](pruebas/menu/guerra2.txt), [estrategia](pruebas/menu/strategy_scene2.txt) y [territorio](pruebas/menu/territory_scene2.txt) | Atlas, transición entre banderas, dos guerras, conquista, restauración y continuación de 250 pasos tras añadir habitantes y fauna |
| [Clima](pruebas/menu/weather_scene.txt), [valle](pruebas/menu/valley_scene.txt), [riesgo](pruebas/menu/fire_risk.txt), [brigadas](pruebas/menu/brigade.txt) y [mezclador](pruebas/menu/sound_scene.txt) | Propagación, emergencia en edificios, respuesta al agua y 53 recursos de sonido |

Para repetir las pruebas desde la raíz, ejecuta `godot --path . --resolution 1536x864 --fixed-fps 60 --script res://tests/toolbar_scene.gd` y `godot --path . --script res://tests/toolbar_performance.gd`. La segunda usa tiempo real. Para la batalla usa `build/CuencaDelAmbar.exe -- --benchmark=20 --benchmark-strategy=5`. Las capturas y los mundos de prueba de la barra se guardan bajo `build/lab/barra/`. Las mediciones cortas no reemplazan el [ensayo de escala de una hora](ESCALA-16.6.md).
