// Zombies: hunched, grey and ragged. Only the ones in a clear line from the
// player are drawn. The rest are heard (see effects.js).
import { SURVIVORS } from './config.js';
import { PEOPLE, drawBody } from './draw-body.js';
import { drawPart } from './draw-items.js';
import { shadowUnder } from './draw-people.js';
import { rgb } from './pen.js';
import { inSight } from './sight.js';

const SKIN = '#8fa388';
const CLOTHES = [
  { coat: '#5c6b57', sleeve: '#4d5a49', legs: '#33363d' },
  { coat: '#5f5a72', sleeve: '#504c61', legs: '#2f2f36' },
  { coat: '#7a6553', sleeve: '#675545', legs: '#34373f' },
  { coat: '#4c6374', sleeve: '#405463', legs: '#3a3430' },
  { coat: '#6e6a5e', sleeve: '#5d594f', legs: '#2c333d' },
];
const dull = (color, share = 0.45) => { // dirt and cold take the color out of clothes
  const [r, g, b] = rgb(color);
  const grey = (r + g + b) / 3;
  return [r, g, b].map((v) => (v + (grey - v) * share) * 0.8);
};

// Those of the town. No two are quite the same size.
const STRANGERS = Array.from({ length: 20 }, (_, i) => ({
  ...CLOTHES[i % CLOTHES.length], wide: 9 + (i % 4) * 0.9, thick: 5.8 + (i % 3) * 0.7, high: 0.93 + ((i * 7) % 10) / 70, arm: 2.6,
  hair: i % 3 ? ['#3b3a36', '#55524a', '#4a3a2e'][i % 3] : null, thin: true,
  body(pen) { // tears and dirt
    pen.ball(4.4, 23 + (i % 5), (i % 7) - 3, 2.6, 5, 3.4, '#252a26', { stuff: 'cloth' });
    pen.ball(-4.6, 29 - (i % 4), 3 - (i % 5), 2.4, 4, 3, '#2b2f2a', { stuff: 'cloth' });
    pen.box((i % 3) - 1, 12.5, 0, 9, 5, 13, CLOTHES[i % CLOTHES.length].sleeve, { stuff: 'cloth', topX: 1.2 });
  } }));
const OLD_SELVES = Object.fromEntries(Object.entries(PEOPLE).map(([id, look]) => [id, { ...look,
  coat: dull(look.coat), sleeve: dull(look.sleeve), legs: dull(look.legs), hair: look.hair && dull(look.hair, 0.3) }]));

export function createZombiePainter(map) {
  const shown = new Map(); // how far each one has faded in, by id
  const poses = new Map(); // where its arms are, and how far it has fallen

  return function drawZombies(pen, mark, town, elapsed) {
    for (const zombie of town.zombies) {
      // A zombie's eyes find the others anywhere.
      const target = town.player.turned || inSight(map, town.player, zombie) ? 1 : 0;
      const now = shown.get(zombie.id) ?? target;
      const share = now + Math.sign(target - now) * Math.min(Math.abs(target - now), elapsed * 6);
      shown.set(zombie.id, share);
      const pose = poses.get(zombie.id) ?? poseOf(zombie);
      poses.set(zombie.id, ease(pose, poseOf(zombie), elapsed));
      if (share === 0) continue;
      pen.shown = share;
      const part = zombie.was && town.parts.find((p) => p.where === 'zombie' && p.by === zombie.id);
      drawZombie(pen, zombie, pose, part?.id);
      shadowUnder(mark, zombie, pose.fallen > 0.5 ? 19 : 13, 0.5 * share);
      pen.shown = 1;
    }
  };
}

// The one the player is steering
export function drawTurned(pen, player, part) {
  const zombie = { ...player, id: 0, was: player.survivor, state: player.shoveWait > 0.6 ? 'lunge' : 'hunt' };
  drawZombie(pen, zombie, poseOf(zombie), part);
}

function poseOf({ state, timer }) {
  // One in a trap pulls this way and that.
  if (state === 'caught') return { reach: 12 + Math.sin(timer * 7) * 5, lean: Math.sin(timer * 11) * 5, fallen: 0 };
  const reach = { lunge: 21, hold: 20, hunt: 16, track: 10, stagger: -4 }[state] ?? 5;
  return { reach, lean: { lunge: 6, hold: 4, hunt: 2.4, stagger: -5 }[state] ?? 0.6, fallen: state === 'down' ? 1 : 0 };
}

// Moves the pose towards another one, so nothing snaps into place.
function ease(pose, goal, elapsed) {
  const share = 1 - Math.exp(-elapsed * 11);
  return Object.fromEntries(Object.entries(pose).map(([key, value]) => [key, value + (goal[key] - value) * share]));
}

function drawZombie(pen, zombie, { reach, lean, fallen }, part) {
  const { id, was } = zombie;
  const look = OLD_SELVES[was] ?? STRANGERS[(id * 7) % STRANGERS.length];
  // A lurch: one leg steps and the other is dragged after it.
  const step = zombie.walked / 7 + id;
  const sway = Math.sin(step);
  const crooked = ((id * 37) % 10) / 10 - 0.5; // no two stand the same way
  const raised = Math.max(0, Math.min(1, (reach - 5) / 11)) * (1 - fallen);

  pen.save();
  pen.move(zombie.x, 0, zombie.y);
  pen.turn(zombie.angle);
  if (fallen > 0.01) { // backwards, onto its back
    pen.move(20 * fallen, 5 * fallen, 0);
    pen.lean(-fallen * 1.52);
  }
  const spread = fallen * 9;
  drawBody(pen, look, {
    skin: SKIN, dead: true, bare: true,
    step, stride: 7 * (1 - fallen), drag: 0.55,
    lean: 0.16 + lean * 0.055 - fallen * 0.2,
    twist: sway * 0.12 + crooked * 0.2,
    tilt: crooked * 0.9 - sway * 0.13, nod: 0.12 - raised * 0.16 + fallen * 0.2,
    arms: [
      [reach + sway * 1.5 + crooked * 3, 16 + raised * 19 + crooked * 4 + fallen * 16, 2 + raised * 4 - spread],
      [reach - 2 - crooked * 4 - sway * 1.5, 14 + raised * 19 - crooked * 5 + fallen * 5, 1 + raised * 3 - spread],
    ],
  });
  if (part) { // on its back
    pen.move(-13, 26, 0);
    pen.lean(Math.PI / 2);
    drawPart(pen, part, 0, 0);
  }
  pen.restore();
}

// Ana feels them where she can't see them.
export function drawSensed(ctx, view, town, map, time) {
  const { player, zombies } = town;
  const range = SURVIVORS[player.survivor].senses;
  if (!range || player.turned) return;
  for (const zombie of zombies) {
    const distance = Math.hypot(zombie.x - player.x, zombie.y - player.y);
    if (distance > range || inSight(map, player, zombie)) continue;
    const strength = (1 - distance / range) * 0.6 + 0.25;
    const beat = 0.75 + 0.25 * Math.sin(time * 4 + zombie.id);
    const { x, y } = view.toScreen(zombie.x, zombie.y, 24);
    ctx.strokeStyle = `rgba(127, 208, 184, ${strength * beat})`;
    ctx.fillStyle = `rgba(127, 208, 184, ${strength * beat * 0.7})`;
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(x, y, 13, 0, Math.PI * 2);
    ctx.stroke();
    ctx.beginPath();
    ctx.arc(x, y, 5, 0, Math.PI * 2);
    ctx.fill();
  }
}
