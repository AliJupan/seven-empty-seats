// How the town looks once bitten, and through a zombie's eyes.
import { BITE, GUARD, LIGHT, SURVIVORS, TILE } from './config.js';
import { PEOPLE, drawBody } from './draw-body.js';
import { shadowUnder } from './draw-people.js';

// Red creeps in from the edges, further as the clock runs down. Nothing
// else in the game is allowed to glow red.
export function drawBite(ctx, { width, height }, player, time) {
  if (!player.bitten || player.turned) return;
  const gone = 1 - Math.max(0, player.bitten.left) / BITE.time;
  const beat = Math.max(0, Math.sin(time * (4 + gone * 6))) ** 4;
  const outer = Math.hypot(width, height) / 2;
  const inner = outer * (0.78 - gone * 0.5 - beat * 0.05);
  const paint = ctx.createRadialGradient(width / 2, height / 2, inner, width / 2, height / 2, outer);
  paint.addColorStop(0, 'rgba(150, 8, 14, 0)');
  paint.addColorStop(1, `rgba(150, 8, 14, ${0.5 + gone * 0.35 + beat * 0.1})`);
  ctx.fillStyle = paint;
  ctx.fillRect(0, 0, width, height);
}

// The living glow through walls, and the light of the school hurts. Returns
// how much of the picture the glare covers, from 0 to 1.
export function drawZombieView(over, town, map, time) {
  const { player } = town;
  const school = map.props.find((p) => p.kind === 'school');
  const x = (school.x + school.w / 2) * TILE;
  const y = (school.y + school.h / 2) * TILE;
  const flicker = 0.9 + 0.1 * Math.sin(time * 23) * Math.sin(time * 7);
  over.add(x, 60, y, 640, [0.85 * flicker, 0.6 * flicker, 0.24 * flicker]);

  // The living: whoever is still at the school, and the guard
  const home = Object.keys(SURVIVORS).filter((id) => id !== player.survivor && town.survivors[id].status === 'home');
  const beat = 0.75 + 0.25 * Math.sin(time * 5);
  home.forEach((id, i) => living(over, x - 200 + (i % 4) * 130, y - 90 + Math.floor(i / 4) * 130, beat));
  living(over, map.guard.x, map.guard.y, beat);

  // Coming close, the glare covers everything.
  const near = Math.max(0, 1 - Math.hypot(player.x - x, player.y - y) / LIGHT.glareRange);
  return 0.32 * near * flicker;
}

function living(over, x, y, beat) {
  over.add(x, 28, y, 62, [1.1 * beat, 0.42 * beat, 0.1 * beat]);
  over.add(x, 26, y, 24, [0.9 * beat, 0.55 * beat, 0.2 * beat]);
}

// The town goes dark for the moment of turning, then clears.
export function drawWaking(ctx, { width, height }, player, total) {
  if (!(player.turned?.waking > 0)) return;
  const done = 1 - player.turned.waking / total;
  ctx.fillStyle = `rgba(4, 5, 8, ${Math.min(1, 2 - done * 2)})`;
  ctx.fillRect(0, 0, width, height);
}

const GUARD_LOOK = { wide: 10.6, thick: 6.8, high: 1, arm: 2.9, coat: '#7c8266', sleeve: '#6a6f5a', legs: '#3c4038', hair: null,
  head(pen) { // a woollen hat
    pen.barrel(-0.4, 1.6, 0, 6.8, 5, 6.8, '#4d5743', { stuff: 'cloth', topX: 0.8, topZ: 0.8 });
    pen.barrel(-0.4, 1.2, 0, 7.2, 2.2, 7.2, '#3e4636', { stuff: 'cloth' });
  } };

// Elena stands there whenever she is at the school.
export function drawGuard(pen, mark, guard, map, elena) {
  const { x, y } = map.guard;
  shadowUnder(mark, map.guard);
  pen.save();
  pen.move(x, 0, y);
  pen.turn(guard.angle);
  drawBody(pen, elena ? PEOPLE.elena : GUARD_LOOK, { lean: 0.06, twist: 0.5,
    arms: [[15, 33, 9], [6, 30, 4]],
    holds: [null, (own) => {
      own.turn(-0.5);
      own.box(8, -2, -2, 30, 3, 2.2, '#20242e', { stuff: 'metal' });
      own.box(-4, -4, -2, 12, 5, 2.6, '#5e4229', { stuff: 'wood' });
      own.box(5, 1.4, -2, 7, 2, 2, '#0e1118', { stuff: 'metal' });
    }] });
  pen.restore();
}

// A thin line shows where the shot will go. It turns solid once it is fixed.
export function drawAim(ctx, view, guard, map) {
  if (!guard.aiming) return;
  const fixed = guard.timer <= GUARD.steady;
  const at = (far) => view.toScreen(map.guard.x + Math.cos(guard.angle) * far, map.guard.y + Math.sin(guard.angle) * far, 28);
  const [from, to] = [at(28), at(GUARD.range * 1.3)];
  ctx.save();
  ctx.strokeStyle = fixed ? 'rgba(255, 255, 255, 0.95)' : 'rgba(255, 255, 255, 0.45)';
  ctx.lineWidth = fixed ? 2.5 : 1.5;
  if (!fixed) ctx.setLineDash([8, 8]);
  ctx.beginPath();
  ctx.moveTo(from.x, from.y);
  ctx.lineTo(to.x, to.y);
  ctx.stroke();
  ctx.restore();
}
