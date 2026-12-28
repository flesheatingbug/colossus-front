# Colossus Front

A strategy game with real-time mech battles. Five empires fight over one continent: build factories and war machines on the map, then walk them into battle yourself.

It is a modern tribute to *Cyber Empires* (Silicon Knights, 1992, *Steel Empire* in Europe). All code, art, sound and music here are new. Nothing is copied from the original.

## Two versions

- **Browser version** (this folder): the full game, with campaign, map and five terrains.
- **Desktop version** (`godot/`): a rebuild in Godot 4.8 that needs no browser. It has the full campaign and single battles on all five terrains. See [godot/README.md](godot/README.md).

## Play the browser version

Open `index.html` in a browser with WebGL. No install or server is needed, and three.js is included, so it works offline (the fonts fall back to system ones).

To serve it from Docker:

    docker run -d -p 8080:80 -v "$PWD":/usr/share/nginx/html:ro nginx:alpine

## Modes

- **Campaign**: the map game plus battles you command
- **Map only**: battles resolve themselves
- **Battle only**: one battle with your choice of machine, terrain and enemies

## Battle controls

| Action | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Walk | WASD or arrows | Left stick | Left stick |
| Aim | Mouse | Right stick | Right stick |
| Main weapon | Left button | Right trigger | Right stick |
| Heavy weapon | Right button | Left trigger | Heavy |
| Switch machine | Q or Tab | Right bumper | Switch |
| Flush coolant (once) | Space | A | Coolant |
| Charge, hold, escort | 1, 2, 3 | D-pad up, left, down | On-screen buttons |
| Autopilot | T | | Autopilot |
| Pause | P or Esc | Start | Pause |

## Terrain

- **City**: buildings block shots until they collapse; fuel tanks explode
- **Forest**: trails, burnable trees, and distant enemies hidden from radar
- **Volcano**: lava overheats machines, and eruptions land inside the red rings
- **Desert**: mesas, quicksand and sandstorms
- **Arctic**: slippery ground, and lake ice that breaks under heavy machines

## Development

The code is in `src/`, joined in number order. `index.html` is generated, so edit `src/` and then run:

    python3 build.py

Every pull request is checked: `index.html` must match `src/`, and a headless browser plays a round and resumes the saved campaign. To run the browser checks yourself (needs Node.js):

    cd tests
    npm install
    npx playwright install chromium
    npm test

Everything visual and audible is generated in code: there are no image, model or sound files.

## Credits

[three.js](https://threejs.org) r128, MIT licence (`vendor/three-LICENSE.txt`).
