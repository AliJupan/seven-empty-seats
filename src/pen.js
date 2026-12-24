// A pen that draws in space. Everything solid in the game is made of five
// simple shapes, stretched, tapered and turned: a box, a ball, a tube, a ring
// and a cone. The pen only writes them down as numbers, and draw-scene.js
// hands them to the graphics card. It works like a canvas: save, move, turn,
// restore.
export const SHAPES = ['box', 'ball', 'tube', 'ring', 'cone'];
export const NUMBERS = 20; // for each shape: where it is, its color, and how it looks

// What a surface is made of. The shader knows them by number.
const STUFF = { plain: 0, cloth: 1, skin: 2, wood: 3, brick: 4, snow: 5, tiles: 6, metal: 7, glass: 8, fir: 9, plaster: 10, concrete: 11, light: 12, wire: 13, paint: 14 };
const SNOWY = 32; // added to the number: snow lies on whatever faces the sky
const KEEPS = 64; // it keeps its color in the eyes of a zombie

const colors = new Map();
export function rgb(color) {
  if (Array.isArray(color)) return color;
  let found = colors.get(color);
  if (!found) {
    const n = parseInt(color.slice(1), 16);
    // From the numbers people write to amounts of light
    found = [n >> 16, (n >> 8) & 255, n & 255].map((c) => (c / 255) ** 2.2);
    colors.set(color, found);
  }
  return found;
}

export function createPen() {
  const lists = Object.fromEntries(SHAPES.map((shape) => [shape, []]));
  // The three directions of the paper and where it lies
  let m = [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0];
  let stack = [];
  const pen = { lists, shown: 1, keeps: false, count: 0 };

  pen.clear = () => {
    for (const shape of SHAPES) lists[shape].length = 0;
    m = [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0];
    stack = [];
    pen.shown = 1;
    pen.keeps = false;
    pen.count = 0;
  };
  pen.save = () => stack.push(m.slice());
  pen.restore = () => { m = stack.pop(); };

  pen.move = (x, y, z) => {
    for (let i = 0; i < 3; i++) m[9 + i] += m[i] * x + m[3 + i] * y + m[6 + i] * z;
  };
  pen.scale = (x, y = x, z = x) => {
    for (let i = 0; i < 3; i++) {
      m[i] *= x;
      m[3 + i] *= y;
      m[6 + i] *= z;
    }
  };
  const spin = (a, b, angle) => {
    const [c, s] = [Math.cos(angle), Math.sin(angle)];
    for (let i = 0; i < 3; i++) {
      const [p, q] = [m[a + i], m[b + i]];
      m[a + i] = p * c + q * s;
      m[b + i] = q * c - p * s;
    }
  };
  pen.turn = (angle) => spin(0, 6, angle); // on the ground, like an angle in the rules
  pen.lean = (angle) => spin(3, 0, angle); // forward, towards x
  pen.roll = (angle) => spin(3, 6, angle); // to the right, towards z

  // Where a point on the paper is in the town
  pen.point = (x, y, z) => [0, 1, 2].map((i) => m[i] * x + m[3 + i] * y + m[6 + i] * z + m[9 + i]);

  // x, y and z are the middle of the foot of the shape, except for a ball.
  function put(shape, x, y, z, w, h, d, color, look = {}) {
    const [r, g, b] = rgb(color);
    const { stuff = 'plain', glow = 0, topX = 1, topZ = 1, snowy = false } = look;
    lists[shape].push(
      m[0] * w, m[1] * w, m[2] * w, m[3] * h, m[4] * h, m[5] * h, m[6] * d, m[7] * d, m[8] * d,
      m[0] * x + m[3] * y + m[6] * z + m[9], m[1] * x + m[4] * y + m[7] * z + m[10], m[2] * x + m[5] * y + m[8] * z + m[11],
      r, g, b, STUFF[stuff] + (snowy ? SNOWY : 0) + (pen.keeps ? KEEPS : 0),
      glow, pen.shown, topX, topZ);
    pen.count++;
  }

  pen.box = (x, y, z, w, h, d, color, look) => put('box', x, y, z, w, h, d, color, look);
  pen.ball = (x, y, z, rx, ry, rz, color, look) => put('ball', x, y, z, rx * 2, ry * 2, rz * 2, color, look);
  pen.disc = (x, y, z, r, h, color, look) => put('tube', x, y, z, r * 2, h, r * 2, color, look);
  pen.barrel = (x, y, z, rx, h, rz, color, look) => put('tube', x, y, z, rx * 2, h, rz * 2, color, look);
  pen.cone = (x, y, z, r, h, color, look) => put('cone', x, y, z, r * 2, h, r * 2, color, look);
  pen.ring = (x, y, z, rx, rz, thick, color, look) => put('ring', x, y, z, rx * 2, thick, rz * 2, color, look);

  // A round bar from one point to another. thin: how thick its far end is
  pen.bar = (from, to, r, color, look = {}) => {
    const [dx, dy, dz] = [to[0] - from[0], to[1] - from[1], to[2] - from[2]];
    const length = Math.hypot(dx, dy, dz);
    if (length < 0.01) return;
    pen.save();
    pen.move(...from);
    pen.turn(Math.atan2(dz, dx));
    pen.lean(Math.atan2(Math.hypot(dx, dz), dy));
    put(look.square ? 'box' : 'tube', 0, 0, 0, r * 2, length, (look.wide ?? r) * 2, color, look);
    pen.restore();
  };
  // An arm or a leg: bars with round joints
  pen.limb = (points, r, color, look) => {
    for (let i = 1; i < points.length; i++) pen.bar(points[i - 1], points[i], r, color, look);
    for (const [x, y, z] of points.slice(1, -1)) pen.ball(x, y, z, r, r, r, color, look);
  };
  return pen;
}
