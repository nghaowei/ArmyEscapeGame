# Army Escape: notes for Claude

## The game
Top-down stealth puzzle game. The player is escaping an army camp at night. The
camera looks down from above in a 3/4 view, so you see the tops of characters' heads.
Guards carry flashlights; the only real light comes from their beams. The player
hides in the dark, times moves around patrols, and reaches the exit.

Visual target: 16x16-style pixel art with 3/4 "faked sides" walls (front, side
and corner wall faces visible), like Enter the Gungeon / Hotline Miami framing.

## Tech
- Godot 4.7 (project created for 4.3+), GDScript, Compatibility renderer (so web export works).
- No art yet: everything is drawn with placeholder shapes in `_draw()`.
- Light textures are generated in code (`scripts/lights.gd`).

## How the prototype works
- `scenes/main.tscn` is a bare Node2D running `scripts/main.gd`, which builds the
  level from the ASCII `MAP` (`#` wall, `.` floor, `P` start, `E` exit) and the
  `GUARDS` list (2+ tiles = patrol loop, 1 tile = sentry with `facing` and `sweep`).
- Darkness: `CanvasModulate`. Flashlights: `PointLight2D` with a cone texture and
  shadows on. Walls: `StaticBody2D` shapes (collision layer 1) + `LightOccluder2D`.
- Player: `CharacterBody2D`, collision layer 2, mask 1. Camera is a child of the player.
- Detection: a guard sees the player if the player is in range, inside the cone
  angle, and a raycast on layer 1 (walls) isn't blocked. Visuals and detection
  are separate on purpose. Suspicion fills faster when closer and drains when
  unseen; full = caught.
- Input actions (`move_*`, `restart`) are registered in code in `main.gd`.
- Scripts are loaded with `preload(...)` and `.new()`, not `class_name`.

## Conventions
- Keep gameplay tunable from data (MAP / GUARDS) where possible.
- Prove a mechanic with placeholder shapes before adding art for it.
- Commit messages: short summary line, then a body explaining why.

## Roadmap
1. Tune the first level until it's fun.
2. Puzzle mechanics one at a time: keys/locked doors, light switches,
   distractions (thrown rocks), disguises, hiding spots.
3. Move levels to TileMapLayer with 3/4 faked-side wall tiles.
4. Pixel art, sound, music.
5. Level select and progression.
