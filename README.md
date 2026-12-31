# Atelier Rush — 0.0.1

A landscape-first 2D fashion time-management game. Godot 4.3+ / GDScript. Open `project.godot` in Godot and press F5. No Xcode required for desktop testing.

## First level
A single client arrives after two seconds. Seat her, select the sculptural silver cuff, collect payment, and watch her leave. Wrong selections cost patience. The checkout awards a tip based on remaining patience. Pause or restart anytime.

## Layout
- `levels/atelier_01.tscn` — level entry scene.
- `levels/atelier_01.gd` — temporary view/controller and movement tweens.
- `levels/atelier_01.json` — level parameters.
- `systems/shift.gd` — independent rules/state machine.
- `assets/` — original temporary SVG graphics, separate from UI logic.
- `tests/` — headless rule tests.

## Checks
```sh
godot --headless --editor --path . --import
godot --headless --path . --script res://tests/test_shift.gd
godot --headless --path . --quit-after 10
```
Use the path to the Godot executable on macOS if `godot` is not on PATH (e.g. `/Applications/Godot.app/Contents/MacOS/Godot`). CI is configured for Godot 4.3. This starter was prepared without a Godot executable available; run these checks locally before merging. The SVG art is deliberately temporary, and actual art sprites, pathfinding, independent station scenes, and multi-customer scheduling are not implemented yet. This is a vertical slice, not the final architecture. The approved concept artwork is kept outside the public repository. For iOS exports, include the JSON level files in the export preset non-resource file filter (`*.json`); exclude tests. Xcode and signing will be needed later.
