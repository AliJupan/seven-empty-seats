# Seven Empty Seats: Open World

A 3D open-world survival game in Godot 4.8. `DESIGN.md` is the design. Read it before planning any feature.

## Rules

- Build the steps in `DESIGN.md` in order, small enough that each one can be played. If the design is unclear, ask.
- When a design decision changes, update `DESIGN.md` in the same commit.
- GDScript with types. Small files by job, in `scripts/`.
- Every balance number is in `scripts/config.gd`.
- Rules that need no picture (time, stamina, the plan of the town) are plain classes without nodes, so they can be tested alone.
- What must be saved survives `JSON.stringify`. New things that can change in the town go into `scripts/save_game.gd`. Raise `FORMAT` there when old saves no longer fit, such as when towns are laid out differently.
- Tests never touch the player's own save: they set `SaveGame.path`.
- All shapes and textures are made in code. Don't add outside assets unless the user agrees.
- The game pauses when its window loses focus.
- Raise `config/version` in `project.godot` with every update, and tag the commit `v<version>`.

## Commands

Godot is in `../engine`.

- Play: `Play.cmd`
- Test: `godot --headless --fixed-fps 60 --path . -s res://tests/run.gd`
- Take pictures: `godot --path . -s res://tools/pictures.gd`, saved in `shots/`
