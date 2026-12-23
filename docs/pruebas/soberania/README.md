# Gobierno y vida de las aldeas · Verificación

La [guía de juego y ajustes](../../Gobierno-y-aldeas.md) explica las reglas, los controles y los 87 parámetros. Las pruebas usaron copias y escenarios aislados de los guardados del jugador.

## Pruebas funcionales

Pasaron los 17 escenarios de `tests/civic_*.gd`. La tabla usa el sufijo de cada archivo.

| Fase | Escenarios | Comprobaciones |
|---|---|---|
| 1 | population, extinction | Saciedad, costes de los nacimientos, rasgos, hogar materno, hambre y desaparición de aldeas despobladas. |
| 2 | offices, capital | Sucesión, residencia del rey, jefatura independiente, heredero movilizado, mudanza familiar y continuidad tras perder la capital. |
| 3 | levy, march, orders | Cupo de 46 para 100 adultos con jefe de guerra 5, licenciamiento, relevo del capitán, marcha y prioridades de defensa. |
| 4 | borders, war, siege, campaign, fleet | Fronteras en paz, prestigio, fuerza aliada, civiles, portaestandarte, conquista autónoma, transporte marítimo y retorno. |
| 5 | heraldry, revolt, colony, panel | Tratados cruzados, recuperación del color original, rebelión conjunta, colonización y [panel de depuración](panel.png). |
| Guardados | archive | Las 13 partidas de ejemplo avanzaron 12 pasos cada una. La recarga conservó el estado serializado y el balance de recursos. |

También pasó `population_limit.gd`, incluida la ocupación cuando faltan plazas y la anexión al liberarlas. La prueba de continuidad de casas recorrió 3.600 pasos. La prueba nativa de reclutamiento verificó la coincidencia entre C++ y GDScript en seis lotes.

La campaña autónoma usa una rivalidad preparada con ruta, prestigio, provisiones y superioridad militar. A partir de esas condiciones, el consejo tomó la decisión de atacar y la simulación resolvió el avance, el combate y la conquista. Se comprobó la recarga posterior.

## Rendimiento gráfico con 8.000 habitantes

Godot 4.6.3 con Vulkan Forward+, RTX 2050, ventana de 1536 × 864 y resolución interna de 768 × 432. La escena `tests/kingdom_load.tscn` se ejecutó en modo release con límite de 60 FPS, dos reinos de 4.000 habitantes en islas y la velocidad ×5 seleccionada. No hubo una batalla masiva durante esta medición.

| Vista | Fotogramas | FPS medios | Velocidad efectiva | Tiempo p95 | Máximo |
|---|---:|---:|---:|---:|---:|
| Cerca | 719 | 59,90 | ×4,72 | 24,76 ms | 56,85 ms |
| Durante el zoom | 301 | 60,07 | ×4,43 | 26,04 ms | 30,61 ms |
| Lejos | 301 | 60,05 | ×4,85 | 20,31 ms | 25,01 ms |

El p95 es el tiempo que no superó el 95 % de los fotogramas, calculado sobre la columna `wall_us`. El promedio rondó los 60 FPS, con algunos fotogramas largos. El reloj de simulación quedó por debajo de ×5 en las tres vistas. Los resultados corresponden a una ejecución y pueden variar con la partida.

[Mediciones por fotograma](civico_8k.csv) · [Registro de ejecución](civico_8k.txt)

## Windows

Se verificó el arranque del ejecutable exportado y la carga de `amber_motion.dll` desde su misma carpeta. Los dos archivos del ZIP coincidieron byte por byte mediante SHA-256 con los instalados en `build`.
