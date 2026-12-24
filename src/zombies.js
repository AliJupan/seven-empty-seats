// What zombies do. They follow sounds, and otherwise only notice you when
// you touch, or shine a light in their face from close by.
//
// idle   wandering         look  feeling around where a sound was
// track  following footprints
// hunt   going to a sound  lunge about to grab
// hold   grabbing          down  shoved over
// stagger  an old self shoved once, still on its feet
// hesitate an old self before someone it loved
// caught   in a trap, see traps.js
import { CALL_EVERY, DOOR, LIGHT, NOTICE, OLD_SELF, POST, SENSE, SURVIVORS, TILE, TRACKS, ZOMBIE } from './config.js';
import { hesitation } from './bonds.js';
import { gapBetween, grab } from './combat.js';
import { bashDoor, doorAtTile } from './doors.js';
import { hordeCrate } from './layout.js';
import { GROUND, canPass, placeAt, thingAt } from './map.js';
import { makeNoise } from './noise.js';
import { clearWalk, nextTile } from './paths.js';
import { pushOut } from './player.js';
import { between, random } from './random.js';
import { castRay } from './sight.js';
import { sky } from './sky.js';
import { freshPrint } from './tracks.js';

const INDOORS = ['apartments', 'police', 'factory', 'church', 'pharmacy', 'garage'];

const anywhere = (town, map) => ({
  x: (Math.floor(random(town) * map.width) + 0.5) * TILE, y: (Math.floor(random(town) * map.height) + 0.5) * TILE });

function near(town, crate) {
  const angle = between(town, -Math.PI, Math.PI);
  const far = ZOMBIE.hordeRange * Math.sqrt(random(town)); // evenly over the circle
  return { x: (crate.x + 0.5) * TILE + Math.cos(angle) * far, y: (crate.y + 0.5) * TILE + Math.sin(angle) * far };
}

export function placeZombies(town, map) {
  const crate = hordeCrate(town, map);
  for (const [area, count] of Object.entries(ZOMBIE.counts)) {
    for (let placed = 0, tries = 0; placed < count && tries < 5000; tries++) {
      // The first ones at the market stand around one crate.
      const amid = area === crate?.place && placed < ZOMBIE.horde;
      const { x, y } = amid ? near(town, crate) : anywhere(town, map);
      const tx = Math.floor(x / TILE);
      const ty = Math.floor(y / TILE);
      const inside = map.ground[ty * map.width + tx] === GROUND.FLOOR;
      if ((placeAt(map, x, y)?.id ?? 'streets') !== area || !canPass(map, tx, ty)) continue;
      if (INDOORS.includes(area) && !inside) continue;
      if (area === 'streets' && map.ground[ty * map.width + tx] !== GROUND.ROAD) continue;
      if (Math.hypot(x - map.start.x, y - map.start.y) < ZOMBIE.safeStart) continue;
      if (town.zombies.some((z) => Math.hypot(z.x - x, z.y - y) < (amid ? ZOMBIE.hordeApart : TILE * 1.5))) continue;
      town.zombies.push({ ...createZombie(town, x, y), home: { x, y }, post: amid ? { x, y, leash: ZOMBIE.hordeLeash } : null });
      placed++;
    }
  }
}

// was: the survivor this used to be, or null.
export function createZombie(town, x, y, was = null) {
  return {
    id: town.zombies.length + 1,
    was,
    x,
    y,
    angle: between(town, -Math.PI, Math.PI),
    pace: between(town, 1 - ZOMBIE.speedSpread, 1 + ZOMBIE.speedSpread),
    state: 'idle',
    timer: 0, // seconds left in look, lunge and down
    turn: between(town, 0, 5), // seconds until it changes its mind
    walking: false,
    walked: 0,
    targetX: x,
    targetY: y,
    staggered: 0, // seconds during which another shove counts for an old self
    shoved: 0, // how many have
    sensed: 0, // seconds Ana's old self has felt someone move
    call: 0, // seconds until Petrov's old self groans again
    hesitated: false, // before someone it loved, once a night
    trail: 0, // when the last footprint it followed was made
    sniff: 0, // seconds until it looks for prints again
    lit: 0, // seconds it has had a light in its face
    home: null, // { x, y } where it drifts back to by day. Old selves have none
    post: null, // { x, y } it keeps coming back to
    bash: 0, // seconds until it can hit a door again
    pushX: 0,
    pushY: 0,
  };
}

export function updateZombies(town, map, events, dt) {
  for (const zombie of town.zombies) {
    const startX = zombie.x;
    const startY = zombie.y;
    zombie.timer -= dt;
    zombie.bash = Math.max(0, zombie.bash - dt);
    zombie.staggered = Math.max(0, zombie.staggered - dt);
    noticeLight(zombie, town, map, events, dt);
    if (trait(zombie).senses) senseNear(zombie, town, events, dt);
    if (trait(zombie).calls) callOthers(zombie, town, events, dt);
    ACT[zombie.state](zombie, town, map, events, dt);
    pushOut(zombie, ZOMBIE.radius, false, map);
    zombie.walked += Math.hypot(zombie.x - startX, zombie.y - startY);
  }
  keepApart(town, map);
}

// Whether the player's beam falls on something at (x, y)
export function inBeam(player, x, y, range) {
  if (!player.light || player.turned || Math.hypot(x - player.x, y - player.y) > range) return false;
  return Math.abs(turnTo(player.angle, Math.atan2(y - player.y, x - player.x))) < LIGHT.flashlightHalfAngle;
}
const turnTo = (from, to) => Math.atan2(Math.sin(to - from), Math.cos(to - from));

function noticeLight(zombie, town, map, events, dt) {
  const { player } = town;
  const { x, y } = zombie;
  const dazzled = ['idle', 'look', 'track'].includes(zombie.state) && inBeam(player, x, y, NOTICE.range * sky(town).notice)
    && Math.abs(turnTo(zombie.angle, Math.atan2(player.y - y, player.x - x))) < NOTICE.facing
    && canTouch(zombie, player, map);
  if (!dazzled) {
    zombie.lit = Math.max(0, zombie.lit - dt);
    return;
  }
  if (zombie.lit < NOTICE.warning && zombie.lit + dt >= NOTICE.warning) events.push({ type: 'stir', x, y, id: zombie.id });
  zombie.lit += dt;
  if (zombie.lit < NOTICE.time) return;
  if (!trait(zombie).silent) events.push({ type: 'alert', x, y });
  Object.assign(zombie, { lit: 0, state: 'hunt', targetX: player.x, targetY: player.y });
}

// Standing still is the way to hide from it.
function senseNear(zombie, town, events, dt) {
  const { player } = town;
  const { x, y } = zombie;
  const felt = ['idle', 'look', 'track'].includes(zombie.state) && player.moving && !player.turned
    && Math.hypot(player.x - x, player.y - y) < trait(zombie).senses;
  const before = zombie.sensed ?? 0;
  zombie.sensed = Math.max(0, before + (felt ? dt : -dt));
  if (before < SENSE.warning && zombie.sensed >= SENSE.warning) events.push({ type: 'stir', x, y, id: zombie.id });
  if (zombie.sensed < SENSE.time) return;
  events.push({ type: 'alert', x, y });
  Object.assign(zombie, { sensed: 0, state: 'hunt', targetX: player.x, targetY: player.y });
}

// The others come to the groan, but it doesn't turn him around.
function callOthers(zombie, town, events, dt) {
  zombie.call = Math.max(0, (zombie.call ?? 0) - dt);
  if (!['hunt', 'lunge', 'hold'].includes(zombie.state) || zombie.call > 0) return;
  zombie.call = CALL_EVERY;
  const { state, targetX, targetY } = zombie;
  makeNoise(town, events, zombie.x, zombie.y, trait(zombie).calls, 'call');
  Object.assign(zombie, { state, targetX, targetY });
}

// Old selves keep what they were good at. The others are all alike.
const trait = (zombie) => OLD_SELF[zombie.was] ?? ZOMBIE;

const ACT = {
  idle(zombie, town, map, events, dt) {
    if (tryLunge(zombie, town, map, events, ZOMBIE.touch)) return;
    const { post } = zombie;
    if (post && Math.hypot(post.x - zombie.x, post.y - zombie.y) > (post.leash ?? POST.leash)
      && clearWalk(map, zombie.x, zombie.y, post.x, post.y, ZOMBIE.radius)) {
      stepTo(zombie, post.x, post.y, ZOMBIE.wanderSpeed * 1.6, dt);
      return;
    }
    wander(zombie, town, ZOMBIE.wanderSpeed, dt);
  },

  look(zombie, town, map, events, dt) {
    if (tryLunge(zombie, town, map, events, trait(zombie).reach)) return;
    if (sniffOut(zombie, town, map, events, dt)) return;
    wander(zombie, town, ZOMBIE.wanderSpeed * 1.6, dt);
    if (zombie.timer <= 0) zombie.state = 'idle';
  },

  track(zombie, town, map, events, dt) {
    if (tryLunge(zombie, town, map, events, trait(zombie).reach)) return;
    if (Math.hypot(zombie.targetX - zombie.x, zombie.targetY - zombie.y) > 6 && zombie.timer > 0) {
      stepTo(zombie, zombie.targetX, zombie.targetY, TRACKS.speed, dt);
      return;
    }
    zombie.sniff = 0;
    if (!sniffOut(zombie, town, map, events, dt)) lookAround(zombie);
  },

  hunt(zombie, town, map, events, dt) {
    if (tryLunge(zombie, town, map, events, trait(zombie).reach)) return;
    const { targetX, targetY } = zombie;
    if (Math.hypot(targetX - zombie.x, targetY - zombie.y) < 14) {
      lookAround(zombie);
      return;
    }
    const speed = trait(zombie).huntSpeed * zombie.pace;
    if (clearWalk(map, zombie.x, zombie.y, targetX, targetY, ZOMBIE.radius)) {
      stepTo(zombie, targetX, targetY, speed, dt);
      return;
    }
    const next = nextTile(map, zombie.x, zombie.y, targetX, targetY);
    if (!next) {
      lookAround(zombie);
      return;
    }
    const x = (next.tx + 0.5) * TILE;
    const y = (next.ty + 0.5) * TILE;
    const thing = thingAt(map, next.tx, next.ty);
    if (thing.blocks && Math.hypot(x - zombie.x, y - zombie.y) < TILE * 0.5 + ZOMBIE.radius + 4) {
      zombie.angle = Math.atan2(y - zombie.y, x - zombie.x);
      const door = doorAtTile(town, map, next.tx, next.ty);
      if (!door) lookAround(zombie); // the sound came from inside something
      else if (zombie.bash === 0) {
        zombie.bash = DOOR.bashEvery;
        // Its own noise must not become its new target.
        bashDoor(town, map, events, door, trait(zombie).bashForce);
        zombie.state = 'hunt';
        zombie.targetX = targetX;
        zombie.targetY = targetY;
      }
      return;
    }
    stepTo(zombie, x, y, speed, dt);
  },

  lunge(zombie, town, map, events, dt) {
    const { player } = town;
    if (gapBetween(player, zombie) > 0) stepTo(zombie, player.x, player.y, ZOMBIE.lungeSpeed, dt);
    if (zombie.timer > 0) return;
    if (gapBetween(player, zombie) <= trait(zombie).reach + ZOMBIE.lungeSlack && player.safe === 0 && !player.turned
      && canTouch(zombie, player, map)) grab(town, events, zombie);
    else lookAround(zombie);
  },

  hold(zombie, town) {
    if (!town.player.grab?.by.includes(zombie.id)) lookAround(zombie);
  },

  hesitate: waitOut,
  caught: waitOut,

  down: slideBack,
  stagger: slideBack,
};

function waitOut(zombie) {
  if (zombie.timer <= 0) lookAround(zombie);
}

function slideBack(zombie, town, map, events, dt) {
  zombie.x += zombie.pushX * dt;
  zombie.y += zombie.pushY * dt;
  const slow = Math.exp(-6 * dt);
  zombie.pushX *= slow;
  zombie.pushY *= slow;
  if (zombie.timer <= 0) lookAround(zombie);
}

// Goes on to a newer print than the last one, if there is one close by.
function sniffOut(zombie, town, map, events, dt) {
  zombie.sniff = (zombie.sniff ?? 0) - dt;
  if (zombie.sniff > 0 || town.player.turned) return false;
  zombie.sniff = TRACKS.sniff;
  const print = freshPrint(town, zombie.x, zombie.y, zombie.trail ?? 0);
  if (!print || !clearWalk(map, zombie.x, zombie.y, print.x, print.y, ZOMBIE.radius)) return false;
  if (zombie.state !== 'track') events.push({ type: 'track', x: zombie.x, y: zombie.y });
  Object.assign(zombie, { state: 'track', timer: 3, trail: print.at, targetX: print.x, targetY: print.y });
  return true;
}

function lookAround(zombie) {
  zombie.state = 'look';
  zombie.timer = ZOMBIE.searchTime;
  zombie.turn = 0;
}

function canTouch(zombie, player, map) {
  const distance = Math.hypot(player.x - zombie.x, player.y - zombie.y);
  return castRay(map, zombie.x, zombie.y, Math.atan2(player.y - zombie.y, player.x - zombie.x), distance) >= distance;
}

function tryLunge(zombie, town, map, events, reach) {
  const { player } = town;
  if (player.turned || player.safe > 0 || gapBetween(player, zombie) > reach || !canTouch(zombie, player, map)) return false;
  const pause = zombie.was && !zombie.hesitated ? hesitation(town, zombie.was) : 0;
  if (pause > 0) {
    Object.assign(zombie, { state: 'hesitate', timer: pause, hesitated: true, angle: Math.atan2(player.y - zombie.y, player.x - zombie.x) });
    events.push({ type: 'hesitate', was: zombie.was });
    return true;
  }
  zombie.state = 'lunge';
  zombie.timer = trait(zombie).lungeTime;
  events.push({ type: 'lunge', x: zombie.x, y: zombie.y });
  return true;
}

function wander(zombie, town, speed, dt) {
  zombie.turn -= dt;
  if (zombie.turn <= 0) {
    zombie.walking = !zombie.walking;
    zombie.angle += between(town, -2, 2);
    zombie.turn = zombie.walking ? between(town, 1, 3) : between(town, 1, 5);
  }
  if (!zombie.walking) return;
  zombie.x += Math.cos(zombie.angle) * speed * dt;
  zombie.y += Math.sin(zombie.angle) * speed * dt;
}

function stepTo(zombie, x, y, speed, dt) {
  const distance = Math.hypot(x - zombie.x, y - zombie.y);
  if (distance === 0) return;
  const step = Math.min(distance, speed * dt);
  zombie.angle = Math.atan2(y - zombie.y, x - zombie.x);
  zombie.x += ((x - zombie.x) / distance) * step;
  zombie.y += ((y - zombie.y) / distance) * step;
}

// Bodies don't overlap. Someone heavy moves zombies aside more than they
// are moved. Fallen zombies can be stepped over.
function keepApart(town, map) {
  const { player, zombies } = town;
  const who = SURVIVORS[player.survivor];
  const standing = zombies.filter((z) => z.state !== 'down');
  for (let i = 0; i < standing.length; i++) {
    for (let j = i + 1; j < standing.length; j++) part(standing[i], standing[j], ZOMBIE.radius * 2, 0.5);
    part(player, standing[i], who.radius + ZOMBIE.radius, player.grab ? 1 : who.weight);
  }
  for (const zombie of standing) pushOut(zombie, ZOMBIE.radius, false, map);
  pushOut(player, who.radius, who.climbs && !player.turned, map);
}

function part(a, b, apart, shareB) {
  const dx = b.x - a.x;
  const dy = b.y - a.y;
  if (dx >= apart || dx <= -apart || dy >= apart || dy <= -apart) return; // nearly always
  const distance = Math.hypot(dx, dy);
  if (distance >= apart || distance === 0) return;
  const overlap = (apart - distance) / distance;
  a.x -= dx * overlap * (1 - shareB);
  a.y -= dy * overlap * (1 - shareB);
  b.x += dx * overlap * shareB;
  b.y += dy * overlap * shareB;
}
