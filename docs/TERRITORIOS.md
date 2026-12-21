# Fase 16.1 · Fronteras y expansión territorial

En **Partida → Ejemplo territorial** se abre una copia en pausa con cuatro aldeas. Sauceda ocupa la orilla suroeste en celeste. Ámbar y Olmeda comparten una frontera disputada al norte. Pulsa una zona del terreno para consultar quién la controla. Reanuda la partida para seguir el asedio y los cambios de la región.

![Vista política del valle](pruebas/territorios/territorios.png)

## Controles

En el [menú Reinos](pruebas/territorios/menu.png) se conserva el acceso a **Gobierno y diplomacia** y se añaden cuatro controles.

| Opción | Uso |
| --- | --- |
| Mostrar territorios | Enciende el color y los contornos sobre el relieve. Al apagarla se quitan ambas capas. |
| Mostrar fronteras | Alterna los contornos. Se pueden ver [solo los bordes](pruebas/territorios/fronteras.png) o [solo el relleno](pruebas/territorios/relleno.png). |
| Mostrar nombres de reinos y aldeas | Alterna las etiquetas de las plazas y los avisos de guerra que llevan junto al nombre. |
| Mostrar información territorial | Abre o cierra la ficha de la aldea actual. También puedes pulsar el terreno con las capas activas. |

Las capas se pueden cambiar en pausa y durante la simulación. Con el mapa político apagado las fronteras siguen cambiando. Para consultar los recorridos abre **Aldea → Aldeas y rutas**.

![Ficha de Sauceda en la orilla del río](pruebas/territorios/informacion.png)

La ficha distingue la superficie local del área de todo el reino. Indica la variación durante el último año regional, el gobernante de la capital, habitantes, parejas familiares, construcciones terminadas, era tecnológica, fuerza de la influencia y área disputada. El tipo de suelo y la influencia corresponden al punto seleccionado. Los botones de aldeas vinculadas permiten cambiar de administración.

## Cómo crece y se pierde terreno

El mapa utiliza celdas de un metro cuadrado. Cada una tiene a lo sumo una aldea propietaria. Las disputas se cuentan dentro del área de cada bando, sin sumar dos veces una misma celda.

- La plaza y la casa comunal sostienen el núcleo urbano. La población, las parejas y las viviendas habitadas aportan influencia donde residen las familias. Se tiene en cuenta la concentración local de edificios.
- Las parcelas agrícolas, molinos, panaderías, silos, pozos, muelles, defensas y obras cívicas crean otros focos. Las secciones pavimentadas refuerzan los barrios cercanos. Caminar por una senda no reclama suelo.
- En esta versión la minería consiste en explotar rocas. Tres extracciones en un radio de ocho metros mantienen un foco productivo que caduca tras seis años regionales de inactividad. No se ha añadido un edificio de mina.
- Se distinguen núcleo urbano, zona residencial, zona agrícola, zona de producción, periferia y frontera exterior. El bosque y el desnivel aumentan el coste de propagación. El pavimento lo reduce.
- La influencia se detiene ante el agua y las pendientes inaccesibles. Un puente permite establecer actividad al otro lado. El tablero permanece libre de color y la mera conexión no anexiona la orilla opuesta.
- La actividad de cada foco sube hasta diez unidades o baja hasta cinco por revisión. Si se pierde una vivienda o queda deshabitada una zona, el control retrocede gradualmente. La prueba de retirada usa una vivienda añadida y retirada en un mundo de ensayo. No se añade un control de demolición.

## Política e identidad

El registro local de cada aldea se conserva cuando cambia su capital. Los súbditos comparten los colores de la corona en la ficha, banderas, detalles de edificios, barcos y territorio. Los cuatro primeros colores son ámbar, celeste, coral y violeta. Las fundaciones adicionales comparan tonos con las plazas cercanas. Cada concejo conserva su color de origen para cuando recobre la independencia.

En **Partida → Ejemplo de reinos**, activa **Reinos → Mostrar territorios** y pulsa Sauceda. Su ficha muestra 1433 m² locales y 2869 m² del reino de Ámbar en esta partida histórica. Los dos municipios conservan su nombre y comparten el contorno exterior.

![Ámbar y Sauceda bajo la misma corona](pruebas/territorios/reino.png)

Las zonas disputadas son contactos entre administraciones de distintas coronas con una rivalidad reconocida por el sistema político. La capa lee las relaciones y las conquistas. La proximidad por sí sola no crea guerras ni modifica la reputación.

## Cálculo, dibujo y guardado

`world/occupation.gd` revisa la ocupación por aldea cada 72 pasos con un desfase entre ellas. `world/territory.gd` propaga los cambios por ocho direcciones. Cada paso de simulación atiende hasta 176 celdas pendientes. La cola despierta a los vecinos solo cuando cambia la influencia ganadora. Al cargar una partida antigua se calcula una distribución inicial completa.

`render/territorial_view.gd` actualiza los bloques de 16 × 16 m marcados por cambios de propiedad. Cuando hace falta, sube el mapa de color a la GPU e interpola entre dos versiones en unos 0,28 segundos. El shader del suelo extrae el contorno por cobertura filtrada y diferencias de color. La superficie sigue el relieve original y las copas se tiñen ligeramente. No se crean piezas cuadradas visibles ni geometría superpuesta sobre los personajes.

El [guardado](PARTIDAS.md) conserva la cola de actualización y el campo territorial. El atlas, la ficha y el terreno se basan en los mismos identificadores. Al alejarse, la vista panorámica usa siluetas y conserva una copia de los modelos detallados. Al acercarse se reutilizan las construcciones que siguen vigentes.

## Comprobaciones en Godot 4.6.3

| Semilla | Años | Aldeas | Superficie total al terminar |
| --- | ---: | ---: | ---: |
| [31415](pruebas/territorios/valle-31415.txt) | 150 | 4 | 7005 m² |
| [31416](pruebas/territorios/valle-31416.txt) | 165 | 4 | 7914 m² |
| [8765](pruebas/territorios/valle-8765.txt) | 145 | 4 | 7832 m² |

En los tres valles de 192 m se revisaron plazas, capitales, población, recursos, viviendas, rutas y campañas. En 31416 la última colonia se fundó en el año 129. Al cortar el primer ensayo en el año 130 aún no satisfacía el requisito de edificios y cosecha. Se repitió desde cero hasta el año 165 sin cambiar ese requisito.

- [Influencia y contracción](pruebas/territorios/influencia.txt). Una vivienda al oeste añadió 320 m² al oeste y cero al este. Tras retirarla, el dominio pasó de 533 a 477 y luego a 213 m². La desaparición de toda la población devolvió el terreno a la neutralidad. La comprobación incluye el tránsito temporal, minería, contactos hostiles, cambio de capital e independencia.
- [Persistencia](pruebas/territorios/partidas.txt). Se probaron diez ejemplos anteriores y el nuevo. Se comprobó la igualdad de datos tras 180 pasos desde cada guardado y tras 640 pasos desde dos estados del ejemplo político, uno con propagación pendiente. El [ensayo de reinos](pruebas/territorios/reinos.txt) compara otros 1200 pasos.
- [Fundación manual](pruebas/territorios/fundacion.txt). Un quinto concejo recibió su propio color y dominio en pausa, y conservó sus habitantes y recursos al reabrir.
- [Interfaz](pruebas/territorios/escena.txt). Se probaron los cuatro interruptores, el clic sobre Sauceda, la selección de una aldea vinculada y el guardado con la ficha abierta. Las imágenes de [inicio](pruebas/territorios/valle.png) y [tras apagar las capas](pruebas/territorios/apagado.png) resultaron idénticas píxel por píxel. También coincidieron la vista política y el [regreso](pruebas/territorios/regreso.png) desde la [panorámica](pruebas/territorios/panorama.png) al devolver la cámara al punto de partida.
- [Windows](pruebas/territorios/reinicio.txt). Dos inicios y cierres normales en un perfil aislado. Se comparó el estado manual con el automático y se comprobó la rotación del respaldo.

## Rendimiento en Windows

Se midieron cinco recorridos de 15 segundos con el ejecutable de Windows, sincronización vertical desactivada, resolución interna de 768 × 432 y una NVIDIA GeForce RTX 2050. Cada recorrido parte del mismo ejemplo de 192 m con cuatro capitales, el color y las fronteras activos. La cámara gira, cruza el umbral de vista panorámica y vuelve al detalle. Los enlaces de la primera columna llevan a las mediciones originales. La medición se hizo tras activar la reutilización de modelos y antes del último ajuste de equipamiento de los defensores al cargar en pausa. Se repitieron las comprobaciones gráficas y de reinicio después del ajuste.

| Velocidad | FPS medios | p95 (ms) | p99 (ms) | Máx. (ms) | Más de 16,67 ms | Celdas procesadas |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [×1](pruebas/territorios/bench-31415-x1.json) | 476,1 | 4,44 | 6,54 | 37,94 | 5 / 7142 | 0 |
| [×2](pruebas/territorios/bench-31415-x2.json) | 385,3 | 7,48 | 11,86 | 44,23 | 19 / 5780 | 0 |
| [×3](pruebas/territorios/bench-31415-x3.json) | 418,7 | 6,23 | 9,37 | 48,86 | 23 / 6281 | 729 |
| [×4](pruebas/territorios/bench-31415-x4.json) | 381,5 | 6,89 | 10,78 | 38,89 | 36 / 5722 | 1980 |
| [×5](pruebas/territorios/bench-31415-x5.json) | 354,6 | 6,94 | 9,98 | 41,12 | 40 / 5319 | 3339 |

Las revisiones sin cambios dejan vacía la cola de propagación. En los ensayos cortos a ×1 y ×2 aún no se había producido un cambio de ocupación que requiriera procesar celdas. Las velocidades superiores alcanzaron la expansión. Los picos aislados superan los 16,67 ms. Estas pruebas no garantizan 60 FPS constantes en todos los mapas.

Las mediciones de hardware indican **media / máximo**. CPU y RAM corresponden al proceso. El uso de GPU y la memoria gráfica incluyen el resto del equipo. La columna final indica la memoria de vídeo comunicada por Godot al terminar. TZ01 es una zona térmica ACPI. No se obtuvo una temperatura independiente de los núcleos de CPU.

| Velocidad | CPU (%) | RAM (MiB) | GPU (%) | VRAM (MiB) | GPU (°C) | TZ01 (°C) | Motor (MiB) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [×1](pruebas/territorios/hardware-31415-x1.csv) | 9,4 / 10,9 | 611,0 / 651,6 | 72,4 / 92,0 | 728,4 / 781,0 | 63,5 / 66,0 | 80,1 / 84,1 | 106,0 |
| [×2](pruebas/territorios/hardware-31415-x2.csv) | 9,5 / 11,4 | 609,2 / 656,2 | 54,9 / 92,0 | 819,1 / 921,0 | 63,6 / 65,0 | 82,7 / 90,1 | 107,8 |
| [×3](pruebas/territorios/hardware-31415-x3.csv) | 8,9 / 10,4 | 609,4 / 658,1 | 56,4 / 91,0 | 778,1 / 861,0 | 64,3 / 67,0 | 88,8 / 90,1 | 108,4 |
| [×4](pruebas/territorios/hardware-31415-x4.csv) | 9,2 / 12,0 | 613,6 / 662,2 | 50,9 / 84,0 | 757,1 / 869,0 | 64,0 / 66,0 | 85,5 / 86,1 | 110,0 |
| [×5](pruebas/territorios/hardware-31415-x5.csv) | 9,1 / 10,4 | 614,9 / 666,0 | 54,4 / 85,0 | 707,5 / 757,0 | 63,9 / 66,0 | 85,8 / 86,1 | 111,0 |

## Repetir los ensayos

Con Godot en el PATH y las plantillas de Windows instaladas, desde la raíz del proyecto usa estos comandos. Para regenerar también el ejemplo, añade `-- --example` al comando de la escena.

```powershell
godot --headless --path . --script res://tests/territories.gd
godot --headless --path . --script res://tests/mill_saves.gd
godot --headless --path . --script res://tests/pioneers.gd -- --existing
godot --headless --path . --script res://tests/realm_save.gd
godot --headless --path . --script res://tests/communities.gd -- --size=192 --seed=31415 --years=150
godot --headless --path . --script res://tests/communities.gd -- --size=192 --seed=31416 --years=165
godot --headless --path . --script res://tests/communities.gd -- --size=192 --seed=8765 --years=145
godot --path . --resolution 1280x720 --script res://tests/territory_scene.gd
godot --headless --path . --export-release Windows build/CuencaDelAmbar.exe
.\tests\restart.ps1 -Territory
foreach ($rate in 1..5) {
    .\tests\medir_geografia.ps1 -Territory $rate -Seconds 15 -Seeds @(31415)
}
```
