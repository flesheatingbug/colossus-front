class_name Campaign
extends RefCounted
## The rules of the campaign: money, building, rival empires and how a round plays out. Knows nothing about the screen.

const PATH := "user://campaign.save"
const VERSION := 1
const ARMY := 10 ## Most machines in one country.
const FORT_STRENGTH := [0, 350, 800, 1500]

var map: WorldMap
var map_seed := 0
var size := 42
var me := 0
var difficulty := 1
var fog := true
var hands_on := true ## Offers to let the player command battles.
var turn := 1
var credits: Array = [1210, 1210, 1210, 1210, 1210]
var dead: Array = []
## One a country: owner, units, capitol, fort, bays (none means no factory) and speed.
## A unit has id, kind, hp (0 to 1), kills, order (a country or -1), moved, home.
## A bay is empty ({}) or has kind and left.
var lands: Array = []
var next_id := 1
var news: Array = [] ## This round's [empire, sentence].
var rng := RandomNumberGenerator.new()
var _attacks: Array = []


static func start(options: Dictionary) -> Campaign:
	var c := Campaign.new()
	c.map_seed = options.get("seed", randi())
	c.rng.seed = c.map_seed + 7
	c.map = WorldMap.generate(c.map_seed, options.get("size", 42))
	c.size = c.map.countries.size()
	c.me = options.get("empire", 0)
	c.difficulty = options.get("difficulty", 1)
	c.fog = options.get("fog", true)
	c.hands_on = options.get("hands_on", true)
	for i in c.size:
		c.lands.append({"owner": -1, "units": [], "capitol": false, "fort": 0, "bays": [], "speed": 1})
	# capitols start far apart
	var homes: Array[int] = [c.rng.randi() % c.size]
	while homes.size() < 5:
		var best := -1.0
		var pick := 0
		for k in c.map.countries:
			if homes.has(k.index):
				continue
			var gap := INF
			for h in homes:
				gap = minf(gap, c.map.countries[h].pos.distance_to(k.pos))
			gap *= c.rng.randf_range(0.85, 1.0)
			if gap > best:
				best = gap
				pick = k.index
		homes.append(pick)
	c._shuffle(homes)
	for e in 5:
		c.lands[homes[e]].owner = e
		c.lands[homes[e]].capitol = true
	for l: Dictionary in c.lands:
		if l.owner < 0 and c.rng.randf() < 0.3:
			for n in 1 + int(c.rng.randf() < 0.4):
				l.units.append(c.new_unit(0 if c.rng.randf() < 0.7 else 1))
	return c


func new_unit(kind: int) -> Dictionary:
	next_id += 1
	return {"id": next_id - 1, "kind": kind, "hp": 1.0, "kills": 0, "order": -1, "moved": false, "home": -1}


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t


# ----- saving -----

func save() -> bool:
	var data := {"version": VERSION, "seed": map_seed, "size": size, "me": me, "difficulty": difficulty, "fog": fog, "hands_on": hands_on, "turn": turn, "credits": credits, "dead": dead, "lands": lands, "next_id": next_id, "rng": rng.state}
	# write beside the old save, then swap, so a crash can't leave half a file
	var f := FileAccess.open(PATH + ".new", FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(data)
	f.close()
	return f.get_error() == OK and DirAccess.rename_absolute(PATH + ".new", PATH) == OK


static func exists() -> bool:
	return FileAccess.file_exists(PATH)


static func erase() -> void:
	if exists():
		DirAccess.remove_absolute(PATH)


## The saved campaign, or null if there is none or it can't be used.
static func load_saved() -> Campaign:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null or f.get_length() < 8 or f.get_32() + 4 != f.get_length():
		return null
	f.seek(0)
	return from_data(f.get_var())


static func from_data(data: Variant) -> Campaign:
	if not _sound(data):
		return null
	var c := Campaign.new()
	c.map_seed = data.seed
	c.map = WorldMap.generate(c.map_seed, data.size)
	if c.map.countries.size() != data.size:
		return null
	for k: String in ["size", "me", "difficulty", "fog", "hands_on", "turn", "credits", "dead", "lands", "next_id"]:
		c.set(k, data[k])
	c.rng.state = data.rng
	for i in c.size:
		for u: Dictionary in c.lands[i].units:
			if not c.map.countries[i].borders.has(u.order):
				u.order = -1
	return c


static func _has(d: Variant, types: Dictionary) -> bool:
	if not d is Dictionary:
		return false
	for k: String in types:
		if typeof(d.get(k)) != types[k]:
			return false
	return true


## Checks everything a damaged or edited save could get wrong, before any of it is used.
static func _sound(d: Variant) -> bool:
	if not _has(d, {"version": TYPE_INT, "seed": TYPE_INT, "size": TYPE_INT, "me": TYPE_INT, "difficulty": TYPE_INT, "fog": TYPE_BOOL, "hands_on": TYPE_BOOL, "turn": TYPE_INT, "credits": TYPE_ARRAY, "dead": TYPE_ARRAY, "lands": TYPE_ARRAY, "next_id": TYPE_INT, "rng": TYPE_INT}):
		return false
	if d.version != VERSION or d.size < 5 or d.size > 100 or d.lands.size() != d.size or d.credits.size() != 5:
		return false
	if d.me < 0 or d.me > 4 or d.difficulty < 0 or d.difficulty > 2:
		return false
	for k: Variant in d.credits + d.dead:
		if not k is int:
			return false
	for l: Variant in d.lands:
		if not _has(l, {"owner": TYPE_INT, "units": TYPE_ARRAY, "capitol": TYPE_BOOL, "fort": TYPE_INT, "bays": TYPE_ARRAY, "speed": TYPE_INT}):
			return false
		if l.owner < -1 or l.owner > 4 or l.fort < 0 or l.fort > 3 or l.speed < 1 or l.speed > 3 or l.units.size() > ARMY or l.bays.size() > 4:
			return false
		for u: Variant in l.units:
			if not _has(u, {"id": TYPE_INT, "kind": TYPE_INT, "hp": TYPE_FLOAT, "kills": TYPE_INT, "order": TYPE_INT, "moved": TYPE_BOOL, "home": TYPE_INT}):
				return false
			if u.kind < 0 or u.kind > 8 or not (u.hp > 0.0 and u.hp <= 1.0):
				return false
		for b: Variant in l.bays:
			if not b is Dictionary or not (b.is_empty() or (_has(b, {"kind": TYPE_INT, "left": TYPE_INT}) and b.kind >= 0 and b.kind <= 8)):
				return false
	return true


# ----- questions -----

func owned(e: int) -> Array:
	return range(size).filter(func(i: int) -> bool: return lands[i].owner == e)


func goal() -> int:
	return ceili(size * 0.7)


## Countries joined to one of the empire's capitols by its own land.
func supplied(e: int) -> Dictionary:
	var seen := {}
	var queue := []
	for i in size:
		if lands[i].owner == e and lands[i].capitol:
			seen[i] = true
			queue.append(i)
	while not queue.is_empty():
		for k in map.countries[queue.pop_back()].borders:
			if lands[k].owner == e and not seen.has(k):
				seen[k] = true
				queue.append(k)
	return seen


func worth(i: int) -> int:
	return map.countries[i].value + (160 if lands[i].capitol else 0)


func income(e: int) -> int:
	var joined := supplied(e)
	var total := 0.0
	for i: int in owned(e):
		total += map.countries[i].value * (1.0 if joined.has(i) else 0.5) + (160 if lands[i].capitol else 0)
	return roundi(total)


func sees(i: int) -> bool:
	if not fog or lands[i].owner == me:
		return true
	return map.countries[i].borders.any(func(k: int) -> bool: return lands[k].owner == me)


func strength(units: Array) -> float:
	var total := 0.0
	for u: Dictionary in units:
		total += float(GameData.MACHINES[u.kind].cost) * (0.3 + 0.7 * float(u.hp)) * (1.0 + mini(u.kills, 5) * 0.04)
	return total


func defence(i: int) -> float:
	return 0.0 if lands[i].units.is_empty() else strength(lands[i].units) + FORT_STRENGTH[lands[i].fort]


func idle(i: int) -> Array:
	return lands[i].units.filter(func(u: Dictionary) -> bool: return u.order < 0 and not u.moved)


func incoming(e: int, i: int) -> int:
	var n := 0
	for l: Dictionary in lands:
		if l.owner == e:
			n += l.units.filter(func(u: Dictionary) -> bool: return u.order == i).size()
	return n


## Where machines in a country can go: neighbours to attack, and any of your own land joined to it.
func targets(from: int) -> Dictionary:
	var e: int = lands[from].owner
	var found := {}
	var seen := {from: true}
	var queue := [from]
	while not queue.is_empty():
		for k in map.countries[queue.pop_front()].borders:
			if lands[k].owner == e and not seen.has(k):
				seen[k] = true
				queue.append(k)
				found[k] = "move"
	for k in map.countries[from].borders:
		if lands[k].owner != e:
			found[k] = "attack"
	return found


# ----- orders -----

func _pay(e: int, cost: int) -> bool:
	if credits[e] < cost:
		return false
	credits[e] -= cost
	return true


## Price of the next step of something, or -1 if there is no next step here.
func price(i: int, what: String) -> int:
	var l: Dictionary = lands[i]
	match what:
		"factory": return GameData.COSTS.factory if l.bays.is_empty() else -1
		"bays": return {1: GameData.COSTS.bays2, 2: GameData.COSTS.bays4}.get(l.bays.size(), -1)
		"speed": return GameData.COSTS.speed if not l.bays.is_empty() and l.speed < 3 else -1
		"fort": return GameData.FORT_COSTS[l.fort] if l.fort < 3 else -1
		"capitol": return GameData.COSTS.capitol if not l.capitol else -1
	return -1


func buy(i: int, what: String) -> bool:
	var cost := price(i, what)
	var l: Dictionary = lands[i]
	if cost < 0 or l.owner < 0 or (what == "factory" and not supplied(l.owner).has(i)) or not _pay(l.owner, cost):
		return false
	match what:
		"factory":
			l.bays = [{}]
			l.speed = 1
		"bays":
			for n in l.bays.size():
				l.bays.append({})
		"speed": l.speed += 1
		"fort": l.fort += 1
		"capitol": l.capitol = true
	return true


func build(i: int, kind: int) -> bool:
	var l: Dictionary = lands[i]
	var bay: int = l.bays.find({})
	if bay < 0 or not supplied(l.owner).has(i) or not _pay(l.owner, GameData.MACHINES[kind].cost):
		return false
	l.bays[bay] = {"kind": kind, "left": GameData.MACHINES[kind].work}
	return true


func rounds_left(work: int, speed: int) -> int:
	return ceili(float(work) / speed)


## Sends machines: straight away over your own land, or as an attack when the round ends. Returns how many went.
func send(from: int, to: int, ids: Array) -> int:
	var kind: String = targets(from).get(to, "")
	var going := idle(from).filter(func(u: Dictionary) -> bool: return ids.has(u.id))
	if kind == "move":
		going = going.slice(0, ARMY - lands[to].units.size())
		for u: Dictionary in going:
			lands[from].units.erase(u)
			lands[to].units.append(u)
			u.moved = true
	elif kind == "attack":
		going = going.slice(0, maxi(0, ARMY - incoming(lands[from].owner, to)))
		for u: Dictionary in going:
			u.order = to
	else:
		return 0
	return going.size()


func recall(i: int) -> void:
	for u: Dictionary in lands[i].units:
		u.order = -1


# ----- rival empires -----

func _plan(e: int) -> void:
	var mine := owned(e)
	if mine.is_empty():
		return
	if not mine.any(func(i: int) -> bool: return lands[i].capitol):
		buy(mine[rng.randi() % mine.size()], "capitol")
	var joined := supplied(e)
	var edge := func(i: int) -> bool: return map.countries[i].borders.any(func(k: int) -> bool: return lands[k].owner != e)
	var threatened := func(i: int) -> bool: return map.countries[i].borders.any(func(k: int) -> bool: return lands[k].owner != e and lands[k].owner >= 0)
	var works := mine.filter(func(i: int) -> bool: return not lands[i].bays.is_empty())
	if works.size() < 1 + mine.size() / 6:
		var spots := mine.filter(func(i: int) -> bool: return lands[i].bays.is_empty() and joined.has(i))
		if not spots.is_empty():
			var at: int = spots[rng.randi() % spots.size()]
			if buy(at, "factory"):
				works.append(at)
	for i: int in works:
		if not joined.has(i):
			continue
		if credits[e] > 1500 and lands[i].bays.size() < 4:
			buy(i, "bays")
		elif credits[e] > 1900:
			buy(i, "speed")
		while lands[i].bays.has({}):
			var budget: float = credits[e] * (1.0 if turn < 4 else 0.8)
			var can := range(9).filter(func(k: int) -> bool: return GameData.MACHINES[k].cost <= budget)
			if can.is_empty():
				break
			var pick: int = can[mini(rng.randi() % 2, can.size() - 1)] if turn < 4 else can[maxi(rng.randi() % can.size(), rng.randi() % can.size())]
			if not build(i, pick):
				break
	if credits[e] > 1000:
		var spots := mine.filter(func(i: int) -> bool: return lands[i].fort < 3 and not lands[i].units.is_empty() and threatened.call(i))
		if not spots.is_empty():
			buy(spots[rng.randi() % spots.size()], "fort")
	var taken := {}
	_shuffle(mine)
	for i: int in mine:
		var units := idle(i)
		if units.is_empty():
			continue
		units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return strength([a]) < strength([b]))
		var prey := Array(map.countries[i].borders).filter(func(k: int) -> bool: return lands[k].owner != e and not taken.has(k))
		prey.sort_custom(func(a: int, b: int) -> bool:
			var da := defence(a)
			var db := defence(b)
			return da < db if da != db else map.countries[a].value > map.countries[b].value)
		for k: int in prey:
			if units.is_empty():
				break
			var need := defence(k)
			if need == 0.0:
				units.pop_front().order = k
				taken[k] = true
				continue
			var keep := 1 if units.size() > 2 and threatened.call(i) else 0
			var force := units.slice(keep)
			if strength(force) > need * (1.15 if difficulty == 2 else 1.35) * rng.randf_range(0.9, 1.25):
				for u: Dictionary in force:
					u.order = k
				units = units.slice(0, keep)
				taken[k] = true
		if not edge.call(i) and not units.is_empty():
			_send_forward(e, i, units, edge)


## Moves machines from quiet countries to the nearest border with room.
func _send_forward(e: int, from: int, units: Array, edge: Callable) -> void:
	var seen := {from: true}
	var queue := [from]
	while not queue.is_empty():
		for k in map.countries[queue.pop_front()].borders:
			if lands[k].owner != e or seen.has(k):
				continue
			seen[k] = true
			queue.append(k)
			if edge.call(k) and lands[k].units.size() < ARMY - 1:
				send(from, k, units.map(func(u: Dictionary) -> int: return u.id))
				return


# ----- a round -----

func _say(e: int, text: String) -> void:
	news.append([e, text])


## Rivals plan, then every attack sets off. Follow with next_battle until it returns nothing.
func begin_round() -> void:
	news = []
	for e in 5:
		if e != me:
			_plan(e)
	var groups := {}
	for i in size:
		var staying := []
		for u: Dictionary in lands[i].units:
			if u.order < 0:
				staying.append(u)
				continue
			var key := Vector2i(lands[i].owner, u.order)
			if not groups.has(key):
				groups[key] = {"empire": lands[i].owner, "to": u.order, "units": []}
			groups[key].units.append(u)
			u.home = i
			u.order = -1
		lands[i].units = staying
	_attacks = groups.values()
	_shuffle(_attacks)


## Works through the attacks. Returns the next one the player is part of, or {} when all are done.
func next_battle() -> Dictionary:
	while not _attacks.is_empty():
		var g: Dictionary = _attacks.pop_back()
		var l: Dictionary = lands[g.to]
		var place := map.countries[g.to].name
		if g.units.size() > ARMY:
			_go_home(g.units.slice(ARMY), g.empire, g.to)
			g.units = g.units.slice(0, ARMY)
		if l.owner == g.empire:
			var room: int = ARMY - l.units.size()
			l.units.append_array(g.units.slice(0, room))
			_go_home(g.units.slice(room), g.empire, g.to)
			continue
		if l.units.is_empty():
			var was: int = l.owner
			_capture(g.to, g.empire, g.units)
			var who: String = GameData.empire(g.empire).name
			if was == me:
				_say(g.empire, "%s took %s from you. Nobody was guarding it." % [who, place])
			elif g.empire == me:
				_say(me, "You occupied %s." % place)
			elif was >= 0:
				_say(g.empire, "%s took %s from %s." % [who, place, GameData.empire(was).name])
			continue
		var b := {"attacker": g.empire, "defender": l.owner, "place": g.to, "name": place, "terrain": map.countries[g.to].terrain, "attackers": g.units, "defenders": l.units, "fort": l.fort, "capitol": l.capitol, "factory": not l.bays.is_empty()}
		if g.empire == me or l.owner == me:
			return b
		resolve(b, work_out(b))
	return {}


## Settles a battle by numbers, updating the machines. Works from any point, so a battle can be left half way.
func work_out(b: Dictionary) -> Dictionary:
	var turrets := []
	for n in int(b.fort) * 2:
		turrets.append({"hp": 1.0, "full": 130.0 + b.fort * 40.0, "punch": 16.0 + b.fort * 5.0})
	var alive := func(list: Array) -> Array: return list.filter(func(u: Dictionary) -> bool: return u.hp > 0.0)
	var strike := func(from: Array, at: Array, edge: float) -> void:
		for u: Dictionary in from:
			var left: Array = alive.call(at)
			if left.is_empty():
				return
			var t: Dictionary = left[rng.randi() % left.size()]
			var hit: float = u.punch if u.has("punch") else GameData.punch(u.kind) * (0.5 + 0.5 * float(u.hp))
			t.hp -= hit * rng.randf_range(0.2, 1.8) * edge / (float(t.full) if t.has("full") else float(GameData.MACHINES[t.kind].armour))
			if t.hp <= 0.0 and u.has("kills"):
				u.kills += 1
	for n in 500:
		var a: Array = alive.call(b.attackers)
		var d: Array = alive.call(b.defenders)
		if a.is_empty() or d.is_empty():
			break
		strike.call(a, d + alive.call(turrets), 1.0)
		strike.call(alive.call(b.defenders) + alive.call(turrets), a, 1.05)
	var won: bool = not alive.call(b.attackers).is_empty() and alive.call(b.defenders).is_empty()
	return {"attacker_won": won, "fort": b.fort, "capitol_lost": false, "factory_lost": false}


## Applies the outcome. Machines' hp must already be up to date.
func resolve(b: Dictionary, r: Dictionary) -> void:
	var l: Dictionary = lands[b.place]
	var alive := func(u: Dictionary) -> bool: return u.hp > 0.0
	var a: Array = b.attackers.filter(alive)
	var d: Array = b.defenders.filter(alive)
	l.fort = mini(l.fort, r.fort)
	if r.capitol_lost:
		l.capitol = false
	if r.factory_lost:
		l.bays = []
		l.speed = 1
	var attacker: String = "You" if b.attacker == me else GameData.empire(b.attacker).name
	var defender: String = "You" if b.defender == me else GameData.empire(b.defender).name
	if r.attacker_won:
		l.units = []
		_capture(b.place, b.attacker, a)
		if b.defender >= 0:
			_go_home(d, b.defender, b.place)
		if b.attacker == me or b.defender == me:
			_say(b.attacker, "%s conquered %s, losing %d of %d machines." % [attacker, b.name, b.attackers.size() - a.size(), b.attackers.size()])
		elif b.defender >= 0:
			_say(b.attacker, "%s conquered %s from %s." % [attacker, b.name, defender])
	else:
		l.units = d
		_go_home(a, b.attacker, b.place)
		if b.attacker == me or b.defender == me:
			_say(b.defender, "%s held %s against %s." % [defender, b.name, "your attack" if b.attacker == me else attacker])


func _capture(i: int, e: int, units: Array) -> void:
	var l: Dictionary = lands[i]
	l.owner = e
	l.fort = maxi(0, l.fort - 1)
	l.bays = l.bays.map(func(_b: Dictionary) -> Dictionary: return {})
	l.units = units.slice(0, ARMY)


## Survivors return where they came from, or to any neighbour of theirs with room. The rest are lost.
func _go_home(units: Array, e: int, near: int) -> void:
	for u: Dictionary in units:
		for k: int in [u.home] + Array(map.countries[near].borders):
			if k >= 0 and lands[k].owner == e and lands[k].units.size() < ARMY:
				lands[k].units.append(u)
				break


## Pay, repairs and new machines. Returns "won", "lost" or "".
func finish_round() -> String:
	for e in 5:
		var joined := supplied(e)
		credits[e] += roundi(income(e) * (1.0 if e == me else [0.75, 1.0, 1.3][difficulty]))
		for i: int in owned(e):
			var l: Dictionary = lands[i]
			for u: Dictionary in l.units:
				u.moved = false
				u.home = -1
				if joined.has(i):
					u.hp = minf(1.0, u.hp + (0.25 if l.bays.is_empty() else 0.5))
			if not joined.has(i):
				continue
			for n in l.bays.size():
				var bay: Dictionary = l.bays[n]
				if bay.is_empty():
					continue
				bay.left = maxi(0, bay.left - l.speed)
				if bay.left == 0 and l.units.size() < ARMY:
					l.units.append(new_unit(bay.kind))
					l.bays[n] = {}
					if e == me:
						_say(me, "%s ready in %s." % [GameData.MACHINES[bay.kind].name, map.countries[i].name])
		if owned(e).is_empty() and not dead.has(e):
			dead.append(e)
			_say(e, "%s has been wiped out." % GameData.empire(e).name)
	turn += 1
	var mine := owned(me).size()
	if mine == 0:
		return "lost"
	if mine >= goal() or dead.size() == 4:
		return "won"
	return ""
