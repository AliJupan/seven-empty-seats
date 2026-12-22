// Starts the game and runs one frame after another.
import { MAX_FRAME, SURVIVORS } from './config.js';
import { drawSurvivor } from './draw-people.js';
import { drawDoors } from './draw-doors.js';
import { createLightPainter } from './draw-light.js';
import { createTownPainter } from './draw-town.js';
import { createZombiePainter } from './draw-zombies.js';
import { createEffects } from './effects.js';
import { createInput } from './input.js';
import { createMap } from './map.js';
import { pushOut } from './player.js';
import { updateTown } from './rules.js';
import { createTown } from './state.js';
import { drawDebug, showMessage, updateUI } from './ui.js';
import { createView } from './view.js';

const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d', { alpha: false });
const map = createMap();
const town = createTown(Math.floor(Math.random() * 2 ** 31), map);
const view = createView(canvas);
const drawTown = createTownPainter(map);
const drawLight = createLightPainter(map);
const drawZombies = createZombiePainter(map);
const effects = createEffects(map);

let paused = false;
let debug = false;
let fps = 60;
let last = performance.now();

const input = createInput(window, (code) => {
  if (paused) {
    paused = false;
    input.release(); // the press that ends a pause does nothing else
    return;
  }
  if (code === 'Escape') pause();
  if (code === 'KeyG') debug = !debug;
  const choice = { Digit1: 'boris', Digit2: 'dani', Digit3: 'teo' }[code];
  if (choice) switchSurvivor(choice);
});

function pause() {
  paused = true;
  input.release();
}

// Only for trying out step 1. Choosing before the night replaces it in step 3.
function switchSurvivor(id) {
  if (town.player.grab) return;
  town.player.survivor = id;
  pushOut(town.player, SURVIVORS[id].radius, SURVIVORS[id].climbs, map);
}

window.addEventListener('blur', pause);
document.addEventListener('visibilitychange', () => {
  if (document.hidden) pause();
});
window.addEventListener('resize', view.resize);

function frame(now) {
  const elapsed = (now - last) / 1000;
  last = now;
  if (elapsed > 0) fps += (1 / elapsed - fps) * 0.05;

  const { player } = town;
  const dt = paused ? 0 : Math.min(elapsed, MAX_FRAME);
  view.follow(player, map);
  if (!paused) {
    let angle = player.angle;
    if (input.mouse.known) {
      const aim = view.toWorld(input.mouse.x, input.mouse.y);
      angle = Math.atan2(aim.y - player.y, aim.x - player.x);
    }
    const events = updateTown(town, map, input.intent(angle), dt);
    effects.update(town, events, dt);
    for (const event of events) showMessage(event);
    view.follow(player, map);
    view.x += effects.shakeOffset();
  }

  drawTown(ctx, view);
  view.apply(ctx);
  drawDoors(ctx, town, map);
  drawZombies(ctx, town, dt);
  drawSurvivor(ctx, player);
  drawLight(ctx, view, player);
  effects.draw(ctx, view);
  if (debug) drawDebug(ctx, view, town, map);
  updateUI(town, map, { paused, debug, fps, dt });
  requestAnimationFrame(frame);
}

window.town = town; // for looking at the state from the browser console
requestAnimationFrame(frame);
