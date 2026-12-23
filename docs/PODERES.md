# Expansión imperial y poderes

[Vídeo de los cuatro poderes y la recuperación acelerada del suelo](pruebas/impacto/demo.mp4) · [Animación, sonido y pruebas de la versión actual](IMPACTOS.md)

## Cómo usarlos

Abre **Armas → Poderes**. Selecciona una herramienta y apunta al terreno. Para los tres poderes locales, el anillo sigue el relieve y marca el radio de impacto. El Eclipse afecta a todo el mundo. Haz clic para lanzar el poder y pulsa **Esc** para soltarlo. El lanzamiento funciona en pausa. La recuperación del mundo requiere que avance el calendario.

| Poder | Radio en casillas | Efecto al alcanzar el objetivo |
|---|---:|---|
| Agujero negro | 14 | Un vórtice concentra los escombros hacia el centro y destruye los objetivos del círculo. |
| Bomba Zar | 77 | La onda llega al borde del círculo rojo en 4 s. El impacto abre un cráter de hasta 22 casillas de radio. |
| Bomba nuclear | 12 | Explosión más localizada, con una columna de fuego y polvo. |
| Guantelete del Eclipse | Mundial | El chasquido desintegra a la mitad de los habitantes vivos elegidos al azar, redondeada hacia abajo. Se conservan la fauna, las construcciones, el suelo y los árboles. |

Las bombas y el vórtice eliminan a las personas y animales que se encuentran dentro del radio al impactar. Cuenta la posición del soldado desplegado. La Zar y la nuclear derriban toda estructura que alcance la onda, incluidas las obras en curso. Basta con que toque una casilla de una vivienda, cultivo, taller, cuartel, muralla o puente. Si se destruye el muelle también desaparece la barca amarrada. Los supervivientes necesitan tiempo, mano de obra y materiales para reconstruir.

Al apuntar la Zar, el círculo rojo marca el alcance de la onda y el dorado delimita la zona del cráter. Aleja la cámara para abarcar el reino. La onda cruza el agua y produce espuma y oleaje. Si el cráter abre paso a un río o lago, el agua entra por la orilla y cambia su forma de manera permanente. Las nuevas zonas inundadas quedan fuera de las rutas terrestres. Sin conexión con agua superficial, queda una depresión seca.

Si cargas una partida con una Zar en vuelo o una onda en expansión, ese lanzamiento conserva su alcance original. Los lanzamientos nuevos tienen un radio de 77 casillas. [Comparar la guía de apuntado y la zona afectada](pruebas/adoquin/comparar.html#mira).

[Prueba del alcance de 77 casillas](pruebas/adoquin/destruccion.txt) · [Impacto anterior de 112 casillas](pruebas/cuenca/reino.mp4) · [Comparar el río y el lago](pruebas/cuenca/agua.mp4) · [Ver el cráter seco](pruebas/cuenca/seco.png)

La ceniza impide sembrar árboles en la zona afectada. La hierba y los arbustos reaparecen de forma escalonada. Las antiguas especies de árbol pueden brotar donde el terreno sigue siendo apto. Los bordes se recuperan antes que el centro. Tras una Bomba Zar el proceso puede tardar unos cinco años y medio del juego. Las partidas conservan los lanzamientos en curso, las ruinas y los tiempos de regeneración.

Los modelos originales se generan con Blender desde `tools/blender/powers.py`. El juego anima los modelos y los efectos de partículas en `render/power_view.gd`. La simulación procesa el avance de la onda por franjas y conserva el progreso del impacto y la recuperación por casilla.

## Cómo seguir una mudanza

En **Reinos → Aldeas → Rutas**, sigue la reunión o el viaje con **Y**. En **Familias** se muestran las entradas, salidas y plazas permanentes que faltan. El alojamiento compartido deja de ocultar la necesidad de construir.

Cuando una aldea de 40 habitantes o más supera a otra del mismo imperio en al menos 16 vecinos y un cuarto de su propia población, se prioriza la mayor diferencia. Una caravana intenta trasladar aproximadamente el 18 % de esa diferencia, sin separar hogares. Necesita una carretera y dos refugios terminados en destino. Se excluyen las aldeas sitiadas, los soldados desplegados, los embarazos y las familias recién trasladadas. Los bebés acompañan a sus padres. Se conservan los nombres, parentescos y oficios. Los militares que se trasladan devuelven el equipo y pueden ser reclutados de nuevo en destino.

Los nuevos barrios alternan direcciones y buscan solares separados y accesibles. Cuando aumenta la demanda, la aldea puede abrir hasta doce obras simultáneas. Una obra solo se termina cuando los trabajadores entregan los materiales y completan las etapas de construcción.

## Pruebas de la etapa 7c en Godot 4.6.3

Los registros siguientes corresponden a la [demostración anterior](pruebas/poderes/demo.mp4), cuando la Zar tenía un radio de 24 casillas. Consulta las [pruebas de la etapa 7d](IMPACTOS.md) para los efectos actuales.

- [Población y expansión](pruebas/poderes/expansion2.txt). Cinco semillas durante 24 años simulados con `tests/demography.gd -- --many --years=24`.
- [Capital de 3.525 habitantes](pruebas/poderes/densidad.txt). En `tests/urban_pressure.gd` viajaron 1.143 personas en dos grupos, se abrieron siete obras y se comprobó el balance al recargar. La población de la capital quedó en 3.179 tras contar también los nacimientos y bajas.
- [Nacimientos y campañas](pruebas/poderes/natalidad-final.txt). Las 250 parejas de prueba sumaron 249 hijos al finalizar el segundo año. Se mantuvo el reparto militar en dos frentes.
- [Impacto en un asedio y cuatro bosques](pruebas/poderes/imperio3.txt). Se comprobó la continuidad del combate, la muerte de árboles, la reaparición de brotes y la carga de las partidas.
- [Recuperación real de la simulación](pruebas/poderes/volver.txt). De 1.793 casillas afectadas por la Bomba Zar quedaban 598 con ceniza al cabo de 1.350 pasos. Al completar 2.100 pasos se había recuperado todo el suelo.
- [Recorrido del menú y lanzamiento](pruebas/poderes/demo2.txt). La prueba `tests/powers_scene.gd` compara la casilla de previsualización con el impacto. Para el vídeo se aceleró la recuperación y se reinició la misma aldea antes de mostrar cada poder.

## Ejecutable de Windows de la etapa 7c

La [prueba de estrategia a ×5](pruebas/poderes/prueba-poderes.json) duró 20 segundos en una RTX 2050, con resolución interna de 768 × 432, dos guerras activas y 158 habitantes al terminar. La media fue de 249,57 FPS. El percentil 99 fue de 17,19 ms y el máximo de 59,98 ms. Hubo 51 cuadros por encima de 16,67 ms. Esta medición es independiente del ensayo de población de 3.525 habitantes, realizado sin gráficos.

El [muestreo del proceso y la GPU](pruebas/poderes/mon-poderes.csv) registró hasta 1.069 MiB de RAM para el ejecutable, 71,56 segundos de CPU acumulados y máximos de 81 % de uso de GPU, 635 MiB de memoria de vídeo total ocupada y 56 °C. El motor indicó 103,51 MiB de memoria de vídeo propia.
