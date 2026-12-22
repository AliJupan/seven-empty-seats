// Small drawing pieces shared by everyone who walks around in the town.
export function oval(ctx, x, y, rx, ry, color, turn = 0) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.ellipse(x, y, rx, ry, turn, 0, Math.PI * 2);
  ctx.fill();
}

// A rounded body part: a dark rim, its color, and light on top of it.
export function solid(ctx, x, y, rx, ry, color, turn = 0) {
  oval(ctx, x, y, rx + 1, ry + 1, 'rgba(8, 11, 20, 0.75)', turn);
  oval(ctx, x, y, rx, ry, color, turn);
  oval(ctx, x + rx * 0.12, y - ry * 0.12, rx * 0.68, ry * 0.68, 'rgba(255, 255, 255, 0.09)', turn);
  oval(ctx, x + rx * 0.2, y - ry * 0.2, rx * 0.36, ry * 0.36, 'rgba(255, 255, 255, 0.1)', turn);
}

function path(ctx, points, width, color) {
  ctx.strokeStyle = color;
  ctx.lineWidth = width;
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';
  ctx.beginPath();
  points.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
  ctx.stroke();
}

// A bent arm or leg, from joint to joint.
export function limb(ctx, points, width, color) {
  path(ctx, points, width + 2, 'rgba(8, 11, 20, 0.75)');
  path(ctx, points, width, color);
}

export function line(ctx, points, width, color) {
  path(ctx, points, width, color);
}

export function box(ctx, x, y, w, h, radius, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.roundRect(x, y, w, h, radius);
  ctx.fill();
}

// The soft dark patch under someone
export function ground(ctx, radius) {
  oval(ctx, 3, 4, radius + 3, radius + 1, 'rgba(10, 16, 30, 0.2)');
  oval(ctx, 2, 3, radius, radius - 2, 'rgba(10, 16, 30, 0.3)');
}
