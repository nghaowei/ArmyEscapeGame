# Army Escape

A top-down stealth puzzle game. You're escaping an army camp at night, and
the only light comes from the guards' flashlights. Stay in the dark, time
your moves around their patrols, and reach the exit.

Built with **Godot 4.3+** (GDScript, Compatibility renderer so it also runs on web).

## Running it

1. Install [Godot 4.3 or newer](https://godotengine.org/download) (standard build, not .NET).
2. Open Godot, click **Import**, and pick this folder's `project.godot`.
3. Press **F5** to play.

## Controls

| Key | Action |
|---|---|
| WASD / arrow keys | Move |
| R | Restart |

## How the prototype works

- The scene is dark (`CanvasModulate`). Guards carry a `PointLight2D` with a
  cone texture, and walls have `LightOccluder2D`, so beams cast real shadows.
- A guard notices you when you are inside their beam **and** a raycast to you
  isn't blocked by a wall. The detection bar fills faster the closer you are,
  and drains when nobody can see you. Full bar = caught.
- Everything is built in code from the ASCII map in `scripts/main.gd`, with
  placeholder shapes instead of art, so the gameplay can be tuned first.

## Project layout

```
scenes/main.tscn     entry scene
scripts/main.gd      level map, guard setup, win/lose rules, HUD
scripts/player.gd    player movement and drawing
scripts/guard.gd     patrols, sentry sweeps, line-of-sight check
scripts/lights.gd    generates flashlight and glow textures
assets/              sprites, tiles, audio, fonts (empty for now)
```

## Editing the level

In `scripts/main.gd`:

- `MAP`: `#` wall, `.` floor, `P` player start, `E` exit.
- `GUARDS`: a `path` of 2+ tile coordinates makes a patrol loop; 1 tile makes a
  sentry. Sentries take `facing` (degrees, 0 = right, 90 = down) and `sweep`
  (degrees each side). Patrols can take `speed`.

## Roadmap

- [ ] Grey-box prototype: player, flashlight guards, detection, exit
- [ ] Tune the first level until it's fun
- [ ] Puzzle mechanics: keys and locked doors, light switches, distractions, disguises
- [ ] TileMap-based levels with 3/4 "faked sides" walls
- [ ] Pixel art, sound, music
- [ ] Level select and progression
