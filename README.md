# Atelier Rush — 0.0.3

Landscape-first fashion time management in Godot 4.3+ / GDScript.

## Play
Import project.godot in Godot and press F5. Open the atelier; after the customer walks in, drag her onto Jewelry. The stylist remains at the register until you tap the occupied station; the consultation opens only when the stylist arrives. Choose the sculptural silver cuff and collect payment. The stylist returns to the register after styling. A drop outside Jewelry returns the client to her waiting spot. Incorrect choices cost five seconds of patience. Earn a tip and up to three stars. Restart or pause at any time during service; sound can be muted.

## Structure
- levels/ — configuration and level controller.
- systems/shift.gd — deterministic customer/shift rules and scoring.
- systems/feedback.gd — generated original UI sound cues.
- characters/actor.gd — reusable sprite movement and idle motion.
- ui/atelier_theme.gd — shared controls and theme.
- assets/stations/ — independent station SVGs, alongside room, characters, jewelry.
- tests/ — headless rule checks.

The visual pass is original vector artwork inspired by the approved brutalist concept, not the final generated cinematic art. The repository is public, so the concept PNGs are not included. This level supports a single customer; consultation, fitting, and finishing stations are visible but inactive. Movement uses scripted routes rather than general pathfinding. No native iOS build or device validation yet.

## Run checks
```sh
godot --headless --editor --path . --import
godot --headless --path . --script res://tests/test_shift.gd
godot --headless --path . --script res://tests/test_level.gd
godot --headless --path . --quit-after 10
```
On macOS use /Applications/Godot.app/Contents/MacOS/Godot if godot is not on PATH. For iOS, include *.json in the export preset and exclude tests; Xcode/signing still required. Verify touch, safe-area layout, performance and audio on physical hardware before release.
