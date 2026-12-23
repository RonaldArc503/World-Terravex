# Familias y crecimiento de la aldea

## Población actual

Cada reino dispone de **4.000 plazas para personas vivas**. La capital, las aldeas subordinadas y las colonias comparten el cupo. Cada corona independiente tiene el suyo. Los fallecidos permanecen en el registro familiar y liberan su plaza.

Al llegar al máximo se detienen los nuevos embarazos, la colocación manual y la inmigración de otros reinos. Los viajeros que ya van en camino reservan su plaza. Si un nacimiento pendiente se queda sin sitio, espera hasta que vuelva a haber cupo. Las mudanzas internas siguen disponibles. Una conquista que excedería el máximo termina en victoria sin anexión.

Al cargar partidas antiguas se conservan todos los habitantes. Si el reino ya supera el límite, podrá crecer de nuevo cuando baje de 4.000. [Ver el aviso al intentar añadir otra persona](pruebas/reinos4000/limite.png).

## Historial de la primera versión

![Vega adulta, su pareja, sus padres y sus hijos en la ficha de la aldea](pruebas/familias/familia.png)

En la semilla 31415, Alba y Elio tuvieron a Vega. Años después, Vega e Iván formaron un hogar y tuvieron a Teo y Mía. El registro permite recorrer las tres generaciones y localizar su casa.

[Gestación](pruebas/familias/espera.png) · [Nacimiento](pruebas/familias/bebe.png) · [Vega a los siete años](pruebas/familias/infancia.png) · [Adolescencia](pruebas/familias/joven.png) · [Teo](pruebas/familias/descendiente.png) · [Relevo](pruebas/familias/relevo.png)

Este informe conserva las pruebas de la fase demográfica inicial. La [fase de oficios y herencia](OFICIOS.md) incorpora conocimiento, herramientas y titularidad de inmuebles. Los tiempos y acontecimientos de la misma semilla pueden variar en la versión actual.

## Cómo seguir una familia

Abre el [ejecutable de Windows](../build/CuencaDelAmbar.exe). Un guardado regional de la fase agrícola continúa con su población, edades, cultivos y obras. El calendario familiar comienza al actualizarlos. Los valles clásicos sin atlas siguen las reglas originales. Usa **F9 → Nueva partida** para crear un valle regional independiente.

| Control | Acción |
|---|---|
| **L** | Alternar el registro familiar y los recursos de la aldea |
| **Re Pág / Av Pág** o flechas del panel | Recorrer los habitantes vivos en grupos de seis |
| **1–6** o clic en una persona | Seguir a quien ocupa esa fila en la página actual |
| Clic en un nombre subrayado | Ir al padre, madre, pareja o hijo correspondiente. La cruz † señala a los familiares fallecidos |
| Clic en Hogar | Examinar la vivienda de la persona seleccionada |
| **U** | Recorrer las viviendas nuevas |
| **B / J** | Encuadrar la aldea o recorrer los campos |
| **G** dos veces desde ×1 | Simular a ×4. Un año pasa en nueve segundos reales |
| **Espacio / F5 / F9** | Pausar, guardar o gestionar partidas |

Con los ajustes predeterminados y la semilla 31415, el primer nacimiento ocurre a los 495 segundos simulados, unos dos minutos y cuatro segundos a ×4. La primera vivienda familiar termina a los 570,2 segundos simulados. En otras semillas cambian las fechas según los recursos y los recorridos.

## Ciclo de vida y parentesco

- Un año equivale a 360 pasos de 0,1 segundos. El calendario familiar se detiene al pausar. El ciclo de luz y sombra permanece independiente.
- Los adultos eligen pareja según la edad y la cercanía. Se excluyen los ascendientes y descendientes directos, hermanos, tíos, sobrinos y primos hermanos. Cada persona tiene una sola pareja a la vez.
- Con dos refugios terminados, todas las parejas elegibles pueden iniciar la gestación en paralelo. La madre tiene entre 18 y 47 años y el otro progenitor entre 18 y 59. Ambos deben estar en la aldea y disponibles. El embarazo dura nueve meses. El intervalo mínimo entre nacimientos es de 18 meses en aldeas pequeñas, de dos años desde 24 habitantes previstos y de tres años si además se duplica con creces la capacidad permanente. Los turnos de concepción distribuyen los nacimientos durante el año. Las familias comparten viviendas mientras se construyen otras. Los bebés consumen las reservas existentes. La escasez se indica en el panel familiar.
- En el [ensayo de crecimiento con hacinamiento](pruebas/poderes/natalidad-final.txt), 250 parejas tuvieron 52 hijos el primer año y sumaban 249 al terminar el segundo. El recuento de una partida depende de las edades, la composición de los hogares, los desplazamientos y la guerra.
- Los bebés permanecen en una cuna junto al hogar hasta los tres años, salvo cuando viajan con su familia. El hogar descuenta sus comidas de las reservas compartidas. A partir de los tres pueden recorrer el entorno, jugar, beber, comer y descansar. A los 13 pasan a la adolescencia. Desde los 18 trabajan y pueden formar pareja.
- Desde los 60 se distinguen por el pelo canoso y la marcha más lenta. La longevidad asignada varía de 70 a 84 años. Al llegar a ella, la persona termina su encargo y descarga antes de morir. Su plaza y su celda quedan libres. El registro de parentesco conserva su identidad.
- Un descendiente de 23 a 39 años sin pareja compatible local puede favorecer la llegada de un adulto de otro valle. Se requiere espacio y comida, con un mínimo de cuatro años entre llegadas. Son incorporaciones simuladas desde fuera del mapa. El registro las cuenta por separado de los nacimientos.

## Viviendas y agricultura

![Vista de la aldea en el año 38](pruebas/familias/poblacion.png)

Las dos cabañas y la casa comunal suman nueve plazas una vez terminadas. El grupo procura alojar juntos a los padres y a los menores. Los hogares más grandes tienen prioridad. Cuando una familia supera las plazas libres de una misma casa, se reparte entre alojamientos.

Al aumentar la población prevista se buscan campos adicionales y, cuando queda una plaza libre o menos, se proyecta otra [vivienda](pruebas/familias/vivienda.png). Cada vivienda ocupa 3 × 3 celdas y añade cinco plazas. Los trabajadores retiran 12 unidades de madera y 2 de piedra del almacén, las transportan y completan las etapas de la obra. Los campos nuevos obtienen sus sacos de siembra de la cosecha entregada. Se mantienen los accesos a las puertas, las parcelas y el agua.

Esta fase admite hasta **24 habitantes vivos, tres viviendas nuevas y nueve cultivos** por aldea. Los límites están en `simulation/families.gd`. La disponibilidad de terreno y recursos puede frenar el crecimiento antes. Las pruebas de esta fase preceden a la incorporación de oficios y herencias. La escasez limita la natalidad. La mortalidad implementada corresponde a la vejez.

## Pruebas

### Cinco valles con 60 animales

Resultados [tras 35 años](pruebas/familias/semillas.txt). La tabla cuenta únicamente edificios terminados. Los cinco mundos alcanzaron la tercera generación, con al menos una vivienda nueva y seis campos.

| Semilla | Primer nacimiento a ×1 | Habitantes vivos | Menores | Edificios | Campos |
|---|---:|---:|---:|---:|---:|
| 31415 | 495 s | 12 | 3 | 6 | 6 |
| 31416 | 375 s | 13 | 3 | 6 | 6 |
| 414 | 447 s | 15 | 4 | 7 | 7 |
| 42 | 435 s | 14 | 4 | 7 | 6 |
| 8765 | 369 s | 18 | 6 | 7 | 7 |

### Trescientos años simulados

En la [semilla 31415](pruebas/familias/generaciones.txt) el grupo de seis fundadores alcanzó doce generaciones. Hubo 88 nacimientos, nueve llegadas y 79 fallecimientos. Al finalizar quedaban 24 personas, seis parejas y siete menores. La aldea tenía ocho edificios y nueve campos.

| Años transcurridos | Habitantes | Nacimientos acumulados | Fallecimientos acumulados | Llegadas | Generación más alta |
|---|---:|---:|---:|---:|---:|
| 50 | 21 | 17 | 4 | 2 | 3 |
| 100 | 24 | 27 | 12 | 3 | 5 |
| 200 | 23 | 55 | 45 | 7 | 9 |
| 300 | 24 | 88 | 79 | 9 | 12 |

Cada 20 pasos se verificaron vínculos de pareja y filiación, puestos de trabajo de adultos, capacidad de alojamiento, reservas de comida, grano, semillas, materiales y liberación de tareas al morir. La [prueba de agricultura](pruebas/familias/balance.txt) revisó los balances en cada paso del arranque. También se repitieron las pruebas de [fundadores y escasez](pruebas/familias/fundadores.txt) y [continuidad agrícola](pruebas/familias/agricultura.txt).

### Persistencia y escena

- Una [copia de prueba de la fase agrícola](pruebas/familias/agricola-v1.sav) conservó sus cinco edificios y seis habitantes al abrirse. La familia creció después de reanudar. La [comparación binaria](pruebas/familias/continuidad.txt) verificó el estado restaurado y otros 180 pasos de simulación en ocho situaciones, incluida una gestación que terminó después de cargar. También se rechazó una referencia familiar inválida.
- El [valle clásico](pruebas/familias/clasico.txt) produjo el mismo resultado que la versión anterior tras 300 pasos.
- La [prueba de escena](pruebas/familias/escena.txt) siguió a una recién nacida hasta la adultez, visitó una vivienda y pasó de madre a hijo y de vuelta mediante el panel. Se compararon las capturas [antes](pruebas/familias/antes.png) y [después](pruebas/familias/despues.png) de cargar, con cero píxeles distintos.
- El [ejecutable se abrió dos veces](pruebas/familias/reinicio.txt) con una copia de la aldea familiar en pausa dentro de un perfil aislado. Los estados manual y automático coincidieron en ambos cierres.

### Rendimiento en Windows

Se midieron [18 segundos sin límite de FPS](pruebas/familias/bench-31415.json) tras dos de calentamiento, con el panel familiar abierto, giro de cámara, zoom y simulación a ×4. El ejecutable terminó con 22 personas, 60 animales configurados, ocho edificios y nueve cultivos. En la RTX 2050 a 768 × 432 internos se registraron 8969 fotogramas, 498,17 FPS medios, p99 de 3,89 ms y máximo de 16,18 ms. Ninguno superó 16,67 ms. El juego normal mantiene el límite de 60 FPS.

La [telemetría](pruebas/familias/hardware-31415.csv) incluye arranque y avance inicial hasta el paso 17 400. La CPU del proceso promedió el 9,33 % y la memoria residente alcanzó 569,4 MiB. El uso global medio de GPU fue del 45 %, con 483 MiB máximos de VRAM global y 59 °C de temperatura máxima de la GPU. El motor registró 92,99 MiB de memoria de vídeo. TZ01 alcanzó 75,1 °C. No se obtuvo una lectura específica del procesador. Esta medición breve corresponde a una aldea de esta escala.

### Repetir la validación

Desde la raíz del proyecto con Godot 4.6.3 disponible en PowerShell y la exportación de Windows actualizada, ejecuta las pruebas de escena antes del reinicio.

```powershell
godot --headless --path . --script res://tests/demography.gd -- --many --years=35
godot --headless --path . --script res://tests/demography.gd -- --years=300
godot --headless --path . --script res://tests/family_save.gd -- --previous=res://docs/pruebas/familias/agricola-v1.sav
godot --path . --script res://tests/family_scene.gd
.\tests\restart.ps1 -Families
.\tests\medir_geografia.ps1 -Families -Seconds 18 -Seeds @(31415)
```
