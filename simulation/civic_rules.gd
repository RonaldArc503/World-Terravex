extends RefCounted

# Las duraciones regionales usan días de simulación. La velocidad del juego
# cambia el tiempo real que transcurre, no los umbrales.
const YEAR:=360 # Días por año regional.
const HUMAN_LIMIT:=4000 # Habitantes vivos por reino, incluidas sus aldeas.
const ADULT:=18 # Edad para trabajar, reclutarse y formar una familia.
const SENIOR:=60 # Inicio de la vejez y fin de las nuevas parejas.
const MATERNAL_LIMIT:=48 # Primera edad sin nuevas gestaciones.
const MIN_SATIETY:=.50 # Fracción de saciedad mínima de cada progenitor.
const BIRTH_COST:=.25 # Fracción de saciedad consumida por progenitor al nacer.
const PARENT_SHARE:=.50 # Peso de la media parental en velocidad y metabolismo.
const CHILD_LIMITS:=[[30,6],[40,4],[48,2],[60,1]] # Edad exclusiva y máximo de hijos acumulados.
const NUTRITION_PERIOD:=30 # Días entre evaluaciones de hambre.
const HUNGER_THRESHOLD:=.99 # Apetito que bloquea la curación y activa el daño sin comida.
const HUNGER_DAMAGE:=1 # Puntos de salud perdidos por periodo de hambre.
const RECOVERY:=4 # Puntos recuperados por turno de curación en calma.

const MONTH:=30 # Días de simulación por mes.
const MIN_MONTHS:=1 # Espera mínima entre fallecimiento y coronación.
const MAX_MONTHS:=4 # Espera máxima para una sucesión con candidato disponible.
const WAR_MAX:=10 # Valor máximo del atributo de guerra de un jefe.
const CHIEF_CLAIM:=5 # Influencia que el jefe aporta al centro poblado.
const KING_CLAIM:=5 # Influencia adicional de la corona en la capital.

const CAPTAIN_PACE:=.84 # Fracción de la velocidad del capitán al dirigir una marcha.
const RANK_DELAY:=12 # Tope en días del escalonamiento al salir en formación.
const LEVY_AFTER:=15 # Población que debe superarse para reclutar.
const BASE_PERCENT:=35 # Porcentaje de adultos reclutables sin jefe.
const CHIEF_PERCENT:=1 # Puntos porcentuales adicionales por tener jefe.
const WAR_PERCENT:=2 # Puntos porcentuales extra por punto de guerra del jefe.

const PRESTIGE_INITIAL:=42 # Prestigio al crear una casa.
const PRESTIGE_SUCCESSION:=40 # Referencia que se promedia con el prestigio al coronar.
const PRESTIGE_BREAK:=8 # Penalización por romper deliberadamente un tratado.
const PRESTIGE_VICTORY:=12 # Prestigio que aporta vencer en combate.
const PRESTIGE_DEFEAT:=10 # Prestigio perdido por el vencido.
const PRESTIGE_EMPIRE:=12 # Prestigio por establecer un imperio.
const ALLIANCE_SCORE:=36 # Afinidad a partir de la cual se reconoce una alianza.
const NEGOTIATE_YEARS:=2 # Años mínimos antes de negociar por debilidad de la corte.
const PEACE_STABILITY:=38 # Estabilidad por debajo de la cual la corte busca negociar.
const PEACE_FATIGUE:=38 # Fatiga por encima de la cual la corte contempla negociar.
const PRESTIGE_CREATE:=60 # Prestigio para fundar una alianza por iniciativa de la IA.
const PRESTIGE_JOIN:=50 # Prestigio para ingresar en una alianza por iniciativa de la IA.
const PRESTIGE_WAR:=50 # Prestigio mínimo para iniciar una guerra autónoma.
const BAD_OPINION:=-15 # Opinión máxima para una guerra de conquista.
const STALEMATE_YEARS:=3 # Años sin avances ni bajas antes de negociar la paz.
const MUTUAL_LOSSES:=21 # Bajas mínimas por bando para pactar la paz.
const PEACE_YEARS:=8 # Años de tregua tras la paz.
const CONQUEST_LOYALTY:=42 # Lealtad inicial de una aldea conquistada.
const CONQUEST_GRACE:=3 # Años de tregua local después de una conquista.
const RAZE_FOREIGN:=true # Destruir la aldea de otra especie tras la victoria.
const NAVAL_CAPACITY:=7 # Plazas militares por barco.
const PRESTIGE_YEAR:=2 # Prestigio por año estable en tiempos de paz.
const PRESTIGE_STABILITY:=50 # Estabilidad mínima para ganar prestigio en paz.
const SURRENDER_HEALTH:=10 # Salud máxima para que un defensor herido se rinda.

const COLONY_ADULTS:=30 # Adultos de la aldea de origen necesarios para enviar colonos.
const COLONY_BUILDINGS:=7 # Edificios terminados necesarios antes de explorar.
const LOYALTY_MIN:=-100 # Valor mínimo de lealtad de una aldea.
const LEVY_LOYALTY:=40 # Lealtad mínima para atender una leva de la corona.
const REBEL_BELOW:=0 # Solo por debajo de este valor puede alzarse un jefe.
const REBEL_RADIUS:=150 # Distancia máxima entre plazas vecinas que se suman al alzamiento.
const REBEL_LOYALTY:=76 # Lealtad inicial de cada aldea que apoya a la nueva corona.
const LOYALTY_RECOVERY:=8 # Límite de recuperación anual de lealtad.
const LOYALTY_LOSS:=11 # Límite de pérdida anual de lealtad.
const DOMAIN_ALLOWANCE:=3 # Aldeas que puede gobernar una corona sin penalización por extensión.
const DOMAIN_COST:=2 # Pérdida anual por cada aldea por encima de esa capacidad.
const CAPITAL_DISTANCE:=60 # Casillas desde la capital por cada tramo que reduce la lealtad.
const DISTANCE_COST:=2 # Pérdida anual por tramo de distancia a la capital.
const RECENT_CONQUEST_COST:=3 # Pérdida adicional anual en los primeros años de conquista.
const INTEGRATION_RECOVERY:=2 # Recuperación anual al terminar el periodo de conquista reciente.

const LOYALTY_DEVELOPED:=2 # Presión anual de una aldea con 18 habitantes y 7 edificios.
const LOYALTY_SMALL:=2 # Recuperación anual de una aldea pequeña.
const LOYALTY_POPULATION:=2 # Presión si la aldea iguala o supera la población de la capital.
const LOYALTY_SCARCITY:=5 # Presión adicional por escasez de comida.
const LOYALTY_SURPLUS:=2 # Recuperación con más de dos raciones por persona.
const LOYALTY_UNREST:=6 # Máxima presión por disturbios.
const LOYALTY_HOSTILE:=3 # Presión por mala relación con el señor directo.
const LOYALTY_BOND:=4 # Recuperación por un vínculo fuerte con el señor.
const CONTACT_YEARS:=5 # Años sin contacto que activan el aislamiento.
const LOYALTY_ISOLATION:=2 # Presión por falta de contacto.
const LOYALTY_CONTACT:=1 # Recuperación por contacto reciente.
const LOYALTY_CULTURE:=1 # Presión por cada diferencia de cultura o fe.
const LOYALTY_AMBITION:=2 # Presión adicional por ambición del jefe.
const LOYALTY_WAR:=2 # Presión adicional en guerra.
const LOYALTY_WEAKNESS:=3 # Presión cuando falta rey o la guardia de la capital es inferior.
const LOYALTY_SECURITY:=2 # Recuperación cuando el gobierno sí protege a sus aldeas.
const LOYALTY_RELIEF:=4 # Recuperación al recibir refuerzos en un asedio.
const LOYALTY_ABANDONED:=3 # Presión de una aldea asediada sin ayuda.
const LOYALTY_RIVAL:=5 # Presión por un pretendiente al trono.
const COURT_RELIEF:=7 # Máxima recuperación anual por buen gobierno.
const COURT_DISCONTENT:=12 # Máxima presión anual desde la corte.
const RECOGNITION_YEARS:=3 # Duración mínima para negociar la independencia por equilibrio de fuerzas.
const CIVIL_COMBAT_DEFAULT:=false # Defensa civil ante la propia especie al crear un mundo.

static func child_limit(age:int) -> int:
	if age<ADULT or age>=SENIOR: return 0
	for band in CHILD_LIMITS:
		if age<band[0]: return band[1]
	return 0

static func percent(war:int) -> int:
	return clampi(BASE_PERCENT+(CHIEF_PERCENT+war*WAR_PERCENT if war>=0 else 0),0,100)

static func quota(population:int,adults:int,war:int) -> int:
	return adults*percent(war)/100 if population>LEVY_AFTER else 0
