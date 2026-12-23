extends RefCounted

const Town=preload("res://simulation/settlement.gd")

# Shared with native/decision.hpp. Multiple attempts can be appropriate when
# earlier destinations are blocked. Always commit them in resident order.
enum {
	SOW=1<<0, WATER=1<<1, DELIVER=1<<2, MEET=1<<3,
	DRINK=1<<4, FISH=1<<5, BREAD=1<<6, GRAIN=1<<7, FRUIT=1<<8,
	SERVE=1<<9, REST=1<<10, CHILD=1<<11, SEEKER=1<<12, SPREAD=1<<13,
	CONSTRUCTION=1<<14, FARM_FIRST=1<<15, BUILD_FIRST=1<<16, STOCK_FIRST=1<<17,
	CHECK_HOUSING=1<<18, FARM_HOUSING=1<<19, STOCK_HOUSING=1<<20,
	PUBLIC_WORKS=1<<21, MILL=1<<22, SPECIALIST=1<<23, BUILDER=1<<24,
	WOOD=1<<25, STONE=1<<26, HAUL=1<<27, GATHER=1<<28, STROLL=1<<29, TEACH=1<<30
}

static func choose(t:Town,p:Town.Person):
	var n:=t.living.size()
	var slot:=-1
	if p.home<0 and p.trips==0 and n>=24 and not p.booked and p.cargo==Town.EMPTY and t.nav.occupied[t.nav.index(p.cell)]>12:
		slot=int((t.tick+t.number)%3==0)
	var inputs:=PackedFloat64Array([
		p.cargo,int(p.booked),p.thirst,p.appetite,p.energy,
		t.port.fish-t.port.held,t.mill.bread-t.mill.held,t.grain-t.held_grain,
		t._voyage_grain,t.pantry-t.held_meals,t.specialty,p.meals%3,
		p.service.unit,p.age,n,p.home,p.trips,t._new_seekers,slot,
		t.huts.size()-t.completed,p.id%6,p.trade,t.pantry,t.grain
	])
	var plan:int=ClassDB.class_call_static(&"AmberMotion",&"orders",inputs)
	if plan&(SOW|WATER):
		if not t._plan(p,Town.SOW if plan&SOW else Town.WATER,t.fields[p.plot].gate,26): p.remaining=8
		return
	if plan&DELIVER:
		var dest:=t.site.store if p.cargo==Town.FRUIT else t.huts[p.hut].door
		if not t._plan(p,Town.DELIVER,dest,6): p.remaining=8
		return
	if plan&MEET:
		t._plan(p,Town.MEET,t.port.pier(t) if p.id in t.port.crew else t.wards.muster(t,p.id),0)
		return
	if plan&DRINK and t._plan(p,Town.DRINK,t.wards.water(t,p),16): return
	if plan&FISH and t._plan(p,Town.EAT,t.wards.meal(t,p,t.site.store),14):
		t.port.held+=1
		p.reserved=1
		return
	if plan&BREAD and t._plan(p,Town.EAT,t.wards.meal(t,p,t.mill.door(1)),14):
		t.mill.held+=1
		p.reserved=2
		return
	if plan&GRAIN and t._plan(p,Town.EAT_GRAIN,t.wards.meal(t,p,t.huts[t.granary].door if t.granary>=0 else t.site.store),16):
		t.held_grain+=1
		return
	if plan&FRUIT and t._plan(p,Town.EAT,t.wards.meal(t,p,t.site.store),14):
		t.held_meals+=1
		return
	if plan&SERVE:
		t.guard.assign(t,p)
		return
	if plan&REST:
		var home:=p.home if t.eco.map.version>1 else p.id%2
		if home>=0 and t.damage.available(Town.Damage.HOUSE,home) and t.huts[home].stage==4 and t._plan(p,Town.REST,t.huts[home].door,48):
			p.hut=home
			return
		t._plan(p,Town.REST,p.cell,76)
		return
	if plan&SEEKER: t._new_seekers+=1
	if plan&SPREAD and t.wards.stroll(t,p): return
	if plan&CHILD:
		var near:=t.huts[p.home].door
		var offset:=Vector2i(t.rng.randi_range(-3,3),t.rng.randi_range(-3,3))
		var goal:=near+offset if p.cell.distance_squared_to(near)<25 else near
		if not t.nav.walkable(goal) or not t._plan(p,Town.ROAM,goal,t.rng.randi_range(9,30)): p.remaining=12
		return

	# Attempts with the same job cannot be merged. They can consume the
	# village's survey budget even when they fail to find a path.
	if plan&CONSTRUCTION and (t._build(p) or t._supply(p)): return
	if plan&FARM_FIRST and t._farm(p): return
	if plan&BUILD_FIRST and (t._build(p) or t._supply(p)): return
	if plan&STOCK_FIRST and t._store_material(p): return
	var incoming:=t.incoming(Town.FRUIT,-1)
	if incoming<((plan>>32)&7) and t._resource(p,Town.FRUIT,-1): return
	if incoming<((plan>>35)&7) and t._resource(p,Town.FRUIT,-1): return
	if plan&CHECK_HOUSING and n>t.family.beds(t,false):
		if plan&FARM_HOUSING and t._farm(p): return
		if t._build(p) or t._supply(p): return
		if plan&STOCK_HOUSING and t._store_material(p): return
	if plan&PUBLIC_WORKS and t.works.assign(t,p): return
	if plan&MILL and t.mill.assign(t,p): return
	var gather:=incoming<((plan>>38)&7)
	if plan&SPECIALIST:
		if plan&TEACH and t.trades.try_lesson(t,p): return
		if plan&BUILDER and t._build(p): return
		if plan&(WOOD|STONE):
			var good:=Town.WOOD if plan&WOOD else Town.STONE
			if t._supply(p,good) or t._store_material(p,good): return
		if plan&HAUL and t.depot>=0 and t._supply(p): return
		if plan&GATHER and gather and t._resource(p,Town.FRUIT,-1): return
		if t.tech.try_order(t,p) or t.trades.try_craft(t,p): return
	if t._farm(p) or t._build(p) or t._supply(p) or t._store_material(p): return
	if gather and t._resource(p,Town.FRUIT,-1): return
	if plan&STROLL and t.wards.stroll(t,p): return
	for i in 5:
		var dest:=t.site.store+Vector2i(t.rng.randi_range(-5,5),t.rng.randi_range(-4,5))
		if t.nav.walkable(dest) and t._plan(p,Town.ROAM,dest,t.rng.randi_range(10,27)): return
	p.remaining=12
