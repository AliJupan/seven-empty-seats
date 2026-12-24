// Walking, sneaking and running, and not walking through things.
import { MOVE, SURVIVORS, THROW, TILE } from './config.js';
import { canPass, thingAt } from './map.js';

const MAX_STEP = 6; // pixels moved between collision checks

export function createPlayer(survivor, { x, y }) {
  return {
    survivor,
    x,
    y,
    angle: -Math.PI / 2,
    mode: 'walk',
    moving: false,
    walked: 0,
    printed: 0, // how far they had walked at their last footprint
    nextStep: 0, // seconds until the next footstep can be heard
    shoveWait: 0,
    safe: 0, // seconds during which nothing can grab them
    grab: null, // { by: [zombie ids], left, shoves }
    work: null, // { job, time, total, hits } while holding E
    bitten: null, // { left } once bitten
    turned: null, // { left, waking } once they are a zombie
    light: true, // the flashlight
    bottles: THROW.atStart,
    hush: 1, // share of their usual noise
    bandages: 0,
    medicine: 0,
    medicated: false, // medicine helps only once
    bullets: SURVIVORS[survivor].bullets ?? 0,
    flares: 0,
    trapDone: false, // the key must be let go before the next trap
    bandaged: false, // a bandage helps only once
    delivered: null, // part handed over at the gate tonight
  };
}

// intent: { dx, dy, angle, run, sneak }, where dx and dy are -1, 0 or 1.
export function updatePlayer(player, intent, dt, map, load = 1) {
  const who = SURVIVORS[player.survivor];
  player.angle = intent.angle;
  player.mode = intent.sneak ? 'sneak' : intent.run ? 'run' : 'walk';

  const length = Math.hypot(intent.dx, intent.dy);
  player.moving = false;
  if (length === 0) return;

  const startX = player.x;
  const startY = player.y;
  const speed = ownSpeed(player, who) * load;
  const climbs = who.climbs && !player.turned;
  const steps = Math.max(1, Math.ceil((speed * dt) / MAX_STEP));
  for (let i = 0; i < steps; i++) {
    const here = thingAt(map, Math.floor(player.x / TILE), Math.floor(player.y / TILE));
    const step = (speed * (here.climbable ? MOVE.windowSpeed : 1) * dt) / steps;
    player.x += (intent.dx / length) * step;
    player.y += (intent.dy / length) * step;
    pushOut(player, who.radius, climbs, map);
  }

  const moved = Math.hypot(player.x - startX, player.y - startY);
  player.moving = moved > speed * dt * 0.05; // pushing against a wall is silent
  player.walked += moved;
}

function ownSpeed(player, who) {
  if (!player.turned) return MOVE[player.mode].speed * who.speed;
  return player.mode === 'run' && who.turned.sprint ? who.turned.sprint : who.turned.speed;
}

// A crowd can press someone just past the edge of a wall. They come back out
// on the closest side that is open.
function squeezeOut(body, radius, climbs, map, tx, ty) {
  const [side] = [
    { dx: -1, dy: 0, deep: body.x - tx * TILE }, { dx: 1, dy: 0, deep: (tx + 1) * TILE - body.x },
    { dx: 0, dy: -1, deep: body.y - ty * TILE }, { dx: 0, dy: 1, deep: (ty + 1) * TILE - body.y },
  ].filter(({ dx, dy }) => canPass(map, tx + dx, ty + dy, climbs)).sort((a, b) => a.deep - b.deep);
  if (!side) return;
  body.x += side.dx * (side.deep + radius);
  body.y += side.dy * (side.deep + radius);
}

// Move a round body out of any solid tile it overlaps. Because it is round,
// it slides along walls and around corners.
export function pushOut(body, radius, climbs, map) {
  for (let pass = 0; pass < 2; pass++) {
    const x0 = Math.floor((body.x - radius) / TILE);
    const x1 = Math.floor((body.x + radius) / TILE);
    const y0 = Math.floor((body.y - radius) / TILE);
    const y1 = Math.floor((body.y + radius) / TILE);
    for (let ty = y0; ty <= y1; ty++) {
      for (let tx = x0; tx <= x1; tx++) {
        if (canPass(map, tx, ty, climbs)) continue;
        const nearX = Math.max(tx * TILE, Math.min(body.x, (tx + 1) * TILE));
        const nearY = Math.max(ty * TILE, Math.min(body.y, (ty + 1) * TILE));
        const gapX = body.x - nearX;
        const gapY = body.y - nearY;
        const gap = Math.hypot(gapX, gapY);
        if (gap === 0) squeezeOut(body, radius, climbs, map, tx, ty);
        if (gap === 0 || gap >= radius) continue;
        body.x = nearX + (gapX / gap) * radius;
        body.y = nearY + (gapY / gap) * radius;
      }
    }
  }
}
