// Survivors seen from above. Each has a shape you can recognize.
export function drawSurvivor(ctx, player) {
  const stride = player.moving ? Math.sin(player.walked / 9) : 0;
  ctx.save();
  ctx.translate(player.x, player.y);
  ellipse(ctx, 3, 4, 15, 13, 'rgba(10, 16, 30, 0.4)');
  ctx.rotate(player.angle); // the figure faces right before turning
  LOOK[player.survivor](ctx, stride);
  ctx.restore();
}

const LOOK = {
  boris(ctx, stride) {
    feet(ctx, stride, 7, 5);
    ellipse(ctx, 0, 0, 10, 18, '#7d3f38'); // very wide shoulders
    ellipse(ctx, 5, 0, 6, 11, '#d9d3c7'); // butcher's apron
    hands(ctx, stride, 11, 14, 4.5);
    head(ctx, 7.5, '#3b2a22');
  },
  dani(ctx, stride) {
    feet(ctx, stride, 5, 4);
    ellipse(ctx, 0, 0, 7.5, 12, '#2f7d83');
    ctx.fillStyle = '#d58a32'; // courier bag across the back
    ctx.beginPath();
    ctx.roundRect(-15, -8, 11, 16, 3);
    ctx.fill();
    ctx.strokeStyle = '#a5651d';
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    ctx.moveTo(-5, -8);
    ctx.lineTo(5, 7);
    ctx.stroke();
    hands(ctx, stride, 9, 9, 3.2);
    head(ctx, 6, '#1f1b1a');
  },
  teo(ctx, stride) {
    feet(ctx, stride, 4, 3.4);
    ellipse(ctx, 0, 0, 6, 9, '#4d4a68');
    hands(ctx, stride, 7, 7, 2.6);
    ellipse(ctx, -1.5, 0, 7, 6.5, '#393652'); // hood
    ellipse(ctx, 2.5, 0, 3, 4, '#d9b08c');
  },
};

function feet(ctx, stride, apart, size) {
  ellipse(ctx, stride * 8, -apart, size, size * 0.7, '#1c1f29');
  ellipse(ctx, -stride * 8, apart, size, size * 0.7, '#1c1f29');
}

function hands(ctx, stride, x, apart, size) {
  ellipse(ctx, x - 3 - stride * 3, -apart, size, size, '#d9b08c');
  ellipse(ctx, x, apart * 0.55, size, size, '#d9b08c');
  ctx.fillStyle = '#20242e'; // flashlight
  ctx.fillRect(x, apart * 0.55 - 2, 9, 4);
  ctx.fillStyle = '#fff1c4';
  ctx.fillRect(x + 9, apart * 0.55 - 2.5, 2, 5);
}

function head(ctx, size, hair) {
  ellipse(ctx, 1.5, 0, size, size, '#d9b08c');
  ellipse(ctx, -1, 0, size, size, hair);
}

function ellipse(ctx, x, y, rx, ry, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2);
  ctx.fill();
}
