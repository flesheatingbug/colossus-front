# Colossus Front, desktop version

A rebuild of the game in [Godot](https://godotengine.org) 4.8, with no browser needed. It has single battles on all five terrains: pick a machine, terrain, allies and enemies, then fight from opposite ends of the field. The campaign map is still to come.

## Run it

1. Install Godot 4.8 (the standard version, not .NET).
2. In Godot, choose **Import** and pick `godot/project.godot`.
3. Press F5.

From a terminal: `godot --path godot`

To make a stand-alone game, use **Project > Export** and choose Linux or Windows. Godot will offer to download its export templates the first time.

It needs a graphics card with Vulkan. If it runs slowly, lower **Graphics** on the title screen.

## Controls

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Walk | WASD or arrows | Left stick |
| Aim | Mouse | Right stick |
| Main weapon | Left button | Right trigger |
| Heavy weapon | Right button | Left trigger |
| Switch machine | Q or Tab | Right bumper |
| Flush coolant (once) | Space | A |
| Charge, hold, escort | 1, 2, 3 | D-pad up, left, down |
| Autopilot | T | Back |
| Zoom | Mouse wheel | |
| Pause | P or Esc | Start |
| Full screen | F11 | |

## Terrain

- **Volcano**: lava overheats machines and burns them once they are hot. Cones erupt every so often; get out of the red rings.
- **Forest**: small machines squeeze between trees, heavy ones trample them, and fire spreads. Enemies far off are not on radar.
- **Desert**: mesas block shots, quicksand slows you to a crawl, and sandstorms blind radar and shorten everyone's sight.
- **Arctic**: snow is slippery, and frozen lakes break under heavy machines or big blasts. Cold water does damage but cools you.
- **City**: rain, streets and buildings, as below.

## City rules

- Buildings stop shots until they are worn down and collapse. Their lights go out as they weaken.
- Enemies weigh up walking round against shooting through.
- Fuel tanks explode, and trees can catch fire and spread it.
- Machines crush cars and knock over street lamps. Heavy ones also flatten trees.
- Rubble slows everyone down.

## Where things are

| Path | What it holds |
|---|---|
| `scripts/battle.gd` | Movement, weapons, heat, enemy decisions, camera |
| `scripts/field.gd` | What all terrains share: obstacles, hazards, ground height, pathfinding |
| `scripts/city.gd` | City layout, buildings and how they collapse |
| `scripts/wild.gd` | Ground, stones and edges for the open terrains |
| `scripts/volcano.gd`, `forest.gd`, `desert.gd`, `arctic.gd` | Each terrain's layout and tricks |
| `scripts/props.gd` | Trees, rocks, ice, cars and tanks |
| `scripts/mech.gd` | Machine body and animation |
| `scripts/fx.gd` | Smoke, fire, sparks, scorch marks, falling debris |
| `scripts/game_data.gd` | Machine and weapon numbers |
| `assets/data/machines.json` | The shape of each machine, part by part |
| `shaders/` | Armour, building walls, wet streets, smoke and fire |

To check the rules without graphics, run battles on every terrain at full speed:

    godot --headless --path godot res://tests/simulate.tscn -- 2

## Credits

Textures, sounds, music and machine designs were made for this game. The font is Chakra Petch, under the SIL Open Font License (`assets/fonts/OFL.txt`).
