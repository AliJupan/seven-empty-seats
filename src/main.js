// Starts the game and runs one frame after another.
import { createAudio } from './audio.js';
import { bite } from './bite.js';
import { decideFile } from './bonds.js';
import { MAX_FRAME, SAVE_EVERY, SURVIVORS, TURNED } from './config.js';
import { drawSurvivor } from './draw-people.js';
import { drawAim, drawBite, drawGuard, drawWaking, drawZombieView } from './draw-bite.js';
import { sky } from './sky.js';
import { drawYard, menuSpot, quietTown } from './draw-menu.js';
import { drawTracks } from './draw-tracks.js';
import { drawDevices, drawKeepsakes } from './draw-devices.js';
import { drawDoors } from './draw-doors.js';
import { drawBottles, drawCarried, drawFlares, drawGroundParts, drawSpots, drawTraps } from './draw-items.js';
import { drawBlocks } from './draw-blocks.js';
import { createLightPainter, drawShadows } from './draw-light.js';
import { createTownPainter } from './draw-town.js';
import { createWeather } from './draw-weather.js';
import { createZombiePainter, drawSensed, drawTurned } from './draw-zombies.js';
import { createEffects } from './effects.js';
import { createHints } from './hints.js';
import { createInput } from './input.js';
import { atSchool } from './jobs.js';
import { createMap } from './map.js';
import { createMenu, underway } from './menu.js';
import { dawn, nextNight, startNight, stayIn } from './night.js';
import { updateTown } from './rules.js';
import { load, save } from './save.js';
import { createScreens } from './screens.js';
import { createTown } from './state.js';
import { drawDebug, showMessage, updateUI } from './ui.js';
import { VERSION } from './version.js';
import { createView } from './view.js';

const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d', { alpha: false });
const map = createMap();
const newTown = () => createTown(Math.floor(Math.random() * 2 ** 31), map);
const saved = load(map);
// A game nobody has gone out in yet is made anew, so it has today's balance.
let town = saved && underway(saved) ? saved : newTown();
const view = createView(canvas);
const drawTown = createTownPainter(map);
const drawLight = createLightPainter(map);
const drawZombies = createZombiePainter(map);
const weather = createWeather(map);
const effects = createEffects(map);
const audio = createAudio(map);
const hints = createHints(document.getElementById('hint'));
const showScreen = createScreens(document.getElementById('screen'), {
  choose: (id) => {
    if (startNight(town, map, id)) input.release();
  },
  next: () => nextNight(town),
  stay: () => stayIn(town),
  file: (show) => decideFile(town, show),
  menu: openMenu,
  restart,
});
const menu = createMenu(document.getElementById('menu'), {
  resume: closeMenu,
  restart: () => {
    if (underway(town)) restart();
    closeMenu();
  },
  hints: hints.again,
});

function restart() {
  town = newTown();
  save(town);
}

let paused = false;
let savedPhase = '';
let sinceSave = 0;
let debug = false;
let clock = 0; // seconds of snow, breath and flicker, which stop in a pause
let fps = 60;
let last = performance.now();

const input = createInput(window, (code) => {
  audio.start();
  if (code === 'KeyM') {
    toggleSound();
    return;
  }
  if (menu.isOpen()) {
    menu.press(code);
    return;
  }
  if (paused) {
    paused = false;
    input.release(); // the press that ends a pause does nothing else
    return;
  }
  if (code === 'Escape') {
    if (town.phase === 'night') pause();
    else openMenu();
    return;
  }
  if (code === 'KeyG') debug = !debug;
  const choice = Object.keys(SURVIVORS)[Number(code.replace('Digit', '')) - 1];
  if (choice && startNight(town, map, choice)) input.release();
  if (debug && town.phase === 'night') {
    const { player } = town;
    if (code === 'KeyT') skipAhead(player);
    if (code === 'KeyB' && !player.bitten && !player.turned) bite(town, []);
  }
});

for (const place of document.querySelectorAll('.version')) place.textContent = `Version ${VERSION}`;

const soundButton = document.getElementById('sound');
const nameSound = () => { soundButton.textContent = { on: 'Sound on (M)', 'no music': 'No music (M)', off: 'Sound off (M)' }[audio.mode()]; };
function toggleSound() {
  audio.toggle();
  nameSound();
}
nameSound();
// A click on it must not end the pause.
const menuButton = document.getElementById('to-menu');
menuButton.addEventListener('mousedown', (event) => event.stopPropagation());
menuButton.addEventListener('click', openMenu);

function openMenu() {
  pause();
  save(town);
  menu.open(town);
}

function closeMenu() {
  menu.close();
  paused = false;
  input.release(); // the press that chose this does nothing else
}

// The button takes no focus and no shove: the game keeps all other keys.
soundButton.addEventListener('mousedown', (event) => {
  event.preventDefault();
  event.stopPropagation();
  audio.start();
  toggleSound();
});

// Debug: moves on whichever clock is running.
function skipAhead(player) {
  if (player.turned) player.turned.left -= 30;
  else if (player.bitten) player.bitten.left -= 30;
  else if (town.escape) town.escape.warm += 15;
  else town.time += 60;
}

function pause() {
  if (town.phase !== 'night') return;
  paused = true;
  input.release();
}

// Between nights at once, and during a night every few seconds.
function keepSaved(dt) {
  sinceSave += dt;
  const phase = `${town.seed}-${town.night}-${town.phase}`;
  if (phase === savedPhase && sinceSave < SAVE_EVERY) return;
  savedPhase = phase;
  sinceSave = 0;
  save(town);
}

window.addEventListener('pagehide', () => save(town));
window.addEventListener('blur', pause);
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) return;
  audio.suspend();
  pause();
  save(town);
});
window.addEventListener('resize', view.resize);

function frame(now) {
  const elapsed = (now - last) / 1000;
  last = now;
  if (elapsed > 0) fps += (1 / elapsed - fps) * 0.05;

  const { player } = town;
  const inMenu = menu.isOpen();
  const playing = !paused && !inMenu && town.phase === 'night';
  const dt = !playing ? 0 : Math.min(elapsed, MAX_FRAME);
  let events = [];
  if (!paused || inMenu) clock += Math.min(elapsed, MAX_FRAME);
  view.follow(inMenu ? menuSpot(view) : player, map);
  if (playing) {
    let angle = player.angle;
    let reach;
    if (input.mouse.known) {
      const aim = view.toWorld(input.mouse.x, input.mouse.y);
      angle = Math.atan2(aim.y - player.y, aim.x - player.x);
      reach = Math.hypot(aim.x - player.x, aim.y - player.y);
    }
    events = updateTown(town, map, input.intent(angle, reach), dt);
    effects.update(town, events, dt);
    for (const event of events) showMessage(event);
    view.follow(player, map);
    view.x += effects.shakeOffset();
  }

  if (inMenu) drawBehindMenu(Math.min(elapsed, MAX_FRAME));
  else drawNight(now, dt);
  hints.update(town, map, dt);
  updateUI(town, map, { paused, debug, fps, dt });
  showScreen(town, map);
  // Between nights nothing pauses, but nobody wants music from a window they left.
  const left = (inMenu || town.phase !== 'night') && !document.hasFocus();
  audio.update(town, events, Math.min(elapsed, MAX_FRAME), { silent: left || paused && !inMenu, inMenu });
  keepSaved(dt);
  requestAnimationFrame(frame);
}

function drawBehindMenu(dt) {
  const quiet = quietTown(town);
  drawTown(ctx, view);
  view.apply(ctx);
  drawYard(ctx, town, clock);
  drawLight(ctx, view, quiet.player, 0, clock, quiet.flares, sky(town));
  weather.draw(ctx, view, quiet, clock, dt);
}

function drawNight(now, dt) {
  const { player } = town;
  drawTown(ctx, view);
  view.apply(ctx);
  drawTracks(ctx, view, town);
  drawSpots(ctx, town, map);
  drawDevices(ctx, town, map, clock);
  drawKeepsakes(ctx, town, clock);
  drawDoors(ctx, town, map);
  drawTraps(ctx, town);
  drawGroundParts(ctx, town);
  drawBlocks(ctx, town, map);
  drawBottles(ctx, town, clock);
  drawFlares(ctx, town, clock);
  if (town.phase === 'night' && !player.turned && player.light) drawShadows(ctx, map, town);
  drawZombies(ctx, town, dt);
  drawTraps(ctx, town, true);
  if (!town.escape) drawGuard(ctx, town.guard, map, atSchool(town, 'elena'));
  if (player.turned && town.phase === 'night') {
    drawZombieView(ctx, view, town, map, now / 1000, () => {
      drawGroundParts(ctx, town);
      drawTurned(ctx, player);
      drawCarried(ctx, town);
    });
    view.apply(ctx);
    drawAim(ctx, town.guard, map);
  } else {
    if (town.phase === 'night') {
      drawCarried(ctx, town);
      drawSurvivor(ctx, player, clock);
    }
    drawLight(ctx, view, player, dawn(town), clock, town.flares, sky(town));
  }
  weather.draw(ctx, view, town, clock, dt);
  if (town.phase === 'night') drawSensed(ctx, view, town, map, clock);
  effects.draw(ctx, view);
  if (town.phase === 'night') {
    drawBite(ctx, player, now / 1000);
    drawWaking(ctx, player, TURNED.waking);
  }
  if (debug) drawDebug(ctx, view, town, map);
}

// For looking at the state from the browser console
Object.defineProperty(window, 'town', { get: () => town });
menu.open(town);
requestAnimationFrame(frame);
