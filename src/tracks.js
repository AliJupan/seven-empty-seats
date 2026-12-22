// Footprints. Off the streets the snow is deep, and a zombie that is looking
// for someone can follow the prints there. On streets they are only faint.
//
// town.prints: { x, y, angle, at, deep, who }
// at: town.time when it was made, or null for one that stays all night
// who: null for the living, or whose old self it was
import { TILE, TRACKS } from './config.js';
import { GROUND } from './map.js';
import { pathField } from './paths.js';
import { sky } from './sky.js';

const groundAt = (map, x, y) => map.ground[Math.floor(y / TILE) * map.width + Math.floor(x / TILE)];
const holds = (ground) => ground === GROUND.SNOW || ground === GROUND.ROAD;

export function layPrints(town, map) {
  const { player, prints } = town;
  // The trails of old selves come first in the list, and stay.
  const oldest = prints.findIndex((p) => p.at !== null);
  if (oldest >= 0 && town.time - prints[oldest].at > sky(town).tracks) prints.splice(oldest, 1);
  if (player.walked - player.printed < TRACKS.every) return;
  player.printed = player.walked;
  const ground = groundAt(map, player.x, player.y);
  if (!holds(ground)) return;
  const last = prints.at(-1);
  prints.push({ x: Math.round(player.x), y: Math.round(player.y), at: town.time, deep: ground === GROUND.SNOW,
    angle: last ? Math.atan2(player.y - last.y, player.x - last.x) : player.angle, who: player.turned ? player.survivor : null });
}

// The newest deep print in reach that was made after `since`
export function freshPrint(town, x, y, since) {
  for (let i = town.prints.length - 1; i >= 0; i--) {
    const print = town.prints[i];
    if (print.at === null || print.at <= since || town.time - print.at > TRACKS.fresh) return null; // the rest are older
    if (!print.deep || print.who) continue;
    if (Math.hypot(print.x - x, print.y - y) < TRACKS.reach) return print;
  }
  return null;
}

// Each old self has dragged itself from the gate to where it is now.
export function layOldTrails(town, map) {
  town.prints = [];
  if (!sky(town).oldTracks) return;
  const ways = pathField(map, Math.floor(map.start.x / TILE), Math.floor(map.start.y / TILE));
  for (const { x, y, was } of town.zombies) {
    if (!was) continue;
    let tile = Math.floor(y / TILE) * map.width + Math.floor(x / TILE);
    for (let steps = 0; steps < TRACKS.trail && ways[tile] > 0 && ways[tile] < Infinity; steps++) {
      const next = [tile + 1, tile - 1, tile + map.width, tile - map.width].reduce((a, b) => (ways[b] < ways[a] ? b : a), tile);
      if (next === tile) break;
      const [tx, ty] = [tile % map.width, Math.floor(tile / map.width)];
      const angle = Math.atan2(ty - Math.floor(next / map.width), tx - (next % map.width)); // facing away from the gate
      if (holds(map.ground[tile])) town.prints.unshift({ x: (tx + 0.5) * TILE, y: (ty + 0.5) * TILE, at: null, deep: true, angle, who: was });
      tile = next;
    }
  }
}
