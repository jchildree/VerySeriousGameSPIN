# CONTEXT

Glossary for Spin To Win. Terms only -- no implementation detail. Use these
words exactly in code, docs, ADRs, and issues; do not drift to synonyms.

## Terms

- **Player** -- the first-person character the user controls. One per run.
- **Room** -- a cubic cell of the maze. Has six Faces, one Gravity Zone, an
  optional Puzzle Device, and a Checkpoint. Occupies one Cell.
- **Cell** -- a single `Vector3i` coordinate in the maze grid. Holds at most one Room.
- **Face** -- one of a Room's six sides (PX, NX, PY, NY, PZ, NZ). Every Face is a Door.
- **Door** -- a Face the Player can pass through. State is Locked, Safe, or Death.
- **Locked** -- a Door that is solid; the Player cannot pass.
- **Safe** -- the one Door per solve that leads onward; open, marked by glow and beacon.
- **Death** -- a Door that is open but kills the Player on entry.
- **Gravity Zone** -- the volume of a Room that pulls the Player toward its current floor.
- **Gravity Direction** -- the unit vector a Gravity Zone pulls along. Up is its negation.
- **Spin** -- a roughly 90-degree reorientation of a Room's gravity, triggered by a Solve.
  A new wall becomes the floor and the Safe Door ends up under the Player's feet.
- **Solve** -- completing a Room's Puzzle Device. Triggers the Spin.
- **Puzzle Device** -- the interactive mechanism in a Room. Solving it advances the loop.
- **Lever** -- an interactable that rotates a device or section one Step.
- **Step** -- one discrete rotation increment of a rotating puzzle.
- **Floor** -- a band of Rooms forming one stage of the maze. Floors stack into the full run.
- **Roulette / Shuffle** -- the seeded re-roll of non-adjacent Cells so the maze
  cannot be memorized. Re-rolls a Cell's identity, not the Player's current Room.
- **Safe Exit** -- the Cell the Safe Door leads to. Exactly one per Solve.
- **Death Scene** -- the fail state shown when the Player enters a Death Door or falls out.
- **Checkpoint** -- the saved Cell + seed + gravity the Player respawns at after a Death Scene.
- **Run** -- one attempt from the start Room to escape, identified by a seed.
- **Comfort Mode** -- a player setting that makes the Spin near-instant to reduce motion sickness.
