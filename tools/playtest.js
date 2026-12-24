// A simple computer player that plays whole games, to judge the balance.
// It is no substitute for a person: use it to compare one tuning to another.
//   node tools/playtest.js [games] [game, night or trip] [no-traps]
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';
import { SURVIVORS, TILE } from '../src/config.js';
import { gapBetween } from '../src/combat.js';
import { doorAtTile } from '../src/doors.js';
import { findTarget } from '../src/interact.js';
import { hordeCrate } from '../src/layout.js';
import { canPass, createMap } from '../src/map.js';
import { canGo, nextNight, startNight, stayIn } from '../src/night.js';
import { carriedPart } from '../src/parts.js';
import { clearWalk } from '../src/paths.js';
import { carriedTraps, roomForTrap } from '../src/traps.js';
import { updateTown } from '../src/rules.js';
import { createTown } from '../src/state.js';

const FRAME = 1 / 30;
const CLICKS = 6; // a second, while held
const AWAKE = ['idle', 'look', 'track', 'hunt', 'lunge'];

// rush: runs everywhere. careful: walks, sneaks close to zombies, and goes
// around them where it can. It only knows of zombies within "sees" pixels.
const STYLES = {
  rush: { avoid: 0, sees: 200 },
  careful: { avoid: 14, sees: 330 },
};
// Who goes for what: the best person for each place, or the worst.
const ORDERS = {
  gas: ['dani', 'elena', 'ana', 'mira', 'teo', 'viktor', 'boris', 'petrov'],
  market: ['boris', 'elena', 'ana', 'dani', 'viktor', 'mira', 'teo', 'petrov'],
  apartments: ['teo', 'viktor', 'ana', 'elena', 'mira', 'dani', 'boris', 'petrov'],
  police: ['elena', 'dani', 'teo', 'viktor', 'mira', 'ana', 'boris', 'petrov'],
  factory: ['viktor', 'dani', 'elena', 'teo', 'boris', 'ana', 'mira', 'petrov'],
};

const LAST = ['viktor', 'dani', 'boris', 'teo', 'petrov', 'elena', 'ana', 'mira'];

function goalOf(town, map) {
  const { player } = town;
  const gate = { x: 21 * TILE, y: 49.4 * TILE, kind: 'gate' };
  if (carriedPart(town)) return gate;
  const from = (p) => Math.hypot(p.x - player.x, p.y - player.y);
  const goals = [];
  for (const part of town.parts) {
    if (part.where === 'home') continue;
    if (part.where === 'zombie') {
      const { x, y } = town.zombies.find((z) => z.id === part.by);
      goals.push({ x, y, kind: 'zombie', id: part.by });
    } else if (part.where === 'ground') goals.push({ x: part.x, y: part.y, kind: 'ground' });
    else if (!player.turned) {
      const place = map.places.find((p) => part.spot.startsWith(p.id));
      if (town.aim && place.id !== town.aim || town.aim === null) continue;
      place.spots.forEach(([x, y], i) => {
        const spot = `${place.id}-${i}`;
        if (town.spots.includes(spot) && !town.searched.includes(spot)) goals.push({ x: (x + 0.5) * TILE, y: (y + 0.5) * TILE, kind: 'spot', spot });
      });
    }
  }
  // The crate amid the horde comes last, except for someone who can shove them all.
  const amid = hordeCrate(town, map)?.spot;
  const last = (g) => (g.spot && g.spot === amid && SURVIVORS[player.survivor].shove.hits < 5 ? 1e5 : 0);
  return goals.sort((a, b) => from(a) + last(a) - from(b) - last(b))[0] ?? gate;
}

// Smashing a lock is worth a long way around.
function doorCost(town, map, tile) {
  const door = doorAtTile(town, map, tile % map.width, Math.floor(tile / map.width));
  if (door.state !== 'locked') return 6;
  if (map.doors.find((d) => d.id === door.id).code === town.player.survivor) return 6;
  const { locks } = SURVIVORS[town.player.survivor];
  if (locks) return locks.noise ? 25 : 8;
  return map.doors.find((d) => d.id === door.id).thin ? 30 : 90;
}

// Cheapest way to the goal, where tiles near known zombies cost more.
function route(town, map, goal, style) {
  const { player } = town;
  const size = map.width * map.height;
  const extra = new Float32Array(size);
  if (style.avoid && !player.turned) {
    for (const z of town.zombies) {
      if (z.state === 'down' || Math.hypot(z.x - player.x, z.y - player.y) > style.sees) continue;
      const zx = Math.floor(z.x / TILE);
      const zy = Math.floor(z.y / TILE);
      for (let y = Math.max(0, zy - 3); y <= Math.min(map.height - 1, zy + 3); y++) {
        for (let x = Math.max(0, zx - 3); x <= Math.min(map.width - 1, zx + 3); x++) {
          extra[y * map.width + x] += style.avoid * Math.max(0, 1 - Math.hypot(x - zx, y - zy) / 4);
        }
      }
    }
  }
  const field = new Float32Array(size).fill(Infinity);
  const start = Math.floor(goal.y / TILE) * map.width + Math.floor(goal.x / TILE);
  field[start] = 0;
  const buckets = [[start]];
  const { width, things } = map;
  const step = [1, -1, width, -width];
  // 0 blocked, 1 open, 2 or more: a door, with its price
  const price = new Int16Array(size).fill(-1);
  for (let d = 0; d < buckets.length; d++) {
    const list = buckets[d];
    if (!list) continue;
    for (let i = 0; i < list.length; i++) {
      const tile = list[i];
      if (field[tile] !== d) continue;
      for (let s = 0; s < 4; s++) {
        const next = tile + step[s];
        let p = price[next];
        if (p === -1 || p === undefined) {
          p = things[next] === 'door' ? 1 + doorCost(town, map, next) : canPass(map, next % width, Math.floor(next / width)) ? 1 : 0;
          price[next] = p;
        }
        if (p === 0) continue;
        const cost = d + p + Math.round(extra[next]);
        if (!(cost < field[next])) continue;
        field[next] = cost;
        (buckets[cost] ??= []).push(next);
      }
    }
  }
  return field;
}

function wayOn(map, field, player) {
  const tx = Math.floor(player.x / TILE);
  const ty = Math.floor(player.y / TILE);
  let best = null;
  let least = field[ty * map.width + tx];
  for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]]) {
    const cost = field[(ty + dy) * map.width + tx + dx];
    if (!(cost < least)) continue;
    if (dx && dy && !(canPass(map, tx + dx, ty) && canPass(map, tx, ty + dy) && canPass(map, tx + dx, ty + dy))) continue;
    best = { x: (tx + dx + 0.5) * TILE, y: (ty + dy + 0.5) * TILE };
    least = cost;
  }
  return best;
}

// Fits, starts, holds the gate, and runs back whenever the engine dies.
function createEscapeBot(town, map) {
  const bus = { x: 29.4 * TILE, y: 55.6 * TILE };
  const gate = { x: 21 * TILE, y: 51.5 * TILE };
  let click = 0;
  let nextThrow = 0;
  return () => {
    const { player, escape } = town;
    const intent = { dx: 0, dy: 0, angle: player.angle, run: false, sneak: false, shove: false, use: false,
      usePressed: false, drop: false, giveIn: false, throwing: false, light: false, flare: false,
      bandage: Boolean(player.bitten && !player.bandaged), medicine: Boolean(player.bitten) };
    click -= FRAME;
    nextThrow -= FRAME;
    if (player.grab) {
      if (player.bullets && player.shoveWait === 0) return { ...intent, shoot: true };
      intent.shove = click <= 0;
      if (click <= 0) click = 1 / CLICKS;
      return intent;
    }
    const [closest] = town.zombies.filter((z) => AWAKE.includes(z.state) && z.y > 50.5 * TILE)
      .map((z) => ({ z, gap: gapBetween(player, z) })).sort((a, b) => a.gap - b.gap);
    if (closest && closest.gap < 26) {
      intent.angle = Math.atan2(closest.z.y - player.y, closest.z.x - player.x);
      if (player.shoveWait === 0) {
        intent.shove = true;
        return intent;
      }
    }
    const broken = town.doors.find((d) => d.id === 'gate').state === 'broken';
    const goal = escape.engine === 'running' && !broken ? gate : bus;
    if (broken && nextThrow <= 0 && (player.flares || player.bottles)) {
      nextThrow = 5;
      return { ...intent, angle: Math.atan2(74 * TILE - player.y, 30 * TILE - player.x), reach: 340,
        flare: player.flares > 0, throwing: player.flares === 0 };
    }
    const far = Math.hypot(goal.x - player.x, goal.y - player.y);
    let [x, y] = [goal.x - player.x, goal.y - player.y];
    const target = findTarget(town, map);
    if (far < 26 && target && !(closest && closest.gap < 16)) return { ...intent, use: true };
    // Nothing to do at the bus while it warms up: keep away from them.
    if (closest && closest.gap < 90 && escape.engine === 'running') [x, y] = [player.x - closest.z.x, player.y - closest.z.y];
    else if (far < 14) return intent;
    else if (!clearWalk(map, player.x, player.y, goal.x, goal.y, SURVIVORS[player.survivor].radius)) {
      const next = wayOn(map, route(town, map, goal, { avoid: 0 }), player) ?? goal;
      [x, y] = [next.x - player.x, next.y - player.y];
    }
    const length = Math.hypot(x, y);
    intent.dx = Math.abs(x) > length * 0.35 ? Math.sign(x) : 0;
    intent.dy = Math.abs(y) > length * 0.35 ? Math.sign(y) : 0;
    intent.run = true;
    return intent;
  };
}

// Only the last night, started by one person with nothing in reserve
function playEscape(seed, who) {
  const map = createMap();
  const town = createTown(seed, map);
  for (const part of town.parts) part.where = 'home';
  town.phase = 'report';
  nextNight(town);
  startNight(town, map, who);
  const bot = createEscapeBot(town, map);
  const seen = { who, brokenAt: null, bites: 0, low: 1 }; // low: the least that was left of the gate
  const gate = town.doors.find((d) => d.id === 'gate');
  const whole = gate.strength;
  while (town.phase === 'night') {
    seen.low = Math.min(seen.low, gate.state === 'closed' ? gate.strength / whole : 0);
    for (const event of updateTown(town, map, bot(), FRAME)) {
      if (event.type === 'gate-broken') seen.brokenAt = town.escape.warm;
      if (event.type === 'bite') seen.bites++;
    }
    if (town.time > 900) throw new Error(`stuck: seed ${seed}, last night, ${who}`);
  }
  return { ...seen, time: town.time, out: town.report.outcome === 'escaped', safe: town.survivors[who].status === 'home' };
}

function reportEscape(who, games) {
  const played = Array.from({ length: games }, (_, i) => playEscape(i + 1, who));
  const share = (test) => `${Math.round((100 * played.filter(test).length) / games)}%`;
  const broken = played.filter((p) => p.brokenAt !== null);
  const mean = (list, of) => (list.reduce((sum, p) => sum + of(p), 0) / Math.max(1, list.length)).toFixed(0);
  return `last night, ${who}: bus out ${share((p) => p.out)}, unhurt ${share((p) => p.safe && p.out)}, gate down to ${mean(played, (p) => p.low * 100)}%, broken ${share((p) => p.brokenAt !== null)} after ${mean(broken, (p) => p.brokenAt)} s warm, ${mean(played, (p) => p.time)} s`;
}

// An old self with a part: set the trap in its way, step behind it, and make
// just enough noise. If it doesn't come, break a bottle on the trap. Returns what to do,
// or null when there is nothing to do with a trap.
function createTrapper(town, map) {
  let since = 0;
  let nextLure = 0;
  return (goal, hunted, intent) => {
    const { player } = town;
    const old = goal.kind === 'zombie' && town.zombies.find((z) => z.id === goal.id);
    if (!old?.was || player.turned || player.bitten || old.state === 'caught') return null;
    const far = Math.hypot(old.x - player.x, old.y - player.y);
    const set = town.traps.find((t) => t.where === 'set');
    nextLure -= FRAME;
    if (!set) {
      const free = clearWalk(map, old.x, old.y, player.x, player.y, 11);
      // Someone else who is closer would step into it first.
      const first = !town.zombies.some((z) => z !== old && AWAKE.includes(z.state) && Math.hypot(z.x - player.x, z.y - player.y) < far - 5);
      if (hunted || !carriedTraps(town).length || far > 300 || far < 80 || !free || !first || !roomForTrap(town, map)) return null;
      return { ...intent, trap: true };
    }
    since += FRAME;
    if (since > 30 || Math.hypot(old.x - set.x, old.y - set.y) > 420) return null; // it didn't work
    const away = Math.atan2(set.y - old.y, set.x - old.x);
    const stand = { x: set.x + Math.cos(away) * 60, y: set.y + Math.sin(away) * 60 };
    const [x, y] = [stand.x - player.x, stand.y - player.y];
    const left = Math.hypot(x, y);
    const angle = Math.atan2(set.y - player.y, set.x - player.x);
    if (left > 30 && clearWalk(map, player.x, player.y, stand.x, stand.y, 14)) {
      return { ...intent, dx: Math.abs(x) > left * 0.35 ? Math.sign(x) : 0, dy: Math.abs(y) > left * 0.35 ? Math.sign(y) : 0, angle, sneak: old.state === 'idle', run: old.state !== 'idle' };
    }
    if (old.state !== 'idle' && old.state !== 'look') return { ...intent, angle }; // it is coming: wait
    if (nextLure <= 0 && player.bottles && since > 5) {
      nextLure = 7;
      return { ...intent, throwing: true, angle, reach: Math.hypot(set.x - player.x, set.y - player.y) };
    }
    if (nextLure <= 0) return { ...intent, angle, run: Math.hypot(old.x - player.x, old.y - player.y) > 130, dx: Math.sign(Math.sin(since * 9)) };
    return { ...intent, angle };
  };
}

function createBot(town, map, style) {
  const trapper = createTrapper(town, map);
  let wait = 0;
  let click = 0;
  let press = 0;
  let field = null;
  let goal = null;
  let nextThrow = 0;
  return () => {
    const { player } = town;
    const intent = { dx: 0, dy: 0, angle: player.angle, run: false, sneak: false, shove: false,
      use: false, usePressed: false, drop: false, giveIn: false, throwing: false, light: false, bandage: false, flare: false, shoot: false };
    if (player.bitten && !player.bandaged) intent.bandage = true;
    nextThrow -= FRAME;
    click -= FRAME;
    press -= FRAME;
    wait -= FRAME;
    if (player.grab) {
      if (player.bullets && player.shoveWait === 0) return { ...intent, shoot: true };
      if (click <= 0) {
        intent.shove = true;
        click = 1 / CLICKS;
      }
      return intent;
    }
    if (wait <= 0 || !goal) {
      wait = 0.4;
      goal = goalOf(town, map);
      field = route(town, map, goal, style);
    }
    if (player.turned && !carriedPart(town) && !town.parts.some((p) => p.where === 'ground')) intent.giveIn = true;

    const near = town.zombies.filter((z) => AWAKE.includes(z.state))
      .map((z) => ({ z, gap: gapBetween(player, z) })).sort((a, b) => a.gap - b.gap);
    const closest = near[0];
    const hunted = near.some(({ z, gap }) => z.state !== 'idle' && gap < 170);
    const byTrap = !workerData.noTraps && !(closest?.gap < 24 && closest.z.state !== 'idle') && trapper(goal, hunted, intent);
    if (byTrap) return byTrap;
    if (!player.turned && closest && player.shoveWait === 0
      && (closest.gap < 24 && closest.z.state !== 'idle' || goal.kind === 'zombie' && closest.z.id === goal.id && closest.gap < 28)) {
      intent.angle = Math.atan2(closest.z.y - player.y, closest.z.x - player.x);
      intent.shove = true;
      return intent;
    }

    // Anyone else sends the horde away first, with a bottle or a flare.
    const horde = goal.kind === 'spot' && hordeCrate(town, map)?.spot === goal.spot;
    const toCrate = Math.hypot(goal.x - player.x, goal.y - player.y);
    if (horde && !player.turned && SURVIVORS[player.survivor].shove.hits < 5 && toCrate < 190 && toCrate > 90 && nextThrow <= 0 && (player.bottles || player.flares)
      && town.zombies.filter((z) => z.state === 'idle' && Math.hypot(z.x - goal.x, z.y - goal.y) < 80).length >= 3) {
      nextThrow = 9;
      return { ...intent, throwing: player.bottles > 0, flare: player.bottles === 0, angle: Math.atan2(goal.y - player.y, goal.x - player.x), reach: 400 };
    }
    if (horde && toCrate < 190 && toCrate > 110 && nextThrow > 7.2) return intent; // let them go

    // Someone strong walks up to the crate and shoves everyone around it over.
    const { hits, down } = SURVIVORS[player.survivor].shove;
    const atCrate = goal.kind === 'spot' && Math.hypot(goal.x - player.x, goal.y - player.y) < 120;
    if (!player.turned && atCrate && hits > 4 && player.shoveWait === 0 && !(player.work?.time > 0.2 && !hunted)) {
      const crowd = near.filter(({ gap }) => gap < 29);
      if (crowd.length >= 1 || crowd.some(({ z }) => z.state !== 'idle')) {
        // Towards the direction that hits most of them
        const hit = (angle) => crowd.filter(({ z }) => Math.cos(Math.atan2(z.y - player.y, z.x - player.x) - angle) > Math.cos((SURVIVORS[player.survivor].shove.halfAngle ?? 1) - 0.05)).length;
        intent.angle = Array.from({ length: 16 }, (_, i) => i * Math.PI / 8).sort((a, b) => hit(b) - hit(a))[0];
        intent.shove = true;
        return intent;
      }
    }

    if (!player.turned && style.avoid) {
      // Lights off close to a calm one, and a bottle for those that hunt
      const dark = near.some(({ z, gap }) => gap < 190 && z.state === 'idle');
      if (player.light === dark) intent.light = true;
      const many = near.filter(({ z, gap }) => z.state === 'hunt' && gap < 220).length;
      if (many >= 3 && player.flares && nextThrow <= 0) {
        intent.flare = true;
        intent.angle = Math.atan2(closest.z.y - player.y, closest.z.x - player.x);
        nextThrow = 8;
        return intent;
      }
      if (hunted && closest.gap > 30 && player.bottles && nextThrow <= 0) {
        const back = Math.atan2(closest.z.y - player.y, closest.z.x - player.x);
        Object.assign(intent, { throwing: true, angle: back, reach: 400 });
        nextThrow = 2.5;
        return intent;
      }
    }

    const target = findTarget(town, map);
    const work = target && (target.kind === 'part' || target.kind === 'steal'
      || target.kind === 'gate' && goal.kind === 'gate'
      || target.kind === 'spot' && target.spot === goal.spot);
    const next = wayOn(map, field, player);
    const shutAhead = next && map.things[Math.floor(next.y / TILE) * map.width + Math.floor(next.x / TILE)] === 'door';
    const danger = closest && closest.gap < 45 && closest.z.state !== 'idle';
    if ((work || shutAhead && target?.kind === 'door') && !(danger && style.avoid)) {
      intent.use = true;
      intent.usePressed = press <= 0;
      if (press <= 0) press = 0.5;
      return intent;
    }
    if (shutAhead && player.turned) intent.shove = true;
    const to = next ?? goal;
    const x = to.x - player.x;
    const y = to.y - player.y;
    const far = Math.hypot(x, y);
    intent.dx = Math.abs(x) > far * 0.35 ? Math.sign(x) : 0;
    intent.dy = Math.abs(y) > far * 0.35 ? Math.sign(y) : 0;
    intent.angle = Math.atan2(y, x);
    if (!style.avoid || hunted) intent.run = true;
    else if (closest && closest.gap < 150) intent.sneak = true;
    return intent;
  };
}

function play(seed, style, best) {
  const map = createMap();
  const town = createTown(seed, map);
  const nights = [];
  let fetched = null; // nights it took to bring all parts home
  while (town.phase !== 'over') {
    // The best person who has rested, and the place that suits them
    const wanted = town.parts.filter((p) => p.where === 'hidden').map((p) => p.spot.split('-')[0]);
    const rank = (id, aim) => ORDERS[aim ?? 'gas'].indexOf(id) * (best ? 1 : -1);
    const plans = Object.keys(SURVIVORS).filter((id) => canGo(town, id))
      .flatMap((id) => (wanted.length ? wanted : [null]).map((aim) => ({ id, aim }))).sort((a, b) => rank(a.id, a.aim) - rank(b.id, b.aim));
    if (plans.length === 0) {
      stayIn(town);
      continue;
    }
    // A part that is no longer hidden is easier to fetch.
    const loose = town.parts.some((p) => p.where === 'ground');
    // The engine and the gate matter on the last night, not the place.
    const { id: who, aim } = town.escape ? plans.sort((a, b) => LAST.indexOf(a.id) - LAST.indexOf(b.id))[0] : plans[0];
    town.aim = loose ? null : aim;
    startNight(town, map, who);
    if (town.escape && fetched === null) fetched = nights.length;
    const bot = town.escape ? createEscapeBot(town, map) : createBot(town, map, style);
    let bites = 0;
    let grabs = 0;
    let time = 0;
    while (town.phase === 'night') {
      for (const event of updateTown(town, map, bot(), FRAME)) {
        if (event.type === 'bite') bites++;
        if (event.type === 'grab') grabs++;
      }
      time += FRAME;
      if (time > 900) throw new Error(`stuck: seed ${seed}, night ${town.night}, ${who}`);
    }
    if (!town.escape) nights.push({ who, aim: town.aim ?? 'old self', time, bites, grabs, ...town.report });
    nextNight(town);
  }
  return { won: town.result === 'won', fetched: fetched !== null, parts: town.parts.filter((p) => p.where === 'home').length, lost: Object.values(town.survivors).filter((s) => s.status !== 'home').length, all: Object.values(town.survivors).every((s) => s.status === 'home'), nights };
}

// One trip by one person on the first night, to each place in turn
function reportSolo(who, games) {
  const count = {};
  for (let seed = 1; seed <= games; seed++) {
    const map = createMap();
    const town = createTown(seed, map);
    const part = town.parts[seed % 5];
    town.aim = part.spot.split('-')[0];
    startNight(town, map, who);
    const bot = createBot(town, map, STYLES.careful);
    const tally = count[town.aim] ??= { trips: 0, parts: 0, safe: 0 };
    while (town.phase === 'night' && town.time < 900) updateTown(town, map, bot(), FRAME);
    tally.trips++;
    if (town.parts.some((p) => p.where === 'home')) tally.parts++;
    if (town.survivors[who].status === 'home') tally.safe++;
  }
  const all = Object.values(count).reduce((sum, t) => ({ trips: sum.trips + t.trips, parts: sum.parts + t.parts, safe: sum.safe + t.safe }));
  const text = ({ trips, parts, safe }) => `part ${Math.round((100 * parts) / trips)}%, unhurt ${Math.round((100 * safe) / trips)}%`;
  return `one trip, ${who.padEnd(6)}: ${text(all)}  (${Object.keys(ORDERS).map((id) => `${id} ${count[id] ? text(count[id]) : '-'}`).join('; ')})`;
}

function report(name, best, games) {
  const played = Array.from({ length: games }, (_, i) => play(i + 1, STYLES[name], best));
  const nights = played.flatMap((g) => g.nights);
  const share = (list, test) => `${Math.round((100 * list.filter(test).length) / Math.max(1, list.length))}%`;
  const mean = (list, of) => (list.reduce((sum, n) => sum + of(n), 0) / Math.max(1, list.length)).toFixed(1);
  const lines = [`${name}, ${best ? 'best' : 'worst'} person for each place: won ${share(played, (g) => g.won)}`
    + `, with nobody lost ${share(played, (g) => g.won && g.all)}, all parts home ${share(played, (g) => g.fetched)}, ${mean(played, (g) => g.parts)} parts, ${mean(played, (g) => g.lost)} lost`];
  for (const who of Object.keys(SURVIVORS)) {
    const own = nights.filter((n) => n.who === who);
    lines.push(`  ${who.padEnd(6)} ${String(own.length).padStart(3)} nights, bitten ${share(own, (n) => n.bites)}`
      + `, grabs ${mean(own, (n) => n.grabs)}, ${mean(own, (n) => n.time)} s, part home ${share(own, (n) => (n.part && ['home', 'handed'].includes(n.outcome)) || n.delivered)}`);
  }
  return lines.join('\n');
}

// Each setup plays in its own thread. A second argument plays only one kind:
// game, night (the last one) or trip.
if (isMainThread) {
  const games = Number(process.argv[2] ?? 40);
  const only = process.argv[3];
  const noTraps = process.argv[4] === 'no-traps';
  const setups = [...Object.keys(STYLES).flatMap((name) => [true, false].map((best) => ({ name, best, games }))),
    ...Object.keys(SURVIVORS).map((escape) => ({ escape, games })),
    ...Object.keys(SURVIVORS).map((solo) => ({ solo, games }))]
    .filter((s) => !only || only === (s.escape ? 'night' : s.solo ? 'trip' : 'game'));
  const texts = await Promise.all(setups.map((setup) => new Promise((resolve, reject) => {
    new Worker(new URL(import.meta.url), { workerData: { ...setup, noTraps } }).on('message', resolve).on('error', reject);
  })));
  console.log(texts.join('\n\n'));
} else parentPort.postMessage(workerData.solo ? reportSolo(workerData.solo, workerData.games) : workerData.escape ? reportEscape(workerData.escape, workerData.games)
  : report(workerData.name, workerData.best, workerData.games));
