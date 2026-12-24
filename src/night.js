// The order of the game: choose who goes, their night, what came of it.
// town.phase is choose, night, report or over.
import { NIGHT, POST, TILE, ZOMBIE } from './config.js';
import { bringKeepsakes, broughtFromViktor, dropKeepsakes, hush, settleBonds } from './bonds.js';
import { applyDoors } from './doors.js';
import { alive, openYard, planEscape } from './escape.js';
import { fillStash, takeStash } from './finds.js';
import { createGuard } from './guard.js';
import { atSchool, helps } from './jobs.js';
import { canPass } from './map.js';
import { pathField } from './paths.js';
import { allHome, carriedPart, givePartToZombie } from './parts.js';
import { createPlayer } from './player.js';
import { random } from './random.js';
import { createRoute } from './route.js';
import { castRay } from './sight.js';
import { layOldTrails } from './tracks.js';
import { bringTraps, dropTraps, packTraps } from './traps.js';
import { createZombie } from './zombies.js';

// Nights until this person has rested, 0 when they can go.
export function restLeft(town, id) {
  const { wentOut, stays } = town.survivors[id];
  if (town.escape) return 0;
  const rest = (helps(town, 'petrov') ? NIGHT.rest : NIGHT.restWithoutPetrov) - (id === 'elena' && town.bonds.tape ? 1 : 0);
  return Math.max(0, stays ? stays.night + 1 - town.night : 0, wentOut === null ? 0 : wentOut + rest + 1 - town.night);
}

export const canGo = (town, id) => town.survivors[id].status === 'home' && restLeft(town, id) === 0;

// Nobody goes out, so that someone can rest.
export function stayIn(town) {
  if (town.phase !== 'choose' || town.escape) return;
  town.route = null;
  town.report = { survivor: null, outcome: 'stayed', part: null, delivered: null, scenes: [] };
  settleBonds(town, null);
  town.phase = 'report';
  if (town.report.scenes.length === 0) nextNight(town);
}

export function startNight(town, map, id) {
  if (town.phase !== 'choose' || !canGo(town, id)) return false;
  town.phase = 'night';
  town.time = 0;
  town.report = null;
  town.survivors[id].wentOut = town.night;
  town.player = createPlayer(id, map.start);
  town.route = createRoute(town.player);
  takeStash(town);
  packTraps(town);
  town.player.hush = hush(town, id);
  if (!helps(town, 'teo')) town.player.bottles = 0;
  town.flares = [];
  town.thrown = [];
  town.guard = createGuard();
  town.devices.bell = null; // it can ring once a night
  // The gate may be broken from an earlier try.
  town.doors = town.doors.filter((d) => d.id !== 'gate');
  applyDoors(town, map);
  settleZombies(town, map);
  if (town.escape) openYard(town, map);
  layOldTrails(town, map);
  return true;
}

// During the day the town goes quiet, and nothing waits right at the gate.
function settleZombies(town, map) {
  const clear = atSchool(town, 'dani') ? NIGHT.clearGate : NIGHT.clearGateAlone;
  const far = (x, y) => Math.hypot(x - map.start.x, y - map.start.y) >= clear;
  // Only ground that can be walked to from the gate, so never the school yard
  const ways = pathField(map, Math.floor(map.start.x / TILE), Math.floor(map.start.y / TILE));
  for (const zombie of town.zombies) {
    const { home, post } = zombie;
    // The horde always goes back to its crate.
    if (home && (post || Math.hypot(zombie.x - home.x, zombie.y - home.y) > NIGHT.roam)) Object.assign(zombie, home);
  }
  sendToPosts(town, map, far, ways);
  if (town.escape) scatter(town, map, ways);
  for (const zombie of town.zombies) {
    Object.assign(zombie, { hesitated: false, lit: 0, trail: 0, state: 'idle', timer: 0, walking: false, staggered: 0, pushX: 0, pushY: 0 });
    const reached = ways[Math.floor(zombie.y / TILE) * map.width + Math.floor(zombie.x / TILE)] < Infinity;
    if (far(zombie.x, zombie.y) && reached) continue;
    let best = null;
    let bestDistance = Infinity;
    for (let ty = 0; ty < map.height; ty++) {
      for (let tx = 0; tx < map.width; tx++) {
        const x = (tx + 0.5) * TILE;
        const y = (ty + 0.5) * TILE;
        const distance = Math.hypot(x - zombie.x, y - zombie.y);
        if (distance >= bestDistance || !far(x, y) || !canPass(map, tx, ty)
          || ways[ty * map.width + tx] === Infinity) continue;
        if (town.zombies.some((z) => z !== zombie && Math.hypot(z.x - x, z.y - y) < ZOMBIE.radius * 2)) continue;
        best = { x, y };
        bestDistance = distance;
      }
    }
    Object.assign(zombie, best);
  }
}

// Between two tries at the last night, whoever came to the engine drifts
// back into town. Otherwise each try would be harder than the one before.
function scatter(town, map, ways) {
  const away = (x, y) => Math.hypot(x - map.start.x, y - map.start.y) >= NIGHT.scatter;
  for (const zombie of town.zombies) {
    zombie.post = null; // nothing calls them back from the gate
    for (let tries = 0; tries < 400 && !away(zombie.x, zombie.y); tries++) {
      const tx = Math.floor(random(town) * map.width);
      const ty = Math.floor(random(town) * map.height);
      const [x, y] = [(tx + 0.5) * TILE, (ty + 0.5) * TILE];
      if (away(x, y) && canPass(map, tx, ty) && ways[ty * map.width + tx] < Infinity) Object.assign(zombie, { x, y });
    }
  }
}

// Something of who they were remains: by night, an old self with empty hands
// is found near a part the group still needs.
function sendToPosts(town, map, far, ways) {
  const wanted = town.parts.filter((p) => p.where === 'hidden' || p.where === 'ground');
  const idle = town.zombies.filter((z) => z.was && !town.parts.some((p) => p.where === 'zombie' && p.by === z.id));
  idle.forEach((zombie, i) => {
    zombie.post = null;
    if (wanted.length === 0) return;
    const part = wanted[i % wanted.length];
    const spots = [];
    const reach = Math.ceil(POST.far / TILE);
    const [px, py] = [Math.floor(part.x / TILE), Math.floor(part.y / TILE)];
    for (let ty = py - reach; ty <= py + reach; ty++) {
      for (let tx = px - reach; tx <= px + reach; tx++) {
        const x = (tx + 0.5) * TILE;
        const y = (ty + 0.5) * TILE;
        const distance = Math.hypot(x - part.x, y - part.y);
        if (distance < POST.near || distance > POST.far || !far(x, y) || !canPass(map, tx, ty)) continue;
        if (!(ways[ty * map.width + tx] < Infinity)) continue;
        if (castRay(map, part.x, part.y, Math.atan2(y - part.y, x - part.x), distance) < distance) continue;
        spots.push({ x, y });
      }
    }
    if (spots.length === 0) return;
    zombie.post = spots[Math.floor(random(town) * spots.length)];
    Object.assign(zombie, zombie.post);
  });
}

// The last night ends when the bus leaves, not at sunrise.
export const timeLeft = (town) => (town.escape ? NIGHT.length : Math.max(0, NIGHT.length - town.time));

// 0 through the night, rising to 1 at sunrise.
export const dawn = (town) => Math.max(0, 1 - timeLeft(town) / NIGHT.dawn);

export function updateNight(town, events, dt) {
  // After a bite, sunrise no longer matters. Only their own clock does.
  const { bitten, turned } = town.player;
  const before = timeLeft(town);
  town.time += dt;
  if (bitten || turned) return;
  for (const warning of NIGHT.warnings) {
    if (before > warning && timeLeft(town) <= warning) events.push({ type: 'time', left: warning });
  }
  if (timeLeft(town) === 0) caughtBySunrise(town, events);
}

export function comeHome(town, events) {
  const part = carriedPart(town);
  if (part) part.where = 'home';
  fillStash(town);
  bringTraps(town);
  finish(town, events, 'home', part, [...bringKeepsakes(town), ...broughtFromViktor(town, part)]);
}

// Bitten, but at the gate: the part is passed through, and they walk away.
export function handOver(town, events) {
  const part = carriedPart(town);
  part.where = 'home';
  fillStash(town);
  bringTraps(town);
  // Those on the way out still count, so they are read before the goodbye.
  const scenes = [...bringKeepsakes(town), ...broughtFromViktor(town, part)];
  for (const scene of scenes) if (scene.choice) decideLater(town, scene);
  joinTheTown(town);
  finish(town, events, 'handed', part, scenes);
}

// A zombie at the gate pushes the part through, and can go on.
export function deliver(town, events) {
  const part = carriedPart(town);
  part.where = 'home';
  town.player.delivered = part.id;
  events.push({ type: 'delivered', part: part.id });
}

// The bus leaves with everyone who is still alive. Whoever was bitten
// stays behind.
export function driveOff(town, events) {
  if (town.player.bitten) joinTheTown(town);
  finish(town, events, 'escaped', null);
  town.phase = 'over';
  town.result = alive(town).length ? 'won' : 'lost';
}

// Turned before the bus could leave. Someone else has to try.
export function failEscape(town, events) {
  joinTheTown(town);
  finish(town, events, 'lost-escape', null);
}

export function loseControl(town, events) {
  finish(town, events, 'lost-control', joinTheTown(town));
}

// Not bitten, but not home either: they turn, and stay in town.
function caughtBySunrise(town, events) {
  finish(town, events, 'sunrise', joinTheTown(town));
}

// The survivor becomes one of the town's zombies. Returns the part they hold.
function joinTheTown(town) {
  const { player } = town;
  const part = carriedPart(town);
  const zombie = createZombie(town, player.x, player.y, player.survivor);
  town.zombies.push(zombie);
  if (part) givePartToZombie(part, zombie);
  town.survivors[player.survivor].status = 'turned';
  dropKeepsakes(town);
  dropTraps(town);
  return part;
}

// Elena is gone, and the letter speaks for itself.
function decideLater(town, scene) {
  scene.choice = false;
  scene.late = true;
}

function finish(town, events, outcome, part, scenes = []) {
  town.player.grab = null;
  town.player.work = null;
  town.phase = 'report';
  town.report = { survivor: town.player.survivor, outcome, part: part?.id ?? null,
    delivered: town.player.delivered, scenes };
  const { survivor } = town.player;
  settleBonds(town, helps(town, survivor) ? null : survivor);
  events.push({ type: 'night-over' });
}

// From the report to the next night, or to the end of the game.
export function nextNight(town) {
  if (town.phase !== 'report') return;
  const missing = town.parts.filter((p) => p.where !== 'home').length;
  if (allHome(town)) {
    if (alive(town).length && town.night < NIGHT.pass) planEscape(town);
    else town.result = 'lost';
  }
  // Only one part can come home each night.
  else if (missing > NIGHT.count - town.night) town.result = 'lost';
  if (town.result) town.phase = 'over';
  else {
    town.night++;
    town.phase = 'choose';
  }
}
