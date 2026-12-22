// Covers the town in darkness, then cuts light out of it.
// Cold blue is moonlight, warm yellow is safety.
import { LIGHT, TILE } from './config.js';
import { visibleShape } from './sight.js';

const DETAIL = 0.5; // darkness is soft, so half resolution is enough

export function createLightPainter(map) {
  const dark = document.createElement('canvas');
  const dctx = dark.getContext('2d');
  const lamps = findLamps(map);

  return function drawLight(ctx, view, player, dawn) {
    const width = Math.ceil(ctx.canvas.width * DETAIL);
    const height = Math.ceil(ctx.canvas.height * DETAIL);
    if (dark.width !== width || dark.height !== height) {
      dark.width = width;
      dark.height = height;
    }

    const outdoors = LIGHT.outdoorDark + (LIGHT.dawnDark - LIGHT.outdoorDark) * dawn;
    const { x, y, angle } = player;
    const range = LIGHT.flashlightRange;
    const half = LIGHT.flashlightHalfAngle;
    const near = visibleShape(map, x, y, 0, Math.PI * 2, LIGHT.nearRange, 240);
    const beam = visibleShape(map, x, y, angle - half, angle + half, range, 260);
    const core = visibleShape(map, x, y, angle - half * 0.72, angle + half * 0.72, range, 200);

    dctx.setTransform(1, 0, 0, 1, 0, 0);
    dctx.globalCompositeOperation = 'source-over';
    dctx.clearRect(0, 0, width, height);
    dctx.fillStyle = `rgba(7, 14, 36, ${outdoors})`;
    dctx.fillRect(0, 0, width, height);
    view.apply(dctx, DETAIL);
    // Two layers of darkness indoors add up to indoorDark.
    const extra = 1 - (1 - LIGHT.indoorDark) / (1 - outdoors);
    dctx.fillStyle = `rgba(3, 5, 12, ${extra})`;
    for (const room of map.interiors) {
      dctx.fillRect(room.x * TILE, room.y * TILE, room.w * TILE, room.h * TILE);
    }

    dctx.globalCompositeOperation = 'destination-out';
    for (const lamp of lamps) glow(dctx, lamp, '255, 255, 255', lamp.points ? 0.4 : 0.7);
    shape(dctx, near, x, y, fade(dctx, x, y, LIGHT.nearRange, '255, 255, 255', 0.6));
    shape(dctx, beam, x, y, fade(dctx, x, y, range, '255, 255, 255', 0.55));
    shape(dctx, core, x, y, fade(dctx, x, y, range, '255, 255, 255', 0.8));

    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.drawImage(dark, 0, 0, ctx.canvas.width, ctx.canvas.height);

    ctx.save();
    view.apply(ctx);
    ctx.globalCompositeOperation = 'lighter';
    for (const lamp of lamps) glow(ctx, lamp, '255, 160, 45', lamp.points ? 0.16 : 0.24);
    shape(ctx, beam, x, y, fade(ctx, x, y, range, '255, 165, 50', 0.14));
    shape(ctx, core, x, y, fade(ctx, x, y, range, '255, 165, 50', 0.16));
    ctx.restore();
  };
}

function findLamps(map) {
  const lamps = [];
  const school = map.props.find((p) => p.kind === 'school');
  const bus = map.props.find((p) => p.kind === 'bus');
  for (let i = 1.5; i < school.w; i += 3.5) {
    lamps.push({ x: (school.x + i) * TILE, y: school.y * TILE, radius: 150 });
  }
  for (let i = 2; i < school.h; i += 3.5) {
    lamps.push({ x: (school.x + school.w) * TILE, y: (school.y + i) * TILE, radius: 130 });
  }
  // Headlights shine out through the fence, so the way home can be seen.
  for (const side of [0.6, bus.w - 0.6]) {
    const x = (bus.x + side) * TILE;
    const y = bus.y * TILE;
    const points = visibleShape(map, x, y, -Math.PI / 2 - 0.3, -Math.PI / 2 + 0.3, 520, 60);
    lamps.push({ x, y, radius: 520, points });
  }
  return lamps;
}

function glow(ctx, lamp, color, strength) {
  const paint = fade(ctx, lamp.x, lamp.y, lamp.radius, color, strength);
  if (lamp.points) {
    shape(ctx, lamp.points, lamp.x, lamp.y, paint);
    return;
  }
  ctx.fillStyle = paint;
  ctx.fillRect(lamp.x - lamp.radius, lamp.y - lamp.radius, lamp.radius * 2, lamp.radius * 2);
}

function fade(ctx, x, y, radius, color, strength) {
  const paint = ctx.createRadialGradient(x, y, 0, x, y, radius);
  paint.addColorStop(0, `rgba(${color}, ${strength})`);
  paint.addColorStop(0.55, `rgba(${color}, ${strength * 0.7})`);
  paint.addColorStop(1, `rgba(${color}, 0)`);
  return paint;
}

function shape(ctx, points, x, y, paint) {
  ctx.fillStyle = paint;
  ctx.beginPath();
  ctx.moveTo(x, y);
  for (const point of points) ctx.lineTo(point.x, point.y);
  ctx.closePath();
  ctx.fill();
}
