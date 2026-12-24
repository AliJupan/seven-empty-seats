// The little 3D maths the picture needs. A matrix is 16 numbers, column by
// column, the way WebGL takes them. In the town x goes right, y goes up and
// z goes down the map, so z is what the rules call y.
export function multiply(a, b) {
  const out = new Float32Array(16);
  for (let c = 0; c < 4; c++) {
    for (let r = 0; r < 4; r++) {
      out[c * 4 + r] = a[r] * b[c * 4] + a[4 + r] * b[c * 4 + 1] + a[8 + r] * b[c * 4 + 2] + a[12 + r] * b[c * 4 + 3];
    }
  }
  return out;
}

// tall and wide: half the opening angle, as a tangent
export function perspective(wide, tall, near, far) {
  const out = new Float32Array(16);
  out[0] = 1 / wide;
  out[5] = 1 / tall;
  out[10] = (far + near) / (near - far);
  out[11] = -1;
  out[14] = (2 * far * near) / (near - far);
  return out;
}

export function flat(wide, tall, near, far) {
  const out = new Float32Array(16);
  out[0] = 1 / wide;
  out[5] = 1 / tall;
  out[10] = 2 / (near - far);
  out[14] = (far + near) / (near - far);
  out[15] = 1;
  return out;
}

const minus = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
export const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
export const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
export function unit(a) {
  const length = Math.hypot(...a) || 1;
  return [a[0] / length, a[1] / length, a[2] / length];
}

// What an eye at one point sees when it looks at another
export function lookAt(eye, at, up = [0, 1, 0]) {
  const back = unit(minus(eye, at));
  const right = unit(cross(up, back));
  const over = cross(back, right);
  const matrix = new Float32Array([
    right[0], over[0], back[0], 0,
    right[1], over[1], back[1], 0,
    right[2], over[2], back[2], 0,
    -dot(right, eye), -dot(over, eye), -dot(back, eye), 1]);
  return { matrix, right, over, back };
}

// A point through a matrix, as [x, y, z, w]
export const through = (m, [x, y, z]) => [0, 1, 2, 3].map((r) => m[r] * x + m[4 + r] * y + m[8 + r] * z + m[12 + r]);
