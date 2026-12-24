# Seven Empty Seats

A 3D zombie game for the browser, seen from above. `DESIGN.md` is the full design. Read it before planning any feature.

## Scope

- Build only what `DESIGN.md` lists under "First playable version" until told otherwise.
- If the design is unclear or two rules conflict, ask. Don't invent new mechanics.
- When a design decision changes, update `DESIGN.md` in the same commit.

## Tech

- Plain JavaScript (ES modules) and WebGL 2, with our own small renderer. No game engine, 3D library, framework or build step.
- Must run as static files, so it can be hosted on GitHub Pages. Use relative paths only.
- Keyboard and mouse controls.
- Draw all art with code. Do not download or add outside assets.

## Code structure

- Small files by job: player, zombies, noise, map, lighting, night flow, input, saving, UI.
- Keep game rules separate from drawing, so rules can be tested without a canvas. The rules know a flat map: x to the right and y down. Drawing adds the height: x, height, y.
- Models are drawn with the pen in `src/pen.js`. `src/draw-scene.js` puts the picture together, and the shaders are in `src/shaders.js`.
- Put every balance number (times, speeds, noise ranges, zombie counts) in `src/config.js`.
- Keep the whole town state in one plain object that survives `JSON.stringify`: doors, items, zombies, survivors, night number, random seed. Turn-based multiplayer will need it later.
- Movement and timers use elapsed time, not frame count.

## Must work

- A survivor who turns stays in town as a tougher enemy with their own trait, holding any undelivered part.
- A part can never be lost for good. It is always at its place, on the ground, carried, or home.
- Every death must feel fair: the player can see or hear the danger first.
- Pause the game when the browser tab loses focus.

## Working style

- Work in small steps. Each step ends with something that can be run and tried.
- After each step, say how to run it and what to test by playing.
- Test the game rules with Node's built-in test runner.
- Commit after each working step with a short, clear message.
- Every update raises the version: run `npm run release -- patch|minor|major "What changed"` before committing (patch for fixes and tuning, minor for something new), then tag the commit `v<version>` and push the tag with it.
- Include a debug key that shows noise ranges, zombie states and the current timers.
