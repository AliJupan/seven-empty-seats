// Starts the game and runs one frame after another.
import { MAX_FRAME, SURVIVORS } from './config.js';
import { drawSurvivor } from './draw-people.js';
import { createLightPainter } from './draw-light.js';
import { createTownPainter } from './draw-town.js';
import { createInput } from './input.js';
import { createMap } from './map.js';
import { pushOut, updatePlayer } from './player.js';
import { createTown } from './state.js';
import { drawDebug, updateUI } from './ui.js';
import { createView } from './view.js';

const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d', { alpha: false });
const map = createMap();
const town = createTown(Math.floor(Math.random() * 2 ** 31), map);
const view = createView(canvas);
const drawTown = createTownPainter(map);
const drawLight = createLightPainter(map);

let paused = false;
let debug = false;
let fps = 60;
let last = performance.now();

const input = createInput(window, (code) => {
  if (paused) {
    paused = false;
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
  town.player.survivor = id;
  pushOut(town.player, SURVIVORS[id].radius, SURVIVORS[id].climbs, map);
}

window.addEventListener('blur', pause);
document.addEventListener('visibilitychange', () => {
  if (document.hidden) pause();
});
window.addEventListener('mousedown', () => {
  paused = false;
});
window.addEventListener('resize', view.resize);

function frame(now) {
  const elapsed = (now - last) / 1000;
  last = now;
  if (elapsed > 0) fps += (1 / elapsed - fps) * 0.05;

  const { player } = town;
  view.follow(player, map);
  if (!paused) {
    let angle = player.angle;
    if (input.mouse.known) {
      const aim = view.toWorld(input.mouse.x, input.mouse.y);
      angle = Math.atan2(aim.y - player.y, aim.x - player.x);
    }
    updatePlayer(player, input.intent(angle), Math.min(elapsed, MAX_FRAME), map);
    view.follow(player, map);
  }

  drawTown(ctx, view);
  view.apply(ctx);
  drawSurvivor(ctx, player);
  drawLight(ctx, view, player);
  if (debug) drawDebug(ctx, view, town, map);
  updateUI(town, map, { paused, debug, fps });
  requestAnimationFrame(frame);
}

window.town = town; // for looking at the state from the browser console
requestAnimationFrame(frame);
