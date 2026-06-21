# Build Progress -- Spin To Win

Plan: `~/.claude/plans/encapsulated-roaming-graham.md`. Branch: `game-spin-to-win`.

## Day 1 -- movement + camera (DONE, authored; runtime unverified)

Created the Godot project under `game/`:

- `project.godot` -- autoloads (GameState, GameConfig, AudioDirector), default gravity 14, main scene `scenes/main.tscn`.
- `autoload/game_state.gd` -- signal bus + run state.
- `autoload/game_config.gd` -- tunables + input-map registration (WASD/jump/interact/pause/restart/F1/F2 via physical keys) + ConfigFile checkpoint API.
- `autoload/audio_director.gd` -- stub (beacon/stings wired on polish day).
- `scripts/player/player.gd` + `scenes/player/player.tscn` -- CharacterBody3D, mouselook (screen_relative, yaw about up_direction, pitch on holder, roll never written), planar move projected onto floor plane, jump along up_direction.
- `scripts/main.gd` + `scenes/main.tscn` -- code-built lit box room + crate, spawns the player.
- root `CONTEXT.md` glossary; `.gitignore` Godot block.

Static checks pass (tab-consistent GDScript, key APIs present). NOT yet run in Godot (engine not on PATH here).

### To verify Day 1 (gate: walk/look/jump feels right)

1. Install Godot 4.3+, open the `game/` folder as the project, press Play (F5).
2. Or headless smoke: `godot --headless --path game --quit` (project imports + all GDScript compiles).
3. Check: WASD move, mouse look with no roll drift, pitch clamps near +/-89, Space jumps, Esc releases mouse, window resize does not change look speed.

## Day 2 -- gravity-spin MVP (DONE, authored + headless-verified; feel unverified)

Engine in repo: `Godot_v4.6.3-stable_win64.exe` (4.6.3). Headless gates all green.

- `scripts/world/room.gd` -- cubic Room. Every face a Door (whole wall toggles
  solid/passable via collider). Gravity zone (inset, SPACE_OVERRIDE not needed yet --
  pushes gravity to player on entry). Pedestal puzzle (interact `E`). `resolve_safe_exit`
  marks floor face SAFE (green glow) + ceiling DEATH (red) by gravity argmax.
- `scripts/flow/spin_controller.gd` -- the signature spin. On `puzzle_solved`: 1s confirm
  pause -> ~0.4s eased slerp rotating the whole player basis + gravity by one quarter turn
  about the room spin axis -> snap to quantized axis-aligned gravity -> resolve safe exit.
  Roll-free (basis rotated by the same world quarter-turn as gravity). Comfort mode = near-instant.
- `scripts/main.gd` -- MVP orchestrator: spawns start room + player + spin controller + HUD +
  death screen; streams the next room contiguously off each `safe_exit_marked` (player falls
  through the floor-door into it); checkpoint save on room entry; respawn on death. `F1` = debug-spin.
- `scripts/ui/death_screen.gd` + `.tscn` -- fade to black, `R` to retry, emits respawn request.
- `scripts/ui/hud.gd` + `.tscn` -- crosshair + status flashes.
- player.gd gained `current_room`, `input_locked` (look + move locked during a spin).

### Verified

- `godot --headless --path game --quit-after 120` -> exit 0, no errors (imports + all scripts compile + scene boots: room with 6 doors + gravity zone + pedestal, player, spin controller, UI).
- `godot --headless --path game res://test/test_scene.tscn` -> 5/5 logic tests pass:
  4 quarter-turns return to DOWN (no drift), quarter-turn axis-aligned, gravity DOWN marks
  floor NY SAFE / ceiling PY DEATH / sides LOCKED.

### NOT verified (needs a windowed run)

The Day-2 feel gate: mouselook with no roll drift, the spin reading as discrete (not nauseating),
falling through the safe door into the next room with clean gravity handoff, wrong door -> death ->
respawn. Headless has no display/mouse. Run: open `game/` in Godot, F5; F1 force-spins for quick feel testing.

## Redesign -- Rubik-cube rotation puzzle (DONE, authored + headless-verified)

User redirected: dropped auto-spin-on-solve and whole-wall doors. New mechanic:
- Room = Rubik's cube, 6 colored faces, ONE real doorway (full-height walkable slot).
- Player upright, gravity fixed world-down; the CUBE rotates around them.
- Two buttons: cyan = yaw (world Y), magenta = tumble (world X). Press via camera-raycast `E`,
  or `Q`/`F` keys. Player frozen + cube collision off during the 0.35s rotation.
- Aim the green doorway at the green clue ring, walk through. Correct world direction = next room.
  Any other direction, or falling out a floor-facing doorway = restart to room 0. 3 rooms then "ESCAPED".

Files: room.gd rewritten (cube/doorway/buttons/clue; rotation tracked via `_cube_basis`),
player.gd (fixed-up FPS + raycast interact + freeze), main.gd (order + fall-out catch),
death_screen.gd now a cover/reveal flasher, hud.gd, game_state run signals, game_config Q/F inputs.
Deleted spin_controller.gd.

Verified: smoke exit 0; logic 5/5 (doorway starts +Z, 4 yaws return home, yaw -> axis-aligned
horizontal + left +Z, tumble -> vertical). Two bugs caught + fixed in build: sync_to_physics made
the body transform stale (now track `_cube_basis`, sync_to_physics off); doorway was unreachable
from the floor (now full-height slot). NOT verified: windowed feel (room-spin readability, button
raycast, aim+walk-through advance, wrong-dir restart). Open `game/` in Godot, F5.

The old gravity-spin Day-2 (commit 2e6cbc1) is SUPERSEDED by this; uncommitted on the working tree.

## Notes (continued)

- `Godot_v4.6.3-stable_win64*.exe` (~110MB) at repo root is NOT gitignored. Recommend ignoring
  (or storing out of the repo) before any commit to avoid bloat.

## Notes

- Audit changes are stashed on `audit-skill-fixes` (`git stash list`). Recover with `git checkout audit-skill-fixes && git stash pop`.
- ADRs (vault, `ADR-###-slug.md`): record 001 contiguous-vs-teleport, 002 discrete-vs-smooth spin, 003 template-shuffle-vs-procgen early; 004 checkpoint, 005 game-dir on Day 7.
