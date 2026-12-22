// Covers the town in darkness, then cuts light out of it.
// Cold blue is moonlight, warm yellow is safety.
import { FINDS, LIGHT, TILE } from './config.js';
import { createLampLight } from './draw-lamps.js';
import { castRay, visibleShape } from './sight.js';
import { sky } from './sky.js';

const DETAIL = 0.5; // darkness is soft, so half resolution is enough
const LAYERS = 14; // the beam is drawn this many times, a little apart, for soft edges

// The bulb is never perfectly steady.
const flicker = (time) => 0.97 + 0.03 * Math.sin(time * 11) * Math.sin(time * 4.3) * Math.sin(time * 1.7);

// Beams from slightly different points and widths. Where they all overlap it
// is bright, and at the edges of the cone and of shadows it fades.
function beamLayers(map, { x, y, angle }, range) {
  return Array.from({ length: LAYERS }, (_, i) => {
    const k = i / (LAYERS - 1);
    const aside = (k * 2 - 1) * 5 * (i % 2 ? 1 : -1);
    const from = { x: x - Math.sin(angle) * aside, y: y + Math.cos(angle) * aside };
    const half = LIGHT.flashlightHalfAngle * (0.62 + 0.42 * k);
    return { ...from, points: visibleShape(map, from.x, from.y, angle - half, angle + half, range, 90) };
  });
}

export function createLightPainter(map) {
  const dark = document.createElement('canvas');
  const dctx = dark.getContext('2d');
  const lamps = findLamps(map);
  const street = createLampLight(map);

  return function drawLight(ctx, view, player, dawn, time, flares, tonight) {
    const width = Math.ceil(ctx.canvas.width * DETAIL);
    const height = Math.ceil(ctx.canvas.height * DETAIL);
    if (dark.width !== width || dark.height !== height) {
      dark.width = width;
      dark.height = height;
    }

    const night = LIGHT.outdoorDark + tonight.dark;
    const outdoors = night + (LIGHT.dawnDark - night) * dawn;
    const { x, y, angle } = player;
    const power = flicker(time);
    const range = LIGHT.flashlightRange * tonight.light;
    const near = visibleShape(map, x, y, 0, Math.PI * 2, LIGHT.nearRange, 240);
    const beams = player.light ? beamLayers(map, player, range) : [];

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
    street(time, (lamp, power) => glow(dctx, lamp, '255, 255, 255', 0.5 * power));
    const burning = flares.map((f) => ({ x: f.x, y: f.y, radius: FINDS.flareLight,
      points: visibleShape(map, f.x, f.y, 0, Math.PI * 2, FINDS.flareLight, 120), power: Math.min(1, f.left) * (0.9 + 0.1 * Math.sin(time * 23)) }));
    for (const flare of burning) glow(dctx, flare, '255, 255, 255', 0.85 * flare.power);
    shape(dctx, near, x, y, fade(dctx, x, y, LIGHT.nearRange, '255, 255, 255', 0.6));
    for (const beam of beams) shape(dctx, beam.points, beam.x, beam.y, fade(dctx, x, y, range, '255, 255, 255', 0.155 * power));

    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.drawImage(dark, 0, 0, ctx.canvas.width, ctx.canvas.height);

    ctx.save();
    view.apply(ctx);
    ctx.globalCompositeOperation = 'lighter';
    for (const lamp of lamps) glow(ctx, lamp, '255, 160, 45', lamp.points ? 0.16 : 0.24);
    street(time, (lamp, power) => {
      glow(ctx, lamp, '110, 165, 255', 0.13 * power);
      glow(ctx, { x: lamp.x, y: lamp.y, radius: 26 }, '190, 220, 255', 0.6 * power);
    });
    for (const flare of burning) glow(ctx, flare, '150, 235, 215', 0.22 * flare.power);
    // Fewer, stronger layers: very faint ones lose their color to rounding.
    for (const beam of beams.filter((_, i) => i % 3 === 1)) {
      shape(ctx, beam.points, beam.x, beam.y, fade(ctx, x, y, range, '255, 165, 50', 0.064 * power));
    }
    // The glare of the lens itself
    if (player.light) glow(ctx, { x: x + Math.cos(angle) * 20, y: y + Math.sin(angle) * 20, radius: 34 }, '255, 214, 140', 0.4 * power);
    ctx.restore();
  };
}

// Long shadows behind whatever stands in the flashlight beam
export function drawShadows(ctx, map, town) {
  const { player, zombies } = town;
  const reach = LIGHT.flashlightRange * sky(town).light;
  const bodies = zombies.filter((z) => z.state !== 'down').map(({ x, y }) => ({ x, y, size: 10 }));
  const tx = Math.floor(player.x / TILE);
  const ty = Math.floor(player.y / TILE);
  const tiles = Math.ceil(reach / TILE);
  for (let y = Math.max(0, ty - tiles); y <= Math.min(map.height - 1, ty + tiles); y++) {
    for (let x = Math.max(0, tx - tiles); x <= Math.min(map.width - 1, tx + tiles); x++) {
      if (map.things[y * map.width + x] === 'tree') bodies.push({ x: (x + 0.5) * TILE, y: (y + 0.5) * TILE, size: 7 });
    }
  }
  for (const { x, y, size } of bodies) {
    const distance = Math.hypot(x - player.x, y - player.y);
    if (distance > reach || distance < 12) continue;
    const angle = Math.atan2(y - player.y, x - player.x);
    const aside = Math.atan2(Math.sin(angle - player.angle), Math.cos(angle - player.angle));
    if (Math.abs(aside) > LIGHT.flashlightHalfAngle) continue;
    const end = castRay(map, player.x, player.y, angle, Math.min(reach, distance + 60 + distance * 0.5));
    if (end <= distance) continue;
    const far = size * (end / distance) * 0.95;
    const [dx, dy] = [Math.cos(angle), Math.sin(angle)];
    const tip = { x: player.x + dx * end, y: player.y + dy * end };
    const paint = ctx.createLinearGradient(x, y, tip.x, tip.y);
    paint.addColorStop(0, `rgba(6, 9, 20, ${0.6 * (1 - distance / reach) + 0.1})`);
    paint.addColorStop(1, 'rgba(6, 9, 20, 0)');
    ctx.fillStyle = paint;
    ctx.beginPath();
    ctx.moveTo(x - dy * size, y + dx * size);
    ctx.lineTo(tip.x - dy * far, tip.y + dx * far);
    ctx.lineTo(tip.x + dy * far, tip.y - dx * far);
    ctx.lineTo(x + dy * size, y - dx * size);
    ctx.fill();
  }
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
