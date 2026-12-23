extends RefCounted

# Tile = short title, dispatch key, pixel icon, optional full tooltip.
# Add a section or a tile here without changing hit tests or panel geometry.
const EDIT:="Edición del mundo"
const Terrain=preload("res://world/terraform.gd")
# The palette places the two height tools on the right of the grid.
const TERRAIN:=[
	["Agua","water","water","Agua · Traza un río o abre un lago"],
	["Profunda","deep","deep","Agua profunda · Excava mares y fosas"],
	["Bajíos","shallow","shallow","Agua poco profunda · Dibuja orillas y lagunas"],
	["Tierra","land","grass","Tierra · Crea islas o recupera terreno inundado"],
	["Elevar","raise","lift","Elevar terreno · Mantén pulsado para subir el suelo"],
	["Colina","hill","hill","Colina · Forma una loma con pendientes suaves"],
	["Montaña","mountain","mountain","Montaña · Levanta una cordillera rocosa"],
	["Suavizar","smooth","smooth","Suavizar terreno · Redondea los desniveles"],
	["Restaurar","restore","restore","Restaurar naturaleza · Limpia cenizas y favorece los brotes"],
	["Reducir","lower","dig","Reducir terreno · Mantén pulsado para excavar"]
]
const EDIT_IDS:=[Terrain.WATER,Terrain.DEEP,Terrain.SHALLOW,Terrain.LAND,Terrain.RAISE,
	Terrain.HILL,Terrain.MOUNTAIN,Terrain.SMOOTH,Terrain.RESTORE,Terrain.LOWER]
const WORLD:={
	"Entorno":[
		["Ecosistema",KEY_F2,"tree"],["Fauna",KEY_TAB,"paw","Seguir fauna"],
		["Sembrar",KEY_P,"sprout","Sembrar manzano"],["Recoger",KEY_F,"fruit","Recoger fruta"],
		["Extraer",KEY_X,"axe","Talar o extraer"],["Día / noche",KEY_N,"sun","Día o noche"],
		["Ciclo solar",KEY_C,"cycle"],["Río",KEY_0,"boat","Río · Puerto y navegación"]],
	"Clima":[
		["Automático","weather_auto","cycle"],["Despejado","weather_clear","sun"],
		["Lluvia","weather_rain","rain"],["Tormenta","weather_storm","bolt"],
		["Último rayo","weather_last","pin","Ir al último rayo"]],
	EDIT:TERRAIN
}
const ARMS:={
	"Naturaleza":[["Rayo",KEY_F17,"bolt"],["Incendiar",KEY_F15,"flame"],["Apagar",KEY_F16,"drop","Apagar incendio"]],
	"Poderes":[["Agujero negro",KEY_F18,"hole"],["Bomba Zar",KEY_F19,"tsar"],
		["Bomba nuclear",KEY_F20,"nuke"],["Guantelete",KEY_F21,"snap","Eclipse mundial · 50 % de la población"]]
}
const REALMS:={
	"Gobierno":[
		["Gobierno",KEY_K,"crown"],["Casas","houses","home","Casas y población"],
		["Guerras","wars","arms"],["Incitar a guerra","incite","flame","Elige atacante y objetivo"],
		["Paz","peace","dove","Elige dos reinos para formar una alianza"],["Diplomacia","relations","peace"],
		["Ejército",KEY_BRACKETRIGHT,"shield"],["Anales","journal","book","Anales del mundo"],
		["Civiles combaten","civil_combat","arms","Permitir defensa civil ante invasores de la misma especie"],
		["Depuración","debug","chart","Aldeas, ejércitos, lealtad y objetivos"]],
	"Aldeas":[
		["Centrar",KEY_B,"pin","Centrar aldea"],["Rutas",KEY_V,"road","Aldeas y rutas"],
		["Viaje",KEY_Y,"flag","Seguir viaje"],["Habitantes",KEY_F4,"people"],
		["Familias",KEY_L,"heart"],["Oficios",KEY_O,"hammer"],["Puerto",KEY_0,"boat","Puerto y navegación"],
		["Cultivos",KEY_J,"wheat"],["Viviendas",KEY_U,"home"]],
	"Desarrollo":[
		["Tecnología",KEY_I,"lamp"],["Cultura",KEY_Z,"temple","Cultura y religión"],
		["Barrios",KEY_8,"tower","Barrios y defensa"],["Murallas",KEY_BRACKETLEFT,"border","Caminos y murallas"],
		["Molino",KEY_COMMA,"mill","Molino, establo y mansión"]],
	"Territorio":[
		["Territorios","land","map","Mostrar territorios"],["Fronteras","lines","border","Mostrar fronteras"],
		["Nombres","names","tag","Mostrar nombres de reinos y aldeas"],["Información","info","info","Mostrar información territorial"],
		["Alianzas","allies","peace","Mostrar alianzas"],["Enemigos","enemies","skull","Mostrar enemigos"],
		["Guerras","wars_map","arms","Mostrar guerras activas"],["Disputas","disputed","flag","Mostrar regiones disputadas"],
		["Ejércitos","columns","shield","Ver ejércitos"],
		["Por reinos","original_colors","crown","Alternar entre colores originales y colores de alianzas"]]
}
const SETTINGS:={
	"Partida":[["Guardar",KEY_F5,"save","Guardar partida"],["Cargar",KEY_F9,"folder","Cargar, copiar o crear partida"],["Nueva",KEY_R,"plus","Nueva partida con otra semilla"]],
	"Gráficos":[["Pantalla",KEY_F11,"screen","Pantalla completa"],["Sombras","shadows","tree"],["Oclusión","ssao","sun","Oclusión ambiental"],["Rendimiento",KEY_F3,"chart"]],
	"Audio":[["Sonido","sound","music","Audio y música"]],
	"Vista":[["Panorámica",KEY_HOME,"expand","Mundo completo"],["Margen","margin","border","Margen exterior"],["Río",KEY_H,"boat","Volver al río"],["Copas",KEY_T,"tree","Despejar copas"]],
	"Controles":[["Ayuda",KEY_F1,"keys","Controles y atajos"],["Soltar",KEY_ESCAPE,"cross","Soltar selección"]],
	"Ejemplos":[["Aldeas",KEY_F8,"home"],["Reinos",KEY_F7,"crown"],["Tecnología",KEY_F10,"lamp"],
		["Culturas",KEY_F12,"temple"],["Navegación",KEY_9,"boat"],["Barrios",KEY_7,"tower"],["Molino",KEY_PERIOD,"mill"]],
	"Batallas":[["Guerra",KEY_F6,"arms","Ejemplo de guerra"],["Arqueros",KEY_MINUS,"shield","Batalla de arqueros"],
		["Asedio",KEY_EQUAL,"tower","Asedio de la muralla"],["Territorios",KEY_BACKSLASH,"map","Ejemplo territorial"],
		["Dos guerras",KEY_F13,"flag"],["Guerra civil",KEY_F14,"skull","Ejemplo de guerra civil"]]
}
