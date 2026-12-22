// How the town looks once bitten, and through a zombie's eyes.
import { BITE, GUARD, LIGHT, SURVIVORS, TILE } from './config.js';

// Red creeps in from the edges, further as the clock runs down. Nothing
// else in the game is allowed to glow red.
export function drawBite(ctx, player, time) {
  if (!player.bitten || player.turned) return;
  const { width, height } = ctx.canvas;
  const gone = 1 - Math.max(0, player.bitten.left) / BITE.time;
  const beat = Math.max(0, Math.sin(time * (4 + gone * 6))) ** 4;
  const outer = Math.hypot(width, height) / 2;
  const inner = outer * (0.78 - gone * 0.5 - beat * 0.05);
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  const paint = ctx.createRadialGradient(width / 2, height / 2, inner, width / 2, height / 2, outer);
  paint.addColorStop(0, 'rgba(150, 8, 14, 0)');
  paint.addColorStop(1, `rgba(150, 8, 14, ${0.5 + gone * 0.35 + beat * 0.1})`);
  ctx.fillStyle = paint;
  ctx.fillRect(0, 0, width, height);
}

// The town turns grey and clear, the living glow, and the school hurts.
// drawAbove draws what must keep its color.
export function drawZombieView(ctx, view, town, map, time, drawAbove) {
  const { player } = town;
  const { width, height } = ctx.canvas;
  view.apply(ctx);
  ctx.fillStyle = 'rgba(12, 14, 18, 0.3)';
  for (const room of map.interiors) ctx.fillRect(room.x * TILE, room.y * TILE, room.w * TILE, room.h * TILE);

  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.globalCompositeOperation = 'saturation';
  ctx.fillStyle = '#808080';
  ctx.fillRect(0, 0, width, height);
  ctx.globalCompositeOperation = 'multiply';
  ctx.fillStyle = '#8b8f96';
  ctx.fillRect(0, 0, width, height);
  ctx.globalCompositeOperation = 'source-over';

  view.apply(ctx);
  drawAbove();

  // The school's warm light, far too bright
  const school = map.props.find((p) => p.kind === 'school');
  const x = (school.x + school.w / 2) * TILE;
  const y = (school.y + school.h / 2) * TILE;
  const flicker = 0.9 + 0.1 * Math.sin(time * 23) * Math.sin(time * 7);
  ctx.globalCompositeOperation = 'lighter';
  radial(ctx, x, y, 620, `rgba(255, 214, 130, ${0.95 * flicker})`, 'rgba(255, 190, 90, 0)');

  // The living: whoever is still at the school, and the guard
  const home = Object.keys(SURVIVORS).filter((id) => id !== player.survivor && town.survivors[id].status === 'home');
  const beat = 0.75 + 0.25 * Math.sin(time * 5);
  home.forEach((id, i) => living(ctx, x - 200 + (i % 4) * 130, y - 90 + Math.floor(i / 4) * 130, beat));
  living(ctx, map.guard.x, map.guard.y, beat);

  // Coming close, the glare covers everything.
  const near = Math.max(0, 1 - Math.hypot(player.x - x, player.y - y) / LIGHT.glareRange);
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.fillStyle = `rgba(255, 220, 150, ${0.32 * near * flicker})`;
  ctx.fillRect(0, 0, width, height);
  ctx.globalCompositeOperation = 'source-over';
}

// The town goes dark for the moment of turning, then clears.
export function drawWaking(ctx, player, total) {
  if (!(player.turned?.waking > 0)) return;
  const done = 1 - player.turned.waking / total;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.fillStyle = `rgba(4, 5, 8, ${Math.min(1, 2 - done * 2)})`;
  ctx.fillRect(0, 0, ctx.canvas.width, ctx.canvas.height);
}

// Elena stands there whenever she is at the school.
export function drawGuard(ctx, guard, map, elena) {
  ctx.save();
  ctx.translate(map.guard.x, map.guard.y);
  ctx.rotate(guard.angle);
  oval(ctx, 0, 0, 8, 13, elena ? '#2c426e' : '#6a6f5a');
  ctx.fillStyle = '#20242e';
  ctx.fillRect(4, 2, 24, 3);
  oval(ctx, 9, 3, 3.5, 3.5, '#d9b08c');
  oval(ctx, 1, 0, 6.5, 6.5, elena ? '#1f2d50' : '#3e4636');
  if (elena) oval(ctx, 4.6, 0, 1.4, 1.7, '#e3c565');
  ctx.restore();
}

// A thin line shows where the shot will go. It turns solid once it is fixed.
export function drawAim(ctx, guard, map) {
  if (!guard.aiming) return;
  const fixed = guard.timer <= GUARD.steady;
  ctx.save();
  ctx.strokeStyle = fixed ? 'rgba(255, 255, 255, 0.95)' : 'rgba(255, 255, 255, 0.45)';
  ctx.lineWidth = fixed ? 2.5 : 1.5;
  if (!fixed) ctx.setLineDash([8, 8]);
  ctx.beginPath();
  ctx.moveTo(map.guard.x + Math.cos(guard.angle) * 28, map.guard.y + Math.sin(guard.angle) * 28);
  ctx.lineTo(map.guard.x + Math.cos(guard.angle) * GUARD.range * 1.3, map.guard.y + Math.sin(guard.angle) * GUARD.range * 1.3);
  ctx.stroke();
  ctx.restore();
}

function living(ctx, x, y, beat) {
  radial(ctx, x, y, 60, `rgba(255, 150, 60, ${beat})`, 'rgba(255, 120, 40, 0)');
}

function radial(ctx, x, y, radius, from, to) {
  const paint = ctx.createRadialGradient(x, y, 0, x, y, radius);
  paint.addColorStop(0, from);
  paint.addColorStop(1, to);
  ctx.fillStyle = paint;
  ctx.fillRect(x - radius, y - radius, radius * 2, radius * 2);
}

function oval(ctx, x, y, rx, ry, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2);
  ctx.fill();
}
