class_name WorldMap
extends RefCounted
## A generated continent: which country each spot belongs to, who borders whom, and the pictures the map shader needs.

const SIZE := Vector2(1200, 800)
const GRID := Vector2i(480, 320)
const STEP := 2.5
const SEA := 255

class Country:
	var index := 0
	var name := ""
	var pos := Vector2.ZERO ## Its roomiest spot, where the markers go.
	var terrain := 0
	var value := 0
	var borders: Array[int] = []

var seed_used := 0
var countries: Array[Country] = []
var cells := PackedByteArray()
var bridges: Array[PackedVector2Array] = []
var id_image: Image ## One byte a cell: the country, or SEA.
var land_image: Image ## Red: height above sea. Green: cells to the border. Blue: hills. Alpha: closeness to a volcano.

var _rng := RandomNumberGenerator.new()
var _coast: FastNoiseLite
var _warp: FastNoiseLite
var _elev := PackedFloat32Array()
var _depth := PackedInt32Array()


static func generate(map_seed: int, count: int) -> WorldMap:
	var m := WorldMap.new()
	m.seed_used = map_seed
	m._rng.seed = map_seed
	m._coast = m._noise(1, 210.0, 4)
	m._warp = m._noise(2, 38.0, 3)
	m._place(count)
	m._fill()
	m._drop_slivers()
	m._measure()
	m._connect_islands()
	m._describe()
	m._add_bridges()
	m._paint()
	return m


func country_at(p: Vector2) -> int:
	if p.x < 0 or p.y < 0 or p.x >= SIZE.x or p.y >= SIZE.y:
		return -1
	var c := cells[int(p.y / STEP) * GRID.x + int(p.x / STEP)]
	return -1 if c == SEA else c


func _noise(offset: int, scale: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = int(seed_used % 1000000) + offset
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.0 / scale
	n.fractal_octaves = octaves
	return n


func _land(p: Vector2) -> float:
	var a := (p.x / SIZE.x - 0.5) * 2.12
	var b := (p.y / SIZE.y - 0.5) * 2.12
	var edge := maxf(absf(a), absf(b))
	return 0.72 - pow(absf(a), 2.6) - pow(absf(b), 2.6) - maxf(0.0, edge - 0.84) * 9.0 + _coast.get_noise_2dv(p) * 1.25


func _place(count: int) -> void:
	var tries := 0
	while countries.size() < count and tries < count * 40:
		tries += 1
		var best := Vector2.ZERO
		var best_gap := -1.0
		for k in 26:
			var p := Vector2(_rng.randf() * SIZE.x, _rng.randf() * SIZE.y)
			if _land(p) < (0.02 if tries > count * 3 else 0.14):
				continue
			var gap := INF
			for c in countries:
				gap = minf(gap, c.pos.distance_squared_to(p))
			if gap > best_gap:
				best_gap = gap
				best = p
		if best_gap >= 0.0:
			var c := Country.new()
			c.index = countries.size()
			c.pos = best
			countries.append(c)


func _fill() -> void:
	# shortlist the nearest countries for each coarse square, so every cell checks only a few
	var coarse := 40.0
	var margin := 2
	var wide := int(SIZE.x / coarse) + margin * 2
	var tall := int(SIZE.y / coarse) + margin * 2
	var near: Array[PackedInt32Array] = []
	for y in tall:
		for x in wide:
			var p := Vector2(x - margin + 0.5, y - margin + 0.5) * coarse
			var closest := INF
			for c in countries:
				closest = minf(closest, c.pos.distance_to(p))
			var list := PackedInt32Array()
			for c in countries:
				if c.pos.distance_to(p) <= closest + coarse * 1.5:
					list.append(c.index)
			near.append(list)
	var sites := PackedVector2Array()
	for c in countries:
		sites.append(c.pos)
	cells.resize(GRID.x * GRID.y)
	_elev.resize(cells.size())
	var i := 0
	for y in GRID.y:
		for x in GRID.x:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * STEP
			var h := _land(p)
			_elev[i] = h
			var owner := SEA
			if h > 0.0:
				var q := p + Vector2(_warp.get_noise_2d(p.x, p.y), _warp.get_noise_2d(p.x + 900.0, p.y)) * 24.0
				var closest := INF
				for k in near[(int(floorf(q.y / coarse)) + margin) * wide + int(floorf(q.x / coarse)) + margin]:
					var d := sites[k].distance_squared_to(q)
					if d < closest:
						closest = d
						owner = k
			cells[i] = owner
			i += 1


## Neighbouring cells of i, without wrapping round the edges.
static func _beside(i: int) -> PackedInt32Array:
	var list := PackedInt32Array()
	var x := i % GRID.x
	if x > 0: list.append(i - 1)
	if x < GRID.x - 1: list.append(i + 1)
	if i >= GRID.x: list.append(i - GRID.x)
	if i < GRID.x * (GRID.y - 1): list.append(i + GRID.x)
	return list


## Keeps each country in one piece: stray slivers become water.
func _drop_slivers() -> void:
	var patch := PackedInt32Array()
	patch.resize(cells.size())
	var biggest := {}
	var made := 0
	for start in cells.size():
		if cells[start] == SEA or patch[start]:
			continue
		made += 1
		var owner := cells[start]
		var queue := PackedInt32Array([start])
		patch[start] = made
		var head := 0
		while head < queue.size():
			for n in _beside(queue[head]):
				if cells[n] == owner and patch[n] == 0:
					patch[n] = made
					queue.append(n)
			head += 1
		if queue.size() > int(biggest.get(owner, [0, 0])[0]):
			biggest[owner] = [queue.size(), made]
	for i in cells.size():
		if cells[i] != SEA and patch[i] != int(biggest[cells[i]][1]):
			cells[i] = SEA
			_elev[i] = -0.05


## Finds borders, and how deep inside its country each cell lies.
func _measure() -> void:
	_depth.resize(cells.size())
	var queue := PackedInt32Array()
	for i in cells.size():
		var owner := cells[i]
		if owner == SEA:
			continue
		var beside := _beside(i)
		var edge := beside.size() < 4
		for n in beside:
			if cells[n] != owner:
				edge = true
				if cells[n] != SEA and not countries[owner].borders.has(cells[n]):
					countries[owner].borders.append(cells[n])
		if edge:
			_depth[i] = 1
			queue.append(i)
	var deepest := PackedInt32Array()
	deepest.resize(countries.size())
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var owner := cells[i]
		if _depth[i] > deepest[owner]:
			deepest[owner] = _depth[i]
			countries[owner].pos = (Vector2(i % GRID.x, i / GRID.x) + Vector2(0.5, 0.5)) * STEP
		for n in _beside(i):
			if cells[n] == owner and _depth[n] == 0:
				_depth[n] = _depth[i] + 1
				queue.append(n)


func _join(a: int, b: int) -> void:
	if not countries[a].borders.has(b):
		countries[a].borders.append(b)
	if not countries[b].borders.has(a):
		countries[b].borders.append(a)


func reachable(from: int) -> Dictionary:
	var seen := {from: true}
	var queue := [from]
	while not queue.is_empty():
		for k in countries[queue.pop_back()].borders:
			if not seen.has(k):
				seen[k] = true
				queue.append(k)
	return seen


func _connect_islands() -> void:
	while true:
		var seen := reachable(0)
		if seen.size() == countries.size():
			return
		var best := INF
		var link := Vector2i.ZERO
		for a: int in seen:
			for b in countries:
				if not seen.has(b.index):
					var d := countries[a].pos.distance_to(b.pos)
					if d < best:
						best = d
						link = Vector2i(a, b.index)
		_join(link.x, link.y)
		_bridge(link.x, link.y)


## The wet stretch between two countries, or nothing if there is none.
func _crossing(a: int, b: int) -> PackedVector2Array:
	var from := countries[a].pos
	var to := countries[b].pos
	var length := from.distance_to(to)
	var first := -1.0
	var last := -1.0
	var s := 0.0
	while s <= length:
		if country_at(from.move_toward(to, s)) < 0:
			if first < 0.0:
				first = s
			last = s
		s += 1.0
	if first < 0.0:
		return PackedVector2Array()
	return PackedVector2Array([from.move_toward(to, first - 6.0), from.move_toward(to, last + 6.0)])


func _bridge(a: int, b: int) -> void:
	var ends := _crossing(a, b)
	if ends.size() == 2:
		bridges.append(ends)


## Extra links over narrow water, so coasts offer more than one way round.
func _add_bridges() -> void:
	var typical := sqrt(SIZE.x * SIZE.y / countries.size())
	for a in countries:
		for b in countries:
			if b.index <= a.index or a.borders.has(b.index) or a.pos.distance_to(b.pos) > typical * 1.05:
				continue
			var ends := _crossing(a.index, b.index)
			if ends.is_empty():
				continue
			var length := ends[0].distance_to(ends[1])
			var clear := length > 14.0 and length < typical * 0.75
			var s := 0.0
			while clear and s < a.pos.distance_to(b.pos):
				var c := country_at(a.pos.move_toward(b.pos, s))
				clear = c < 0 or c == a.index or c == b.index
				s += 2.0
			if clear:
				_join(a.index, b.index)
				bridges.append(ends)


func _describe() -> void:
	var starts := "Kar Vel Tor Os Mir Dra Hul Sen Bal Cor Ith Ran Zel Nor Fen Ul Gar Pry Ost Lum".split(" ")
	var ends := "dan eth ova mark esk ria hold un ast ora ven gard ix ell una stad oth ika mere dal".split(" ")
	var climate := _noise(3, 260.0, 1)
	var heat := _noise(4, 170.0, 1)
	var used := {}
	for c in countries:
		while c.name == "" or used.has(c.name):
			c.name = starts[_rng.randi() % starts.size()] + ends[_rng.randi() % ends.size()]
		used[c.name] = true
		var latitude := c.pos.y / SIZE.y + climate.get_noise_2d(c.pos.x, c.pos.y + 500.0) * 0.12
		if _rng.randf() < 0.2:
			c.terrain = 4
		elif latitude < 0.19 or latitude > 0.84:
			c.terrain = 0
		elif heat.get_noise_2dv(c.pos) > 0.34:
			c.terrain = 3
		else:
			c.terrain = 2 if climate.get_noise_2dv(c.pos) < -0.04 else 1
		c.value = 40 + _rng.randi_range(0, 5) * 10 + (40 if c.terrain == 4 else 0)
	# every continent gets at least one of each terrain
	for t in 5:
		if not countries.any(func(c: Country) -> bool: return c.terrain == t):
			var counts := [0, 0, 0, 0, 0]
			for c in countries:
				counts[c.terrain] += 1
			var spare := countries.filter(func(c: Country) -> bool: return counts[c.terrain] > 1)
			(spare[_rng.randi() % spare.size()] as Country).terrain = t


func _paint() -> void:
	id_image = Image.create_from_data(GRID.x, GRID.y, false, Image.FORMAT_R8, cells)
	var hills := _noise(5, 60.0, 5)
	hills.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var rough: Array[float] = [1.0, 0.45, 0.6, 1.0, 0.12]
	var data := PackedFloat32Array()
	data.resize(cells.size() * 4)
	for i in cells.size():
		var owner := cells[i]
		var hill := 0.0
		var fire := 0.0
		if owner != SEA:
			var c := countries[owner]
			var p := (Vector2(i % GRID.x, i / GRID.x) + Vector2(0.5, 0.5)) * STEP
			var inland := clampf(_depth[i] / 7.0, 0.0, 1.0)
			hill = (hills.get_noise_2dv(p) * 0.5 + 0.5) * rough[c.terrain] * inland * 14.0
			if c.terrain == 3:
				var d := p.distance_to(c.pos)
				fire = clampf(1.0 - d / 30.0, 0.0, 1.0)
				hill = lerpf(hill, 30.0 * fire - maxf(0.0, 7.0 - d) * 2.6, smoothstep(0.0, 0.35, fire))
		data[i * 4] = _elev[i]
		data[i * 4 + 1] = _depth[i]
		data[i * 4 + 2] = hill
		data[i * 4 + 3] = fire
	land_image = Image.create_from_data(GRID.x, GRID.y, false, Image.FORMAT_RGBAF, data.to_byte_array())
