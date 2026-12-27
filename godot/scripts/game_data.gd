class_name GameData
## Machine and weapon numbers, shared with the browser version.

const WEAPONS := {
	"mg": {"name": "Machine guns", "kind": "bullet", "damage": 4.0, "cooldown": 0.11, "speed": 75.0, "range": 30.0, "heat": 1.1, "spread": 0.05},
	"pulse": {"name": "Pulse laser", "kind": "bullet", "damage": 10.0, "cooldown": 0.27, "speed": 95.0, "range": 36.0, "heat": 3.0, "spread": 0.015, "color": Color(0.3, 0.85, 1.0)},
	"flame": {"name": "Flamethrower", "kind": "flame", "damage": 3.6, "cooldown": 0.05, "speed": 34.0, "range": 15.0, "heat": 0.9, "spread": 0.16},
	"ac": {"name": "Autocannon", "kind": "bullet", "damage": 16.0, "cooldown": 0.4, "speed": 80.0, "range": 40.0, "heat": 3.8, "spread": 0.025, "big": true},
	"shot": {"name": "Scatter cannon", "kind": "bullet", "damage": 7.0, "cooldown": 0.95, "speed": 70.0, "range": 23.0, "heat": 8.0, "spread": 0.2, "count": 7},
	"rail": {"name": "Railgun", "kind": "rail", "damage": 50.0, "cooldown": 1.7, "range": 60.0, "heat": 15.0, "spread": 0.0, "color": Color(0.45, 0.85, 1.0)},
	"srm": {"name": "Rockets", "kind": "missile", "damage": 15.0, "cooldown": 1.8, "speed": 42.0, "range": 46.0, "heat": 8.0, "count": 2, "spread": 0.18, "splash": 3.0},
	"lrm": {"name": "Missile rack", "kind": "missile", "damage": 14.0, "cooldown": 2.8, "speed": 36.0, "range": 66.0, "heat": 12.0, "count": 5, "spread": 0.5, "splash": 3.2},
	"mortar": {"name": "Siege mortar", "kind": "lob", "damage": 42.0, "cooldown": 2.2, "speed": 34.0, "range": 60.0, "heat": 10.0, "splash": 7.0},
}

## Same order as assets/data/machines.json.
const MACHINES: Array[Dictionary] = [
	{"name": "Gnat", "armour": 90, "speed": 17.0, "weapons": ["mg", "srm"], "ammo": 4, "heat": 60, "cooling": 15, "scale": 0.72, "home": 2, "preferred": 18.0, "cost": 220, "work": 1},
	{"name": "Jackal", "armour": 130, "speed": 15.0, "weapons": ["pulse", "srm"], "ammo": 6, "heat": 70, "cooling": 15, "scale": 0.84, "home": 1, "preferred": 24.0, "cost": 340, "work": 1},
	{"name": "Cinder", "armour": 190, "speed": 13.0, "weapons": ["flame", "srm"], "ammo": 6, "heat": 120, "cooling": 20, "scale": 0.95, "home": 3, "preferred": 9.0, "cost": 460, "work": 2},
	{"name": "Bulwark", "armour": 270, "speed": 10.0, "weapons": ["ac", "shot"], "ammo": 14, "heat": 80, "cooling": 15, "scale": 1.05, "home": 4, "preferred": 26.0, "cost": 600, "work": 2},
	{"name": "Kestrel", "armour": 160, "speed": 13.0, "weapons": ["mg", "lrm"], "ammo": 14, "heat": 85, "cooling": 16, "scale": 0.98, "home": 1, "preferred": 40.0, "cost": 680, "work": 2},
	{"name": "Rhino", "armour": 360, "speed": 11.0, "weapons": ["shot", "ac"], "ammo": 40, "heat": 95, "cooling": 17, "scale": 1.15, "home": 0, "preferred": 13.0, "cost": 820, "work": 3},
	{"name": "Basilisk", "armour": 260, "speed": 7.5, "weapons": ["ac", "mortar"], "ammo": 22, "heat": 95, "cooling": 16, "scale": 1.18, "home": 2, "preferred": 42.0, "cost": 960, "work": 3},
	{"name": "Warden", "armour": 320, "speed": 9.0, "weapons": ["pulse", "rail"], "ammo": 20, "heat": 105, "cooling": 18, "scale": 1.22, "home": 0, "preferred": 44.0, "cost": 1150, "work": 4},
	{"name": "Goliath", "armour": 560, "speed": 6.8, "weapons": ["ac", "lrm"], "ammo": 24, "heat": 130, "cooling": 21, "scale": 1.5, "home": 4, "preferred": 32.0, "cost": 1600, "work": 5},
]

const EMPIRES: Array[Dictionary] = [
	{"name": "Vesper League", "color": Color("#ff5b38")},
	{"name": "Koval Combine", "color": Color("#4a9bff")},
	{"name": "Ashen Throne", "color": Color("#f2c230")},
	{"name": "Meridian Pact", "color": Color("#b57bff")},
	{"name": "Tessen Order", "color": Color("#35d0a5")},
]

const MILITIA := {"name": "Local militia", "color": Color("#a9b3ab")}
const DIFFICULTIES := ["Recruit", "Commander", "Warlord"]

## Campaign prices, in thousands of credits. A machine's "cost" is too, and its "work" is rounds to build.
const COSTS := {"capitol": 800, "factory": 500, "bays2": 400, "bays4": 700, "speed": 450}
const FORT_COSTS := [250, 350, 600]
const FORTS := ["None", "Light", "Medium", "Heavy"]

## Index matches each machine's "home". note is shown on the title screen.
const TERRAINS: Array[Dictionary] = [
	{"name": "Arctic", "note": "Slippery snow. Frozen lakes crack under heavy machines."},
	{"name": "Forest", "note": "Follow the trails or burn a way through. Distant enemies stay off your radar."},
	{"name": "Desert", "note": "Mesas, quicksand and fuel tanks, with sandstorms that blind radar."},
	{"name": "Volcano", "note": "Lava overheats machines. Get out of the red rings when it erupts."},
	{"name": "City", "note": "Use the streets, or shoot through the buildings."},
]


static func empire(i: int) -> Dictionary:
	return MILITIA if i < 0 else EMPIRES[i]


## Rough damage a second, for battles worked out without playing them.
static func punch(machine: int) -> float:
	var total := 0.0
	for slot in 2:
		var w: Dictionary = WEAPONS[MACHINES[machine].weapons[slot]]
		total += float(w.damage) * int(w.get("count", 1)) / float(w.cooldown) * (0.55 if slot else 0.6)
	return total


## Credits as people read them: 1210 becomes "1,210,000".
static func credits(k: int) -> String:
	var digits := str(absi(k))
	var text := ""
	while digits.length() > 3:
		text = "," + digits.right(3) + text
		digits = digits.left(-3)
	return ("-" if k < 0 else "") + digits + text + (",000" if k != 0 else "")


static func make_field(terrain: int) -> Field:
	match terrain:
		0: return Arctic.new()
		1: return Forest.new()
		2: return Desert.new()
		3: return Volcano.new()
	return City.new()
