extends RefCounted

# Los índices de aldeas y personas nunca se reciclan. Una sede despoblada
# conserva sus registros para el árbol familiar, el comercio y la recarga.
const Land=preload("res://world/occupation.gd")
var dormant:Dictionary={}

func _buildings(t) -> int:
	var count:=Land.buildings(t)
	for i in t.huts.size():
		if t.huts[i].stage>=4 and t.damage.leveled(t.Damage.HOUSE,i): count-=1
	return count

func successor(net,old:int) -> int:
	var best:=-1
	var most:=-1
	for i in net.realms.seats.size():
		if i==old or net.realms.crown_of(i)!=old or net.towns[i].living.is_empty(): continue
		var count:=_buildings(net.towns[i])
		if count>most:
			most=count
			best=i
	return best

# Cut only this seat from the oath tree. Children keep their original
# sovereign, including indirect vassals of a province that has fallen.
func detach(net,i:int):
	var r=net.realms
	var cap:int=r.crown_of(i)
	if cap==i: return
	for child in r.lords.keys():
		if r.lords[child]==i: r.lords.erase(child)
	r.lords.erase(i)
	r.seats[i].capital=i
	r.revision+=1
	net.campaign.autonomy[i]=0

func _move_relations(net,old:int,to:int):
	var r=net.realms
	var s=net.strategy
	for j in r.seats.size():
		if j in [old,to]: continue
		var a:Vector2i=r.pair(old,j)
		var b:Vector2i=r.pair(to,j)
		var local:Dictionary=r.ties[b]
		r.ties[b]=r.ties[a]
		r.ties[a]=local
		for table in [r.court.accords,s.treaties]:
			table.erase(b)
			if table.has(a):
				table[b]=table[a]
				table.erase(a)
		if r.court.accords.has(b) and r.court.accords[b].payer==old: r.court.accords[b].payer=to
		if not s.enemies.has(a): continue
		var w:Dictionary=s.wars[s.enemies[a]]
		s.enemies[b]=w.id
		s.enemies.erase(a)
		w.pairs[w.pairs.find(a)]=b
		w.attacks[b]=to if w.attacks[a]==old else w.attacks[a]
		w.attacks.erase(a)
		if to not in w.participants:
			w.participants.append(to)
			w.losses[to]=0
			w.fatigue[to]=w.fatigue[old]
		for field in ["initiator","defended","target"]:
			if w.get(field)==old: w[field]=to
		if w.has("target"): w.name=r.place_name(w.initiator)+" → "+r.place_name(w.target)
		for f in s.fronts:
			if f.pair!=a: continue
			f.pair=b
			if f.crown==old: f.crown=to
		net.territory.ceasefire(a)
	for row in s.occupations.values():
		if row[1]==old: row[1]=to
	for i in s.pending_annexations:
		if s.occupations.has(i) and s.occupations[i][0]==old: s.occupations[i][0]=to
	for row in s.rebellions.values():
		if row[0]==old: row[0]=to
	if s.rebellions.has(old):
		s.rebellions[to]=s.rebellions[old]
		s.rebellions.erase(old)
	r.enemies=s.enemies
	s._update_belligerents()
	s.diplomacy_revision+=1
	r.relations_revision+=1

func relocate(net,old:int,to:int):
	var r=net.realms
	var group:Array=r.branch(old)
	# Promoting a nested village reverses only the path to its old ruler.
	var cursor:=to
	var path:Array[int]=[]
	while cursor!=old:
		path.append(cursor)
		cursor=r.lord(cursor)
	for i in group:
		if i==old: continue
		var lord:int=r.lord(i)
		if i in path:
			var index:=path.find(i)
			lord=path[index-1] if index>0 else to
		if lord==old or lord==to: r.lords.erase(i)
		else: r.lords[i]=lord
		r.seats[i].capital=to
		if r.court.active: r.court.houses[i].lord=r.lord(i)
	r.revision+=1
	net.campaign.autonomy[to]=0
	_move_relations(net,old,to)
	r.relocate_crown(old,to)
	net.heraldry.relocate(net,old,to)
	net.strategy._realign(net,group)
	r.record(net.towns[old].family.clock,"La capital de %s se traslada a %s"%[r.place_name(old),r.place_name(to)])

func extinguish(net,i:int):
	var s=net.strategy
	var r=net.realms
	for key:Vector2i in s.enemies.keys():
		if not s.enemies.has(key) or i not in [key.x,key.y]: continue
		var w:Dictionary=s.wars[s.enemies[key]]
		if w.has("target") and i in [w.initiator,w.target]:
			w.winner=w.target if i==w.initiator else w.initiator
			s.settle(net,w.id,-1,"El reino ha desaparecido")
		else: s.peace(net,key.x,key.y,"El reino ha desaparecido",true)
	for key:Vector2i in r.court.accords.keys():
		if i in [key.x,key.y]: r.court.accords.erase(key)
	for j in r.seats.size():
		if i==j: continue
		var key:Vector2i=r.pair(i,j)
		if r.ties[key].score>=r.ALLY: r._change(key,net.towns[i].family.clock,-r.ties[key].score,"despoblación")
	s._lift(i)
	r.vacancies.erase(i)
	net.changed(i)

func reconcile(net):
	var r=net.realms
	if net.mode==net.WAR: return
	for i in r.seats.size():
		var t=net.towns[i]
		if not t.living.is_empty():
			if dormant.erase(i): r.revision+=1
			continue
		if dormant.has(i) or not t.settled(): continue
		dormant[i]=true
		r.revision+=1
		net.strategy._release_oaths(net,[i])
		if r.crown_of(i)==i:
			var next:=successor(net,i)
			if next>=0: relocate(net,i,next)
		else: detach(net,i)
		extinguish(net,i)
		net.territory._politics(net)

