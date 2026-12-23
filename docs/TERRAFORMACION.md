# Edición del mundo

Abre **Mundo → Edición del mundo** desde el icono del planeta. Puedes pintar durante la simulación o en pausa. Para empezar en el mar, pulsa **Océano nuevo** y confirma. El juego guarda primero el mundo actual y crea otra partida. Puedes volver al anterior desde el menú de partidas.

![Paleta de edición sobre el valle](pruebas/terraformacion/paleta.png)

## Crear tu primera isla

1. Elige **Tierra** y **Contorno**. Mantén pulsado el botón izquierdo, dibuja una costa y vuelve al inicio. Suelta cuando veas sombreado el interior. Un contorno abierto se descarta.
2. Rodea parte de la costa con **Bajos**. Una intensidad baja produce vados. Usa **Agua** para un río y **Profunda** para una fosa.
3. Traza una sierra con **Montaña**, añade **Colina** en los bordes y pasa **Suavizar** donde quieras hacer accesible una pendiente. **Elevar** y **Reducir** cambian la altura mientras mantienes el botón pulsado.
4. Pulsa **Esc** para salir del pincel. Selecciona humanos y colócalos en un claro amplio. Deja espacio alrededor para viviendas y cultivos, con árboles y piedra al alcance.

![Dos asentamientos y el desvío por la sierra](pruebas/terraformacion/06-sierra.png)

## Controles y límites

| Acción | Control |
|---|---|
| Pintar y arrastrar | Botón izquierdo |
| Cambiar el radio de 0 a 32 casillas | Barra de radio o Ctrl + rueda |
| Cambiar la intensidad del 5 al 100 % | Barra de intensidad o Mayús + rueda |
| Cambiar la forma | Círculo, Cuadrado, Irregular o Suave |
| Transformar una región conectada del mismo material | Relleno y un clic |
| Deshacer y rehacer | Ctrl + Z y Ctrl + Y, o Ctrl + Mayús + Z para rehacer |
| Cancelar un contorno sin soltar o salir de la herramienta | Esc |

La máscara gris muestra las casillas seleccionadas sobre la superficie visible. En un pincel suave el borde modifica menos la altura. El agua puede continuar fuera de la máscara si encuentra una depresión conectada. Al rellenar, el juego rechaza regiones mayores de 12 288 casillas o de un tercio del área editable, lo que sea menor. Un contorno admite hasta 32 768 casillas.

El historial de la sesión conserva hasta 36 trazos, con un presupuesto de 98 304 cambios de casilla y una excepción para mantener íntegro el último trazo. Deshacer recupera el terreno y sus marcas. Los habitantes, las construcciones destruidas y el paso del tiempo siguen el curso de la simulación. El historial se reinicia al cargar una partida. Los mundos del primer generador siguen disponibles para jugar y requieren crear un mundo actual para editar.

## Agua y civilizaciones

- Cada casilla editada guarda altura del lecho, nivel del agua, material y conexión con agua natural. La propagación visita las cuatro vecinas por lotes. Una barrera seca interrumpe el paso. Al abrir una salida, una laguna elevada puede bajar hasta la cota del mar.
- Los vados de hasta 0,35 m permiten el paso terrestre con penalización de velocidad. Una montaña bloquea el paso y los desniveles pronunciados impiden construir. Las rutas se desvían o se suspenden si no queda conexión. Las poblaciones afectadas buscan refugio y los edificios sufren daños según la profundidad.
- Los puertos fluviales pueden aprovechar un canal nuevo. En **Océano nuevo**, las aldeas buscan una costa accesible para su muelle, exploran el mar y fundan colonias. Si pintas tierra en una ruta, el barco busca un desvío. Si pierde el acceso a la costa de destino, la expedición se cancela. [Navegación entre islas y puentes compartidos](ARCHIPIELAGO.md).
- La Zar usa el mismo relieve. Un canal que rompa el borde del cráter permite la entrada de agua. **Tierra** recupera suelo y **Restaurar** reduce la cicatriz y favorece la vegetación. La regeneración de edificios depende de sus habitantes.

![Cráter comunicado con el océano](pruebas/terraformacion/09-entrada.png)

## Validación en Godot 4.6.3 y Windows

Los recorridos gráficos usan la escena principal y entradas de ratón. Los ensayos controlados colocan habitantes y avanzan el reloj del modelo directamente. Los perfiles de prueba están aislados de las partidas del jugador. Los [resultados de la escena](pruebas/terraformacion/escenarios.txt) y las [comprobaciones de regresión](pruebas/terraformacion/validacion.txt) acompañan las capturas.

| Caso | Resultado |
|---|---|
| 1. Crear una isla | [7 226 casillas](pruebas/terraformacion/01-isla.png), 484 árboles y 151 rocas al crearla |
| 2. Fundar con 100 habitantes | [144 personas, 3 viviendas y una parcela](pruebas/terraformacion/02-aldea.png) después de 1 750 pasos |
| 3. Cruzar el continente | [Canal continuo de costa a costa](pruebas/terraformacion/03-canal.png) |
| 4. Cerrar un círculo | [Previsualización del lago](pruebas/terraformacion/04-contorno.png) y agua en el interior al soltar |
| 5. Comunicar el lago con el mar | La superficie bajó de 0,365 a 0,320 m |
| 6. Crear una sierra | El trayecto pasó de 57 a 68 pasos |
| 7. Separar dos reinos | El canal eliminó la ruta terrestre |
| 8. Reconectarlos | Un istmo de tierra recuperó los 57 pasos |
| 9. Inundar un cráter de la Zar | El centro recibió 5,37 m de agua al abrir la entrada fuera del centro |
| 10. Restaurar la zona | [Suelo emergido y vegetación](pruebas/terraformacion/10-regeneracion.png), 503 casillas menos de ceniza |
| 11. Editar a gran escala | [Cuatro aldeas](pruebas/terraformacion/11-guerra.png), 4 000 habitantes iniciales, dos frentes al inicio y 3 382 casillas editadas |
| 12. Guardar y cargar | Coincidieron las casillas, la inundación, la población y los costes de navegación en las cinco recargas |

En la escena gráfica con el límite normal de 60 FPS, la RTX 2050 y una ventana de 1536 × 864, se midieron 47,0 FPS antes y 29,2 FPS durante la edición intensiva. El percentil 95 fue de 105,9 ms por fotograma y el máximo de 122,8 ms. Persisten tirones al alterar ciudades densas. El máximo del proceso fue de 1 219 MiB de RAM. Godot indicó 102 MiB de memoria de vídeo en la muestra de edición. NVIDIA registró hasta 754 MiB de VRAM total de la GPU y 54 °C. El [registro del motor](pruebas/terraformacion/carga.log) y la [telemetría de Windows y NVIDIA](pruebas/terraformacion/carga.csv) corresponden a la misma pasada.

Los ensayos de edición se ejecutaron en el proyecto con Godot. El ejecutable de Windows cargó la partida restaurada de la semilla 54421 en el paso 1750, como muestra la [traza de inicio](pruebas/terraformacion/startup.json). También se ejecutó el ejemplo Molinos con audio. Para repetir la prueba de carga desde PowerShell, ejecuta `./tests/medir_terraformacion.ps1 -Godot "ruta al ejecutable de Godot"` desde el proyecto.

## Implementación y referencias

El generador conserva la semilla y las capas originales. `world/terraform.gd` almacena las diferencias y comparte la deformación de `world/craters.gd`. El renderizado actualiza sectores de 24 × 24 con mallas y texturas reutilizables. La navegación actualiza las alturas y el área vecina, invalida las búsquedas afectadas y vuelve a evaluar los trayectos de los habitantes.

El diseño toma como referencia funcional [los niveles de agua y las herramientas de elevación de WorldBox](https://progameguides.com/guides/how-to-shape-the-world-in-worldbox-god-simulator/) y [la construcción de costas por capas](https://steamcommunity.com/sharedfiles/filedetails/?id=2960686204). Los iconos y materiales se dibujan con los recursos y la paleta de Cuenca del Ámbar.
