# Colossus Front, desktop version

A rebuild of the game in [Godot](https://godotengine.org) 4.8, with no browser needed. This first version is one city battle in the rain: pick a machine, allies and enemies, then fight from opposite ends of the city.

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
| `scripts/city.gd` | City layout, buildings, pathfinding, collapse |
| `scripts/mech.gd` | Machine body and animation |
| `scripts/fx.gd` | Smoke, fire, sparks, scorch marks, falling debris |
| `scripts/game_data.gd` | Machine and weapon numbers |
| `assets/data/machines.json` | The shape of each machine, part by part |
| `shaders/` | Armour, building walls, wet streets, smoke and fire |

To check the rules without graphics, run some battles at full speed:

    godot --headless --path godot res://tests/simulate.tscn -- 5

## Credits

Textures, sounds, music and machine designs were made for this game. The font is Chakra Petch, under the SIL Open Font License (`assets/fonts/OFL.txt`).
