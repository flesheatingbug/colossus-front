# Colossus Front, desktop version

A rebuild of the game in [Godot](https://godotengine.org) 4.8, with no browser needed. It has the full campaign, and single battles on all five terrains.

## Run it

1. Install Godot 4.8 (the standard version, not .NET).
2. In Godot, choose **Import** and pick `godot/project.godot`.
3. Press F5.

From a terminal: `godot --path godot`

To make a stand-alone game, use **Project > Export** and choose Linux or Windows. Godot will offer to download its export templates the first time.

It needs a graphics card with Vulkan. If it runs slowly, lower **Graphics** on the title screen.

## Campaign

Conquer seven tenths of the continent, or wipe out all four rival empires. Every campaign gets a new continent of 24, 42 or 72 countries.

1. Build a factory in your capitol, then build machines in it.
2. Click a country, tick the machines to send, press **Send**, then click a gold country to attack or a green one to move.
3. Press **End round**. When armies meet you can take command, or let the battle be worked out.

- Countries pay every round, but only half if your land no longer joins them to a capitol. Cut-off countries can't repair or build.
- Machines keep their damage and kills between battles. Kills make them hit harder.
- An empty country falls without a fight, even with a fort.
- In battle, a fort adds walls and turrets. Destroying the capitol wins the battle for the attackers; running out of time wins it for the defenders.
- Pause a battle to retreat or to have the rest worked out.
- The campaign saves itself after every order. Quitting during a battle takes you back to the start of that round.

On the map, drag to move, use the wheel to zoom, and right-click or press Esc to cancel.

## Battle controls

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
| `scripts/campaign.gd` | Campaign rules, rival empires, saving |
| `scripts/world_map.gd` | Makes each continent |
| `scripts/campaign_screen.gd`, `map_view.gd` | The campaign's panels and the map itself |
| `scripts/main.gd`, `kit.gd` | Menus, starting battles, and the shared look of buttons and dialogs |
| `scripts/base.gd` | Forts, capitols and factories in battle |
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

These checks need no graphics:

    godot --headless --path godot res://tests/simulate.tscn -- 4    # battles on every terrain, with and without forts
    godot --headless --path godot res://tests/campaign.tscn -- 6    # campaign rules, saves and whole campaigns
    godot --headless --path godot res://tests/flow.tscn             # plays rounds through the real screens

The last one replaces the saved campaign, so set `XDG_DATA_HOME` to a temporary folder first if you have one going.

## Credits

Textures, sounds, music and machine designs were made for this game. The font is Chakra Petch, under the SIL Open Font License (`assets/fonts/OFL.txt`).
