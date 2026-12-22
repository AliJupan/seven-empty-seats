// Text and meters on top of the game.
import { MOVE, SURVIVORS, TILE } from './config.js';
import { placeAt } from './map.js';
import { footstepRange } from './noise.js';

const $ = (id) => document.getElementById(id);
const LOUDEST = MOVE.run.noise * Math.max(...Object.values(SURVIVORS).map((s) => s.noise));

export function updateUI(town, map, { paused, debug, fps }) {
  const { player } = town;
  const who = SURVIVORS[player.survivor];
  const range = footstepRange(player);

  setText($('name'), `${who.name}, ${who.job}`);
  setText($('place'), placeAt(map, player.x, player.y)?.name ?? 'Streets');
  setText($('noise-word'), range === 0 ? 'Silent' : range < 60 ? 'Quiet' : range < 200 ? 'Heard nearby' : 'Loud');
  $('noise-bar').firstElementChild.style.width = `${(range / LOUDEST) * 100}%`;
  $('pause').hidden = !paused;
  $('debug').hidden = !debug;
  if (debug) {
    setText($('debug'), [
      `fps      ${fps.toFixed(0)}`,
      `tile     ${Math.floor(player.x / TILE)}, ${Math.floor(player.y / TILE)}`,
      `mode     ${player.moving ? player.mode : 'still'}`,
      `noise    ${range.toFixed(0)} px`,
      `zombies  none yet (step 2)`,
      `timers   none yet (step 3)`,
      `seed     ${town.seed}`,
    ].join('\n'));
  }
}

export function drawDebug(ctx, view, town, map) {
  const { player } = town;
  view.apply(ctx);
  ctx.lineWidth = 1.5;
  ctx.fillStyle = '#ffd24a';
  for (const place of map.places) {
    for (const [x, y] of place.spots) ctx.fillRect(x * TILE + 11, y * TILE + 11, 10, 10);
  }
  const range = footstepRange(player);
  if (range > 0) {
    ctx.strokeStyle = '#ff9d5c';
    ctx.beginPath();
    ctx.arc(player.x, player.y, range, 0, Math.PI * 2);
    ctx.stroke();
  }
  ctx.strokeStyle = '#6ef0a8';
  ctx.beginPath();
  ctx.arc(player.x, player.y, SURVIVORS[player.survivor].radius, 0, Math.PI * 2);
  ctx.stroke();
}

function setText(element, text) {
  if (element.textContent !== text) element.textContent = text;
}
