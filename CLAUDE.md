# Seven Empty Seats

A 3D open-world survival game for Windows, made in Godot 4.8. The game is in `open-world/`.

- Read `open-world/CLAUDE.md` first and follow it: it holds the rules and every command. `open-world/DESIGN.md` is the design.
- This folder is the git repository, also for `open-world/`. Make branches and worktrees from here. In a worktree the game is in its `open-world/` folder.
- `engine/` holds Godot and its export templates, and `open-world/packs/` the original assets. Git leaves out both, so a new worktree has neither.
- Versions are tagged `v<version>`. Tags from `v0.1.0` to `v0.19.1` belong to the 2D browser game that came first and was removed on 2026-12-25. The 3D game's own tags with those numbers are called `open-world-v<version>`.

## Working style

- Work in small steps. Each step ends with something that can be run and tried.
- After each step, say how to run it and what to test by playing.
