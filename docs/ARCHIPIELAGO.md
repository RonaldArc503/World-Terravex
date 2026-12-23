# Islas, alianzas y puentes

## Cómo probarlo

1. Abre **Mundo → Edición del mundo → Océano nuevo**. Dibuja varias islas con **Tierra**. Deja espacio para casas, cultivos, madera y piedra. Para ver una expedición en barco, deja una isla deshabitada al otro lado de un brazo de mar de más de 14 casillas.
2. Coloca humanos en la primera isla. Al crecer, la aldea construye un muelle en una costa accesible y arma un barco. En **Reinos → Aldeas → Puerto** o con **0** puedes consultar la carta marítima, las provisiones y la tripulación. Usa **Seguir barco** para acompañar la expedición.
3. Para probar la cooperación, funda dos reinos en islas distintas. Elige **Reinos → Gobierno → Paz** y pulsa cada nombre o territorio una vez. Si ya estaban en guerra, termina el conflicto entre esas dos coronas. El pacto militar se guarda aunque todavía no haya camino. Una nueva declaración de guerra rompe el pacto.
4. En **Reinos → Desarrollo → Cultura**, selecciona **Puente** para ver el avance desde cualquiera de las poblaciones que colaboran.
5. Usa **Armas → Naturaleza → Rayo** sobre una sección de madera. Puedes detener el fuego con **Apagar**. La ruta vuelve a abrirse cuando la reparación permite cruzar.

![Elegir Paz en Gobierno](pruebas/archipielago/paz.png)

[Alianza entre islas](pruebas/archipielago/alianza.png) · [Construcción del barco](pruebas/archipielago/astillero.png) · [Muelle y casco](pruebas/archipielago/muelle.png)

## De la aldea a la colonia

La aldea conserva su manantial. El muelle requiere almacén, casa comunal y 10 unidades de madera libre, de las que consume 6. El barco consume 8 y la aldea conserva otras 4. El navegante explora la costa y también puede pescar.

Para organizar la primera expedición se necesitan 16 habitantes, 7 edificios terminados, una exploración marítima y reservas de 11 de madera y 6 de piedra. Al embarcar hace falta disponer de 10 unidades de grano. El barco lleva un piloto, entre 4 y 6 colonos, 8 de grano, 6 de madera y 3 de piedra. Los colonos se instalan en una playa con paso hacia terrenos edificables y recursos. La colonia queda vinculada a la corona de origen. El piloto regresa.

![La Alondra con cuatro colonos y su carta marítima](pruebas/archipielago/travesia.png)

[Desembarco en Sauceda](pruebas/archipielago/desembarco.png)

El barco busca un desvío si aparece tierra por delante. Si cierras todo el desembarco, se cancela el viaje y se devuelve la carga. Si rellenas el agua frente al muelle, la navegación queda detenida hasta que recuperes el acceso al mar.

## Puentes

Las obras se planifican cuando hay orillas accesibles, espacio, un almacén y recursos. Las dos localidades pueden pertenecer a una misma corona o ser aliadas. Sus habitantes pagan la madera y la piedra de cada lado. El puente acepta trazados rectos y diagonales de hasta 112 tramos. Los equipos avanzan desde extremos opuestos. Si la alianza se rompe durante la construcción, la obra compartida se detiene.

Una sola aldea también puede tender un puente a una isla vacía cercana. El alcance inicial para estas obras es de 14 tramos y puede ampliarse a 44 tras la colonización. El paso terrestre completo se habilita al unir los extremos.

![Construcción desde las dos orillas](pruebas/archipielago/obra.png)

[Puente terminado](pruebas/archipielago/union.png) · [Obra diagonal de 84 tramos](pruebas/archipielago/diagonal.png)

## Incendios y reparación

Los rayos manuales y los de tormenta pueden romper la cubierta sobre ríos y mar. Se pierden una o dos secciones interiores por impacto según la longitud. Los extremos conservan tablones carbonizados y cuerdas rotas. Se interrumpe el camino por el hueco y los supervivientes buscan un punto seguro. La lluvia, los vecinos con agua y la herramienta **Apagar** pueden extinguir las llamas.

![Incendio localizado después de un rayo](pruebas/archipielago/incendio.png)

[Momento del impacto](pruebas/archipielago/descarga.png) · [Puente de río](pruebas/archipielago/rio.png) · [Hueco tras apagarlo](pruebas/archipielago/apagado.png) · [Puente reparado](pruebas/archipielago/reparado.png)

Con la madera fría, una población con un trabajador disponible y acceso al corte puede reponer una sección por turno de reparación. Cada sección cuesta una unidad de madera. En un puente compartido se requiere que la alianza siga vigente. Guardar conserva el tiempo de combustión y los tramos que aún faltan.

## Verificación en Godot 4.6.3

Las pruebas usaron perfiles separados de las partidas del jugador. Los pasos corresponden a estas semillas y condiciones iniciales.

| Escenario | Resultado |
| --- | --- |
| Dos islas de la semilla 54421, 28 fundadores | Muelle en el paso 5040, desembarco en 9681, retorno del piloto en 9957 y construcción de la primera vivienda |
| Islas cercanas, 12 fundadores | Primero se terminó el puente. Después llegaron cinco colonos y se habilitó el camino a la nueva aldea |
| Dos reinos de 24 habitantes iniciales | Puente de 34 tramos con 17 por lado y otro diagonal de 84 con 42 por lado |
| Guardar y reanudar | Siete etapas marítimas y las partidas de comercio terrestre y fluvial reprodujeron los mismos 160 pasos después de cada carga |
| Rayo en el paso de las islas y en el puente fluvial | Rotura localizada, extinción, evacuación, dos impactos independientes, guardado bajo fuego y reparación por etapas |
| Selección del puente | 169 comprobaciones desde tres ángulos de cámara, más una prueba sobre un puente fluvial |

Para reproducir las pruebas de las islas, ejecuta primero `tests/archipelago.gd`. Los archivos de `build/lab/archipielago` sirven de entrada para `archipelago_routes.gd`, `archipelago_edits.gd` y `archipelago_scene.gd`. Para la variante cercana usa `-- 12 - 13700 cerca`. Ejecuta `tests/seaway.gd` con `-- --diagonal` para el puente largo. Ejecuta `tests/bridge_fire.gd` antes de `tests/bridge_fire_scene.gd`. Las pruebas de selección son `tests/bridge_aim.gd` y `tests/peace_scene.gd`.

En la prueba regional anterior `tests/route_save.gd`, el valle 8765 llegó al paso 33500 sin producir las nueve etapas de expansión y comercio esperadas. La carga de la partida anterior de oficios sí pasó. La continuidad de las rutas en curso se verificó por separado con `examples/aldeas.sav` y `examples/navegacion.sav`.
