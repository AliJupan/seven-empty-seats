// Footprints in the snow: boots for the living, and long scrapes for those
// who drag their feet.
import { sky } from './sky.js';

const WIDTHS = { boris: 1.3, viktor: 1.15, teo: 0.85, mira: 0.95 };

export function drawTracks(ctx, view, town) {
  const { tracks } = sky(town);
  town.prints.forEach(({ x, y, angle, at, deep, who }, i) => {
    if (x < view.x - 40 || y < view.y - 40 || x > view.x + view.width + 40 || y > view.y + view.height + 40) return;
    const age = at === null ? 0.25 : (town.time - at) / tracks;
    const alpha = Math.max(0, 1 - age) * (deep ? 0.62 : 0.28);
    if (alpha < 0.02) return;
    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(angle);
    const size = WIDTHS[who] ?? 1;
    ctx.scale(size, size);
    if (who) {
      scrape(ctx, -15, -5, 25, alpha);
      scrape(ctx, -3, 5, 13, alpha);
    } else {
      const side = i % 2 ? 4.5 : -4.5;
      ctx.fillStyle = `rgba(22, 34, 62, ${alpha})`;
      ctx.beginPath();
      ctx.ellipse(2, side, 4.4, 2.6, 0, 0, Math.PI * 2);
      ctx.ellipse(-4, side, 2.4, 2.1, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = `rgba(232, 240, 252, ${alpha * 0.4})`; // the far edge catches light
      ctx.fillRect(-4, side + 2.4, 9, 1);
    }
    ctx.restore();
  });
}

function scrape(ctx, x, y, length, alpha) {
  const paint = ctx.createLinearGradient(x, 0, x + length, 0);
  paint.addColorStop(0, 'rgba(22, 34, 62, 0)');
  paint.addColorStop(1, `rgba(22, 34, 62, ${alpha})`);
  ctx.fillStyle = paint;
  ctx.beginPath();
  ctx.roundRect(x, y - 2.4, length, 4.8, 2.4);
  ctx.fill();
}
