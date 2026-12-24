// Sounds made visible. Until the game has audio this is how you hear danger
// you can't see, so it is drawn on top of the darkness.
import { HEARING, OLD_SELF } from './config.js';
import { inSight } from './draw-zombies.js';

const EDGE = 26; // sounds off screen are shown this far inside its edge

export function createEffects(map) {
  let marks = [];
  const nextShuffle = new Map();
  let shake = 0;

  const add = (mark) => marks.push({ age: 0, ...mark });

  function update(town, events, dt) {
    const { player } = town;
    const near = (x, y, range) => Math.hypot(x - player.x, y - player.y) < range;

    for (const event of events) {
      if (event.type === 'alert' && near(event.x, event.y, HEARING.alert)) {
        add({ kind: 'alert', x: event.x, y: event.y, life: 1.1 });
      } else if (event.type === 'stir') {
        add({ kind: 'stir', x: event.x, y: event.y, life: 0.8 });
      } else if (event.type === 'lunge') {
        add({ kind: 'lunge', x: event.x, y: event.y, life: 0.45 });
      } else if (event.type === 'noise' && ['smash', 'bash', 'snap', 'shove', 'swing', 'gun', 'glass', 'throw', 'flare', 'engine', 'call', 'bell', 'alarm', 'machine'].includes(event.source)) {
        add({ kind: 'ring', x: event.x, y: event.y, life: 0.7, range: event.range });
        if (event.source === 'smash') shake = 0.2;
      } else if (event.type === 'grab' || event.type === 'gate-broken') shake = 0.25;
      else if (event.type === 'shot') {
        add({ kind: 'shot', ...event, life: 0.18 });
        if (event.hit) shake = 0.35;
      }
    }

    for (const zombie of town.zombies) {
      const wait = (nextShuffle.get(zombie.id) ?? (zombie.id % 7) / 4) - dt;
      nextShuffle.set(zombie.id, wait);
      if (wait > 0) continue;
      const busy = ['hunt', 'look', 'track', 'caught'].includes(zombie.state);
      nextShuffle.set(zombie.id, busy ? 0.6 : 1.8);
      if (OLD_SELF[zombie.was]?.silent) continue; // Teo still makes no sound
      if (player.turned || zombie.state === 'down' || !near(zombie.x, zombie.y, HEARING.shuffle)) continue;
      if (!inSight(map, player, zombie)) add({ kind: 'shuffle', x: zombie.x, y: zombie.y, life: 0.9 });
    }

    for (const mark of marks) mark.age += dt;
    marks = marks.filter((mark) => mark.age < mark.life);
    shake = Math.max(0, shake - dt);
  }

  function draw(ctx, view) {
    view.apply(ctx);
    for (const mark of marks) {
      const done = mark.age / mark.life;
      const x = Math.max(view.x + EDGE, Math.min(mark.x, view.x + view.width - EDGE));
      const y = Math.max(view.y + EDGE, Math.min(mark.y, view.y + view.height - EDGE));
      ctx.lineWidth = 2;
      if (mark.kind === 'ring') {
        ctx.strokeStyle = `rgba(205, 216, 234, ${0.35 * (1 - done)})`;
        circle(ctx, mark.x, mark.y, mark.range * Math.sqrt(done));
      } else if (mark.kind === 'shot') {
        ctx.strokeStyle = `rgba(255, 246, 214, ${1 - done})`;
        ctx.lineWidth = 4;
        ctx.beginPath();
        ctx.moveTo(mark.x + Math.cos(mark.angle) * 28, mark.y + Math.sin(mark.angle) * 28);
        ctx.lineTo(mark.x + Math.cos(mark.angle) * mark.reach, mark.y + Math.sin(mark.angle) * mark.reach);
        ctx.stroke();
      } else if (mark.kind === 'shuffle') {
        ctx.strokeStyle = `rgba(190, 205, 225, ${0.5 * (1 - done)})`;
        circle(ctx, x, y, 4 + done * 12);
      } else if (mark.kind === 'stir') { // it has seen the light
        ctx.strokeStyle = `rgba(255, 236, 178, ${0.9 * (1 - done)})`;
        circle(ctx, x, y, 17, -2.2, -0.9);
      } else if (mark.kind === 'lunge') {
        ctx.strokeStyle = `rgba(255, 255, 255, ${0.9 * (1 - done)})`;
        circle(ctx, x, y, 26 - done * 12);
      } else {
        // A groan: three growing arcs
        for (let i = 0; i < 3; i++) {
          ctx.strokeStyle = `rgba(225, 233, 245, ${Math.max(0, 0.9 - done - i * 0.12)})`;
          circle(ctx, x, y, 8 + i * 7 + done * 14, -2.3, -0.8);
        }
      }
    }
  }

  return { update, draw, shakeOffset: () => (shake > 0 ? Math.sin(shake * 90) * shake * 18 : 0) };
}

function circle(ctx, x, y, radius, from = 0, to = Math.PI * 2) {
  ctx.beginPath();
  ctx.arc(x, y, radius, from, to);
  ctx.stroke();
}
