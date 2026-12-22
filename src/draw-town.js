// Draws the town itself. It never changes, so it is painted once in large
// squares, which are then reused every frame.
import { TILE } from './config.js';
import { GROUND, scatter } from './map.js';

const CHUNK = 12; // tiles per square
const GROUND_COLOR = {
  [GROUND.SNOW]: '#a9bcd4',
  [GROUND.ROAD]: '#56627a',
  [GROUND.PAVING]: '#7e8ba3',
  [GROUND.FLOOR]: '#75685a',
  [GROUND.STAIRS]: '#8a7a66',
};

export function createTownPainter(map) {
  const chunks = new Map();
  let scale = 0;

  return function drawTown(ctx, view) {
    if (scale !== view.scale) {
      chunks.clear();
      scale = view.scale;
    }
    const size = CHUNK * TILE;
    const pixels = Math.round(size * scale);
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.fillStyle = '#05070d';
    ctx.fillRect(0, 0, ctx.canvas.width, ctx.canvas.height);

    const lastX = Math.min(Math.ceil((map.width * TILE) / size) - 1, Math.floor((view.x + view.width) / size));
    const lastY = Math.min(Math.ceil((map.height * TILE) / size) - 1, Math.floor((view.y + view.height) / size));
    for (let cy = Math.max(0, Math.floor(view.y / size)); cy <= lastY; cy++) {
      for (let cx = Math.max(0, Math.floor(view.x / size)); cx <= lastX; cx++) {
        const key = `${cx},${cy}`;
        if (!chunks.has(key)) chunks.set(key, paintChunk(map, cx, cy, scale, pixels));
        ctx.drawImage(chunks.get(key),
          Math.round((cx * size - view.x) * scale), Math.round((cy * size - view.y) * scale));
      }
    }
  };
}

function paintChunk(map, cx, cy, scale, pixels) {
  const canvas = document.createElement('canvas');
  canvas.width = pixels;
  canvas.height = pixels;
  const ctx = canvas.getContext('2d');
  ctx.scale(scale, scale);
  ctx.translate(-cx * CHUNK * TILE, -cy * CHUNK * TILE);

  // One extra tile on each side, for things that stick out over the edge.
  const eachTile = (paint) => {
    for (let y = Math.max(0, cy * CHUNK - 1); y < Math.min(map.height, (cy + 1) * CHUNK + 1); y++) {
      for (let x = Math.max(0, cx * CHUNK - 1); x < Math.min(map.width, (cx + 1) * CHUNK + 1); x++) {
        paint(x, y, y * map.width + x);
      }
    }
  };
  eachTile((x, y, i) => paintGround(ctx, map.ground[i], x, y));
  for (const prop of map.props) paintProp(ctx, prop);
  eachTile((x, y, i) => paintThing(ctx, map.things[i], x, y));
  for (const sign of map.signs) paintSign(ctx, sign);
  return canvas;
}

function paintGround(ctx, type, tx, ty) {
  const x = tx * TILE;
  const y = ty * TILE;
  const r = scatter(tx, ty);
  ctx.fillStyle = GROUND_COLOR[type];
  ctx.fillRect(x, y, TILE, TILE);

  if (type === GROUND.FLOOR) {
    ctx.fillStyle = '#5f5449';
    for (let i = 0; i < 4; i++) ctx.fillRect(x, y + i * 8, TILE, 1);
    ctx.fillRect(x + Math.floor(r * 28), y, 1, 8);
    ctx.fillRect(x + Math.floor(r * 280) % 28, y + 16, 1, 8);
  } else if (type === GROUND.STAIRS) {
    ctx.fillStyle = '#4a4037';
    for (let i = 0; i < 4; i++) ctx.fillRect(x, y + i * 8, TILE, 3);
  } else {
    // Drifts on snow, and patches of snow blown onto streets
    const patch = type === GROUND.SNOW ? 'rgba(196, 211, 230, 0.5)' : 'rgba(169, 188, 212, 0.35)';
    if (r < 0.4) blob(ctx, x + 6 + r * 50, y + 16, 5 + r * 22, 3 + r * 9, patch);
    if (type === GROUND.PAVING) {
      ctx.fillStyle = 'rgba(50, 60, 80, 0.25)';
      ctx.fillRect(x, y, TILE, 1);
      ctx.fillRect(x, y, 1, TILE);
    }
  }
}

function paintThing(ctx, thing, tx, ty) {
  const x = tx * TILE;
  const y = ty * TILE;
  const r = scatter(tx, ty);
  if (thing === 'forest') {
    ctx.fillStyle = '#1d2b35';
    ctx.fillRect(x, y, TILE, TILE);
    blob(ctx, x + 16, y + 16, 15, 15, '#2c414a');
    blob(ctx, x + 11 + r * 8, y + 12, 8, 6, '#8398ac');
  } else if (thing === 'wall') {
    ctx.fillStyle = '#343c4c';
    ctx.fillRect(x, y, TILE, TILE);
    ctx.fillStyle = '#49546a';
    ctx.fillRect(x + 2, y + 2, TILE - 4, TILE - 4);
  } else if (thing === 'window') {
    ctx.fillStyle = '#49546a';
    ctx.fillRect(x, y, TILE, TILE);
    ctx.fillStyle = '#86b4cb';
    ctx.fillRect(x + 7, y + 7, TILE - 14, TILE - 14);
  } else if (thing === 'fence') {
    ctx.fillStyle = 'rgba(40, 50, 68, 0.35)';
    ctx.fillRect(x + 10, y + 12, 16, 12);
    ctx.fillStyle = '#2b3445';
    ctx.fillRect(x + 12, y + 12, 8, 8);
    const across = tx > 8 && tx < 34;
    if (across) ctx.fillRect(x, y + 14, TILE, 4);
    else ctx.fillRect(x + 14, y, 4, TILE);
  } else if (thing === 'gate') {
    ctx.fillStyle = '#6d4f2d';
    ctx.fillRect(x, y + 9, TILE, 14);
    ctx.fillStyle = '#4b351d';
    for (let i = 0; i < 4; i++) ctx.fillRect(x + i * 8, y + 9, 2, 14);
  } else if (thing === 'tree') {
    ctx.strokeStyle = '#39312e';
    ctx.lineCap = 'round';
    for (let i = 0; i < 7; i++) {
      const angle = r * 6 + (i * Math.PI * 2) / 7;
      ctx.lineWidth = 3;
      line(ctx, x + 16, y + 16, x + 16 + Math.cos(angle) * 17, y + 16 + Math.sin(angle) * 17);
    }
    blob(ctx, x + 16, y + 16, 7, 7, '#4d423d');
    blob(ctx, x + 14, y + 14, 4, 3, '#c4d3e6');
  }
}

const PAINT = {
  house(ctx, x, y, w, h) {
    roof(ctx, x, y, w, h, '#48556d', '#8ea2bd');
  },
  school(ctx, x, y, w, h) {
    roof(ctx, x, y, w, h, '#5c4a45', '#9aa9bf');
    ctx.fillStyle = '#ffd98a';
    for (let i = 40; i < w - 40; i += 72) ctx.fillRect(x + i, y + 3, 34, 9);
    for (let i = 50; i < h - 40; i += 90) ctx.fillRect(x + w - 12, y + i, 9, 34);
  },
  bus(ctx, x, y, w, h) {
    ctx.fillStyle = 'rgba(20, 28, 44, 0.4)';
    ctx.fillRect(x + 6, y + 6, w, h);
    box(ctx, x + 6, y, w - 12, h, 12, '#b98a34');
    box(ctx, x + 14, y + 34, w - 28, h - 50, 6, '#cfd9e6');
    box(ctx, x + 12, y + 14, w - 24, 14, 4, '#27313f');
    ctx.fillStyle = '#ffeeb8';
    ctx.fillRect(x + 12, y, 14, 6);
    ctx.fillRect(x + w - 26, y, 14, 6);
  },
  car(ctx, x, y, w, h, prop) {
    const color = ['#5d3a3c', '#3c5163', '#4c5a48'][(prop.x + prop.y) % 3];
    box(ctx, x + 4, y + 6, w - 4, h - 6, 12, 'rgba(20, 28, 44, 0.4)');
    box(ctx, x + 2, y + 4, w - 4, h - 8, 12, color);
    const along = w > h;
    if (along) box(ctx, x + 30, y + 10, w - 62, h - 20, 6, '#232c3a');
    else box(ctx, x + 10, y + 30, w - 20, h - 62, 6, '#232c3a');
    if (along) box(ctx, x + 42, y + 12, w - 86, h - 24, 4, '#b4c4d8');
    else box(ctx, x + 12, y + 42, w - 24, h - 86, 4, '#b4c4d8');
  },
  pump(ctx, x, y, w, h) {
    box(ctx, x + 2, y + 4, w - 4, h - 6, 4, '#3d4657');
    box(ctx, x + 8, y + 8, 20, 14, 2, '#9c4740');
    box(ctx, x + w - 28, y + 8, 20, 14, 2, '#9c4740');
  },
  stall(ctx, x, y, w, h, prop) {
    ctx.fillStyle = 'rgba(20, 28, 44, 0.4)';
    ctx.fillRect(x + 5, y + 6, w, h);
    const color = ['#7b4844', '#47637a', '#5e6f52'][(prop.x + prop.y) % 3];
    for (let i = 0; i < w; i += 16) {
      ctx.fillStyle = (i / 16) % 2 ? '#aebacb' : color;
      ctx.fillRect(x + i, y, 16, h);
    }
    ctx.fillStyle = 'rgba(20, 28, 44, 0.25)';
    ctx.fillRect(x, y + h / 2, w, h / 2);
  },
  shelf(ctx, x, y, w, h) {
    box(ctx, x + 2, y + 2, w - 4, h - 4, 2, '#4d3c2c');
    for (let i = 0; i < Math.max(w, h) / 16 - 1; i++) {
      const color = ['#8d6a4a', '#76808f', '#7a5550'][i % 3];
      if (w > h) box(ctx, x + 6 + i * 16, y + 8, 10, 15, 1, color);
      else box(ctx, x + 8, y + 6 + i * 16, 15, 10, 1, color);
    }
  },
  bed(ctx, x, y, w, h) {
    box(ctx, x + 4, y + 4, w - 8, h - 8, 4, '#4d3c2c');
    box(ctx, x + 7, y + 30, w - 14, h - 38, 3, '#5f6f86');
    box(ctx, x + 12, y + 8, w - 24, 18, 5, '#b9c2cf');
  },
};

function paintProp(ctx, prop) {
  PAINT[prop.kind](ctx, prop.x * TILE, prop.y * TILE, prop.w * TILE, prop.h * TILE, prop);
}

function paintSign(ctx, sign) {
  const x = sign.x * TILE;
  const y = sign.y * TILE;
  ctx.font = '600 13px "Segoe UI", system-ui, sans-serif';
  ctx.textBaseline = 'middle';
  sign.lines.forEach((text, i) => {
    const width = ctx.measureText(text).width + 14;
    box(ctx, x - width / 2, y + i * 21, width, 18, 3, '#5b452c');
    ctx.fillStyle = '#f0e6cf';
    ctx.fillText(text, x - width / 2 + 7, y + i * 21 + 9.5);
  });
}

function roof(ctx, x, y, w, h, wall, snow) {
  ctx.fillStyle = wall;
  ctx.fillRect(x, y, w, h);
  ctx.fillStyle = snow;
  ctx.fillRect(x + 14, y + 14, w - 28, h - 28);
  ctx.fillStyle = 'rgba(40, 55, 80, 0.25)';
  if (w > h) ctx.fillRect(x + 14, y + h / 2, w - 28, h / 2 - 14);
  else ctx.fillRect(x + w / 2, y + 14, w / 2 - 14, h - 28);
  box(ctx, x + w * 0.7, y + h * 0.25, 28, 28, 2, '#3a4356');
  box(ctx, x + w * 0.7 + 7, y + h * 0.25 + 7, 14, 14, 2, '#1c222e');
}

function box(ctx, x, y, w, h, radius, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.roundRect(x, y, w, h, radius);
  ctx.fill();
}

function blob(ctx, x, y, rx, ry, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2);
  ctx.fill();
}

function line(ctx, x0, y0, x1, y1) {
  ctx.beginPath();
  ctx.moveTo(x0, y0);
  ctx.lineTo(x1, y1);
  ctx.stroke();
}
