# Cuenca del Ámbar · Gobierno y vida de las aldeas

## Controles

- **Corona → Gobierno → Depuración** recorre las aldeas con las flechas. Muestra población, efectivos y cupo, capitán, jefe y guerra, rey, lealtad, objetivo y guerras activas. Una capital se identifica como tal. Se puede usar en pausa.
- **Gobierno → Paz** permite elegir dos reinos. Sus guerras bilaterales se cierran y se forma un pacto. Dos enemigos con un aliado común mantienen tratados separados y colores distintos. **Incitar a guerra** conserva el control manual.
- **Gobierno → Civiles combaten** permite que adultos aptos se defiendan ante invasores de la misma especie. Frente a otra especie ya pueden defenderse. El mundo actual solo genera humanos.
- **Territorio → Por reinos** alterna los colores originales y los de alianza. El nombre y el color de la alianza sobreviven a la recarga y al traslado de capital. Si se disuelve, cada miembro recupera su color original.

## Qué ocurre en el mundo

El primer hijo de una pareja sin hijos puede compartir vivienda. Los siguientes requieren una cama permanente libre, descontando embarazos y llegadas. Ambos padres deben conservar la mitad de su saciedad al concebir. El coste se aplica al nacer y los rasgos combinan el promedio familiar con la variación individual. Una aldea sin habitantes deja de contar como asentamiento activo. Se conserva su registro histórico para no perder la genealogía.

El rey reside en la capital. La jefatura requiere otro adulto y puede quedar vacante mientras falte un candidato. Al morir el rey, se conserva la ley dinástica, incluso cuando el heredero vive en otra aldea. Si hereda un menor, actúa la regencia. A falta de heredero se elige al jefe con mejor atributo de guerra. El traslado incluye al cónyuge y los menores dependientes.

El cupo se redondea hacia abajo. Una aldea con 100 adultos y jefe de guerra 5 dispone de 46 plazas. Las reservas, tareas y bajas pueden dejar vacantes. Cada aldea conserva un capitán y un objetivo. Primero defiende su aldea, después la capital y después auxilia a un aliado cercano. Si no hay una defensa prioritaria puede atacar. Los refuerzos defensivos compartidos se desplazan por tierra o puente. Los ataques entre islas admiten transporte en barco y retorno.

La IA sopesa opinión, prestigio, fuerzas aliadas y acceso a la capital. También necesita disponer de tropas y provisiones. La presencia del portaestandarte y la ausencia de defensores militares permiten la captura. Perder la capital traslada la corona a la aldea superviviente con más edificios. Si falta espacio para la población conquistada, la aldea queda ocupada y se reintenta la anexión en cada turno. La paz bilateral levanta una ocupación pendiente.

Las aldeas con lealtad negativa pueden formar juntas un nuevo reino. Se conserva al jefe que lideró la rebelión como rey. La colonización requiere 30 adultos en el origen, paz, rey adulto y los recursos y rutas del asentamiento.

## Ajustes

Edita `simulation/civic_rules.gd` en el proyecto y vuelve a exportar para que el ejecutable use los cambios. Cada fila indica el efecto de cambiar únicamente ese valor. Los límites de edad, calendario y población también intervienen en las validaciones de guardado y los cálculos nativos. Conserva los valores de esos límites en campañas existentes. Las fracciones usan la escala de 0 a 1. Mantén positivos los periodos y los divisores.


### Calendario, alimentación y familia

| Ajuste y valor | Función | Al subirlo o activarlo | Al bajarlo o desactivarlo |
|---|---|---|---|
| `YEAR` · 360 | Días por año regional. | Más días por año y más espera entre consejos | Años y consejos más frecuentes |
| `HUMAN_LIMIT` · 4000 | Habitantes vivos por reino, incluidas sus aldeas. | Más residentes por corona y más carga de cálculo | Más ocupaciones pendientes y menos nacimientos |
| `ADULT` · 18 | Edad para trabajar, reclutarse y formar una familia. | La adultez llega más tarde | Las personas se incorporan antes |
| `SENIOR` · 60 | Inicio de la vejez y fin de las nuevas parejas. | Más años antes de la vejez | La vejez empieza antes |
| `MATERNAL_LIMIT` · 48 | Primera edad sin nuevas gestaciones. | Más años fértiles para las madres | Menos años fértiles |
| `MIN_SATIETY` · .50 | Fracción de saciedad mínima de cada progenitor. | Menos parejas cumplen la condición | Más concepciones con hambre |
| `BIRTH_COST` · .25 | Fracción de saciedad consumida por progenitor al nacer. | Se consume más alimento después del parto | Menor necesidad de reponer saciedad |
| `PARENT_SHARE` · .50 | Peso de la media parental en velocidad y metabolismo. | Mayor parecido con los padres | Mayor variación individual |
| `CHILD_LIMITS` · 18–29 → 6, 30–39 → 4, 40–47 → 2, 48–59 → 1 | Edad exclusiva y máximo de hijos acumulados. | Más hijos por franja o cambio de franja más tarde | Menos hijos o reducción más temprana |
| `NUTRITION_PERIOD` · 30 | Días entre evaluaciones de hambre. | El hambre daña con menor frecuencia | El hambre daña más a menudo |
| `HUNGER_THRESHOLD` · .99 | Apetito que bloquea la curación y activa el daño sin comida. | El daño empieza con mayor hambre | Se bloquea antes la recuperación |
| `HUNGER_DAMAGE` · 1 | Puntos de salud perdidos por periodo de hambre. | La hambruna mata más rápido | Más tiempo para conseguir alimento |
| `RECOVERY` · 4 | Puntos recuperados por turno de curación en calma. | Curación más rápida sin hambre | Heridas más prolongadas |

### Sucesión y territorio

| Ajuste y valor | Función | Al subirlo o activarlo | Al bajarlo o desactivarlo |
|---|---|---|---|
| `MONTH` · 30 | Días de simulación por mes. | Meses y controles de paz más espaciados | Meses y controles más breves |
| `MIN_MONTHS` · 1 | Espera mínima entre fallecimiento y coronación. | Más espera mínima por la corona | Puede haber sucesiones más tempranas |
| `MAX_MONTHS` · 4 | Espera máxima para una sucesión con candidato disponible. | Permite interregnos más largos | Acorta la espera máxima |
| `WAR_MAX` · 10 | Valor máximo del atributo de guerra de un jefe. | Amplía el rango posible de guerra | Limita la bonificación militar |
| `CHIEF_CLAIM` · 5 | Influencia que el jefe aporta al centro poblado. | Más influencia del cargo sobre tierra libre | Menos expansión desde la plaza |
| `KING_CLAIM` · 5 | Influencia adicional de la corona en la capital. | Más influencia del cargo sobre tierra libre | Menos expansión desde la plaza |

### Reclutamiento y marcha

| Ajuste y valor | Función | Al subirlo o activarlo | Al bajarlo o desactivarlo |
|---|---|---|---|
| `CAPTAIN_PACE` · .84 | Fracción de la velocidad del capitán al dirigir una marcha. | El capitán avanza más deprisa | La columna avanza con más calma |
| `RANK_DELAY` · 12 | Tope en días del escalonamiento al salir en formación. | La salida se reparte en más turnos | Salen más juntos |
| `LEVY_AFTER` · 15 | Población que debe superarse para reclutar. | Se necesita más población para reclutar | Aldeas más pequeñas pueden reclutar |
| `BASE_PERCENT` · 35 | Porcentaje de adultos reclutables sin jefe. | Más plazas militares y menos trabajadores libres | Más trabajadores disponibles y menos plazas |
| `CHIEF_PERCENT` · 1 | Puntos porcentuales adicionales por tener jefe. | Más plazas militares y menos trabajadores libres | Más trabajadores disponibles y menos plazas |
| `WAR_PERCENT` · 2 | Puntos porcentuales extra por punto de guerra del jefe. | Más plazas militares y menos trabajadores libres | Más trabajadores disponibles y menos plazas |

### Diplomacia y guerra

| Ajuste y valor | Función | Al subirlo o activarlo | Al bajarlo o desactivarlo |
|---|---|---|---|
| `PRESTIGE_INITIAL` · 42 | Prestigio al crear una casa. | La corona gana influencia antes | Cuesta más alcanzar los umbrales |
| `PRESTIGE_SUCCESSION` · 40 | Referencia que se promedia con el prestigio al coronar. | La corona gana influencia antes | Cuesta más alcanzar los umbrales |
| `PRESTIGE_BREAK` · 8 | Penalización por romper deliberadamente un tratado. | La penalización es mayor | La recuperación es más fácil |
| `PRESTIGE_VICTORY` · 12 | Prestigio que aporta vencer en combate. | La corona gana influencia antes | Cuesta más alcanzar los umbrales |
| `PRESTIGE_DEFEAT` · 10 | Prestigio perdido por el vencido. | La penalización es mayor | La recuperación es más fácil |
| `PRESTIGE_EMPIRE` · 12 | Prestigio por establecer un imperio. | La corona gana influencia antes | Cuesta más alcanzar los umbrales |
| `ALLIANCE_SCORE` · 36 | Afinidad a partir de la cual se reconoce una alianza. | Se requiere mayor afinidad | Se forman alianzas con menor afinidad |
| `NEGOTIATE_YEARS` · 2 | Años mínimos antes de negociar por debilidad de la corte. | Negociaciones más tardías | Negociaciones más tempranas |
| `PEACE_STABILITY` · 38 | Estabilidad por debajo de la cual la corte busca negociar. | Más cortes consideran negociar por inestabilidad | Solo lo hacen las más inestables |
| `PEACE_FATIGUE` · 38 | Fatiga por encima de la cual la corte contempla negociar. | Se tolera más desgaste | La negociación llega antes |
| `PRESTIGE_CREATE` · 60 | Prestigio para fundar una alianza por iniciativa de la IA. | Más exigencia para esa decisión autónoma | Más reinos cumplen el requisito |
| `PRESTIGE_JOIN` · 50 | Prestigio para ingresar en una alianza por iniciativa de la IA. | Más exigencia para esa decisión autónoma | Más reinos cumplen el requisito |
| `PRESTIGE_WAR` · 50 | Prestigio mínimo para iniciar una guerra autónoma. | Más exigencia para esa decisión autónoma | Más reinos cumplen el requisito |
| `BAD_OPINION` · -15 | Opinión máxima para una guerra de conquista. | Una rivalidad más leve permite atacar | Se exige mayor hostilidad |
| `STALEMATE_YEARS` · 3 | Años sin avances ni bajas antes de negociar la paz. | Se toleran más años sin avances | La paz por estancamiento llega antes |
| `MUTUAL_LOSSES` · 21 | Bajas mínimas por bando para pactar la paz. | Se requieren más bajas en ambos bandos | La paz se alcanza con menos bajas |
| `PEACE_YEARS` · 8 | Años de tregua tras la paz. | Treguas más largas | Puede reanudarse antes la guerra |
| `CONQUEST_LOYALTY` · 42 | Lealtad inicial de una aldea conquistada. | Las aldeas comienzan más leales | Mayor riesgo inicial de rebelión |
| `CONQUEST_GRACE` · 3 | Años de tregua local después de una conquista. | Más años de tregua y malestar posterior a la conquista | La integración empieza antes |
| `RAZE_FOREIGN` · true | Destruir la aldea de otra especie tras la victoria. | Activado, la conquista entre especies arrasa estructuras | Desactivado, conserva las estructuras supervivientes |
| `NAVAL_CAPACITY` · 7 | Plazas militares por barco. | Más soldados por viaje | Expediciones más pequeñas |
| `PRESTIGE_YEAR` · 2 | Prestigio por año estable en tiempos de paz. | La corona gana influencia antes | Cuesta más alcanzar los umbrales |
| `PRESTIGE_STABILITY` · 50 | Estabilidad mínima para ganar prestigio en paz. | Menos cortes obtienen el aumento anual | Más cortes lo obtienen |
| `SURRENDER_HEALTH` · 10 | Salud máxima para que un defensor herido se rinda. | Los defensores heridos se rinden antes | Resisten con menos salud |

### Colonización y lealtad

| Ajuste y valor | Función | Al subirlo o activarlo | Al bajarlo o desactivarlo |
|---|---|---|---|
| `COLONY_ADULTS` · 30 | Adultos de la aldea de origen necesarios para enviar colonos. | Se retrasa la expansión colonial | Se puede salir desde aldeas más pequeñas |
| `COLONY_BUILDINGS` · 7 | Edificios terminados necesarios antes de explorar. | Se retrasa la expansión colonial | Se puede salir desde aldeas más pequeñas |
| `LOYALTY_MIN` · -100 | Valor mínimo de lealtad de una aldea. | Menos margen para acumular descontento | Permite lealtades más negativas |
| `LEVY_LOYALTY` · 40 | Lealtad mínima para atender una leva de la corona. | Menos aldeas aportan tropas | Más aldeas atienden a la corona |
| `REBEL_BELOW` · 0 | Solo por debajo de este valor puede alzarse un jefe. | Los jefes pueden rebelarse antes | Se necesita más descontento |
| `REBEL_RADIUS` · 150 | Distancia máxima entre plazas vecinas que se suman al alzamiento. | Se pueden unir aldeas más lejanas | Se forman grupos más locales |
| `REBEL_LOYALTY` · 76 | Lealtad inicial de cada aldea que apoya a la nueva corona. | Las aldeas comienzan más leales | Mayor riesgo inicial de rebelión |
| `LOYALTY_RECOVERY` · 8 | Límite de recuperación anual de lealtad. | Permite recuperar más puntos por año | La recuperación anual queda más limitada |
| `LOYALTY_LOSS` · 11 | Límite de pérdida anual de lealtad. | Permite perder más puntos por año | La pérdida anual queda más limitada |
| `DOMAIN_ALLOWANCE` · 3 | Aldeas que puede gobernar una corona sin penalización por extensión. | Más aldeas sin penalización | Las grandes coronas sufren antes |
| `DOMAIN_COST` · 2 | Pérdida anual por cada aldea por encima de esa capacidad. | Más descontento en esta situación | Menos pérdida de lealtad |
| `CAPITAL_DISTANCE` · 60 | Casillas desde la capital por cada tramo que reduce la lealtad. | Se necesita más distancia para acumular presión | Aumenta el coste de gobernar aldeas lejanas |
| `DISTANCE_COST` · 2 | Pérdida anual por tramo de distancia a la capital. | Más descontento en esta situación | Menos pérdida de lealtad |
| `RECENT_CONQUEST_COST` · 3 | Pérdida adicional anual en los primeros años de conquista. | Más descontento en esta situación | Menos pérdida de lealtad |
| `INTEGRATION_RECOVERY` · 2 | Recuperación anual al terminar el periodo de conquista reciente. | Más recuperación de lealtad en esta situación | Menor recuperación |

### Factores de lealtad

| Ajuste y valor | Función | Al subirlo o activarlo | Al bajarlo o desactivarlo |
|---|---|---|---|
| `LOYALTY_DEVELOPED` · 2 | Presión anual de una aldea con 18 habitantes y 7 edificios. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_SMALL` · 2 | Recuperación anual de una aldea pequeña. | Más recuperación de lealtad en esta situación | Menor recuperación |
| `LOYALTY_POPULATION` · 2 | Presión si la aldea iguala o supera la población de la capital. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_SCARCITY` · 5 | Presión adicional por escasez de comida. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_SURPLUS` · 2 | Recuperación con más de dos raciones por persona. | Más recuperación de lealtad en esta situación | Menor recuperación |
| `LOYALTY_UNREST` · 6 | Máxima presión por disturbios. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_HOSTILE` · 3 | Presión por mala relación con el señor directo. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_BOND` · 4 | Recuperación por un vínculo fuerte con el señor. | Más recuperación de lealtad en esta situación | Menor recuperación |
| `CONTACT_YEARS` · 5 | Años sin contacto que activan el aislamiento. | Más tiempo sin contacto antes de perder lealtad | El aislamiento pesa antes |
| `LOYALTY_ISOLATION` · 2 | Presión por falta de contacto. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_CONTACT` · 1 | Recuperación por contacto reciente. | Más recuperación de lealtad en esta situación | Menor recuperación |
| `LOYALTY_CULTURE` · 1 | Presión por cada diferencia de cultura o fe. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_AMBITION` · 2 | Presión adicional por ambición del jefe. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_WAR` · 2 | Presión adicional en guerra. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_WEAKNESS` · 3 | Presión cuando falta rey o la guardia de la capital es inferior. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_SECURITY` · 2 | Recuperación cuando el gobierno sí protege a sus aldeas. | Más recuperación de lealtad en esta situación | Menor recuperación |
| `LOYALTY_RELIEF` · 4 | Recuperación al recibir refuerzos en un asedio. | Más recuperación de lealtad en esta situación | Menor recuperación |
| `LOYALTY_ABANDONED` · 3 | Presión de una aldea asediada sin ayuda. | Más descontento en esta situación | Menos pérdida de lealtad |
| `LOYALTY_RIVAL` · 5 | Presión por un pretendiente al trono. | Más descontento en esta situación | Menos pérdida de lealtad |
| `COURT_RELIEF` · 7 | Máxima recuperación anual por buen gobierno. | Más recuperación de lealtad en esta situación | Menor recuperación |
| `COURT_DISCONTENT` · 12 | Máxima presión anual desde la corte. | Más descontento en esta situación | Menos pérdida de lealtad |
| `RECOGNITION_YEARS` · 3 | Duración mínima para negociar la independencia por equilibrio de fuerzas. | Se tarda más en reconocer la independencia | Se puede reconocer antes |
| `CIVIL_COMBAT_DEFAULT` · false | Defensa civil ante la propia especie al crear un mundo. | Activado, se permite defensa entre humanos al empezar | Desactivado, se necesita activar la opción durante la partida |

