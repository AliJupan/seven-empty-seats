// Starts the game and runs one frame after another.
import { createAudio } from './audio.js';
import { bite } from './bite.js';
import { decideFile } from './bonds.js';
import { LIGHT, MAX_FRAME, SAVE_EVERY, SURVIVORS, TURNED } from './config.js';
import { drawAim, drawBite, drawGuard, drawWaking, drawZombieView } from './draw-bite.js';
import { drawBlocks } from './draw-blocks.js';
import { drawDevices, drawKeepsakes } from './draw-devices.js';
import { drawDoors } from './draw-doors.js';
import { drawBottles, drawCarried, drawFlares, drawGroundParts, drawSpots, drawTraps } from './draw-items.js';
import { createLampLight, drawBulbs } from './draw-lamps.js';
import { drawYard, menuCamera, quietTown } from './draw-menu.js';
import { drawSurvivor, shadowUnder } from './draw-people.js';
import { openStudio } from './draw-pictures.js';
import { createScene } from './draw-scene.js';
import { drawTracks } from './draw-tracks.js';
import { createWeather, weatherLook } from './draw-weather.js';
import { createZombiePainter, drawSensed, drawTurned } from './draw-zombies.js';
import { createEffects } from './effects.js';
import { createHints } from './hints.js';
import { createInput } from './input.js';
import { atSchool } from './jobs.js';
import { createMap } from './map.js';
import { createMenu, underway } from './menu.js';
import { dawn, nextNight, startNight, stayIn } from './night.js';
import { carriedPart } from './parts.js';
import { createQuality } from './quality.js';
import { updateTown } from './rules.js';
import { load, save } from './save.js';
import { createScreens } from './screens.js';
import { sky } from './sky.js';
import { createTown } from './state.js';
import { drawDebug, showMessage, updateUI } from './ui.js';
import { VERSION } from './version.js';
import { createView } from './view.js';

const canvas = document.getElementById('game');
const map = createMap();
const scene = createScene(canvas, map);
if (!scene) {
  document.getElementById('no-3d').hidden = false;
  throw new Error('This browser has no WebGL 2.');
}
openStudio(scene);
// What is written on top of the town: sounds you can see, and warnings
const paper = document.getElementById('marks');
const ctx = paper.getContext('2d');
const newTown = () => createTown(Math.floor(Math.random() * 2 ** 31), map);
const saved = load(map);
// A game nobody has gone out in yet is made anew, so it has today's balance.
let town = saved && underway(saved) ? saved : newTown();
const view = createView(canvas);
const lampsAt = createLampLight(map);
const quality = createQuality();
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
// The graphics card can drop everything, after sleep for example. Then the
// page starts again, and the saved night goes on.
canvas.addEventListener('webglcontextlost', (event) => {
  event.preventDefault();
  pause();
  save(town);
});
canvas.addEventListener('webglcontextrestored', () => location.reload());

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
  if (inMenu) menuCamera(view, clock);
  else view.follow(player, map);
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
    view.shake = effects.shakeOffset();
    view.follow(player, map);
    view.shake = 0;
  }

  quality.watch(elapsed);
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

// A clean sheet on top of the town, as large as the page
function newPaper() {
  if (paper.width !== canvas.width || paper.height !== canvas.height) {
    paper.width = canvas.width;
    paper.height = canvas.height;
  }
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.clearRect(0, 0, paper.width, paper.height);
  ctx.scale(view.pixelRatio, view.pixelRatio);
}

// What changes in the town, whether anyone is out in it or not
function drawThings(from) {
  const { mark, light, pens: { things, beings } } = scene;
  drawTracks(mark, view.ground, from);
  drawSpots(things, mark, from, map);
  drawDevices(things, light, from, map, clock);
  drawKeepsakes(things, mark, light, from, clock);
  drawDoors(things, from, map);
  drawBlocks(things, mark, from, map);
  drawBulbs(things, light, lampsAt(clock));
  // These show through walls, like whoever walks around.
  beings.keeps = true;
  drawTraps(beings, mark, from);
  drawGroundParts(beings, mark, light, from, clock);
  beings.keeps = false;
  drawBottles(beings, mark, light, from, clock);
  drawFlares(beings, light, scene.puff, from, clock);
}

function drawBehindMenu(dt) {
  const quiet = quietTown(town);
  newPaper();
  scene.begin();
  drawThings(quiet);
  drawYard(scene.pens.beings, scene.mark, town, clock);
  weather.draw(scene.puff, view, quiet, clock, dt);
  const { dark, ...air } = weatherLook(town);
  scene.draw(view, { ...air, time: clock, flares: [], player: null, focus: null, beam: false, reach: 0, scale: quality.scale(),
    dark: LIGHT.outdoorDark + dark, dawn: 0, grey: 0, fog: [0.022, 0.034, 0.066, 0.00062] });
}

function drawNight(now, dt) {
  const { player } = town;
  const out = town.phase === 'night';
  const turned = out && Boolean(player.turned);
  const { mark, puff, over, pens: { beings, me } } = scene;
  newPaper();
  scene.begin();
  drawThings(town);
  drawZombies(beings, mark, town, dt);
  if (!town.escape) drawGuard(beings, mark, town.guard, map, atSchool(town, 'elena'));
  const part = out ? carriedPart(town)?.id : null;
  let blind = 0;
  if (turned) {
    me.keeps = true;
    drawTurned(me, player, part);
    blind = drawZombieView(over, town, map, now / 1000);
  } else if (out) {
    drawSurvivor(me, player, clock);
    if (part) drawCarried(me, part, player);
  }
  if (out) shadowUnder(mark, player);
  weather.draw(puff, view, town, clock, dt);

  const { dark, ...air } = weatherLook(town);
  scene.draw(view, { ...air, time: clock, flares: town.flares, scale: quality.scale(), blind, grey: turned ? 1 : 0,
    player: turned ? null : player, focus: out ? player : null, beam: out && !turned && player.light !== false,
    reach: LIGHT.flashlightRange * sky(town).light, dark: LIGHT.outdoorDark + dark, dawn: dawn(town) });

  if (!out) return;
  if (turned) drawAim(ctx, view, town.guard, map);
  drawSensed(ctx, view, town, map, clock);
  effects.draw(ctx, view);
  drawBite(ctx, view, player, now / 1000);
  drawWaking(ctx, view, player, TURNED.waking);
  if (debug) drawDebug(ctx, view, town);
}

// For looking at the state from the browser console
Object.defineProperty(window, 'town', { get: () => town });
menu.open(town);
requestAnimationFrame(frame);
