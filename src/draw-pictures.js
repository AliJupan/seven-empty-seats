// The small pictures of people and parts on the screens between nights. They
// are the same figures as in the game, taken in good light.
import { PEOPLE, drawBody } from './draw-body.js';
import { drawPart } from './draw-items.js';
import { make } from './elements.js';
import { createTarget } from './gl.js';
import { lookAt, multiply, perspective, unit } from './matrix.js';
import { createPen } from './pen.js';

const SHARP = 4; // drawn this much larger than shown, then made smaller

let studio = null;
const taken = new Map();

// scene: from draw-scene.js, which owns the graphics card
export function openStudio({ gl, programs, createBatch, noise }) {
  const [pen, batch] = [createPen(), createBatch()];
  const dark = createTarget(gl, 1, 1, 'color'); // no lamps, and no roof
  const lit = createTarget(gl, 1, 1, 'depth'); // and nothing in the way
  gl.bindFramebuffer(gl.FRAMEBUFFER, lit.frame);
  gl.clear(gl.DEPTH_BUFFER_BIT);
  const far = new Float32Array(16); // puts everything outside of any shadow
  far[12] = 9;
  far[15] = 1;

  studio = (width, height, { eye, at, tall }, draw) => {
    const [w, h] = [width * SHARP, height * SHARP];
    pen.clear();
    pen.keeps = true; // which marks what is solid
    draw(pen);
    batch.fill(pen);
    const drawn = createTarget(gl, w, h, 'soft', { samples: 4 });
    const seen = createTarget(gl, w, h, 'soft');
    const done = createTarget(gl, w, h, 'color');
    gl.bindFramebuffer(gl.FRAMEBUFFER, drawn.frame);
    gl.viewport(0, 0, w, h);
    gl.enable(gl.DEPTH_TEST);
    gl.enable(gl.CULL_FACE);
    gl.depthMask(true);
    gl.depthFunc(gl.LEQUAL);
    gl.clearColor(0, 0, 0, 0);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    programs.solid.use({
      uMatrix: multiply(perspective((tall * width) / height, tall, 5, 900), lookAt(eye, at).matrix), uEye: eye,
      uNoise: { unit: 1, texture: noise }, uTiles: { unit: 2, texture: dark.texture }, uLight: { unit: 3, texture: dark.texture },
      uMoonMap: { unit: 4, texture: lit.texture }, uFlashMap: { unit: 5, texture: lit.texture },
      uLightBox: [0, 0, 1, 1], uTown: [1, 1], uMoonMatrix: far, uFlashMatrix: far, uMoonWay: unit([0.75, 0.8, 0.55]), uLamp: [0, 0, 0],
      uSky: [0.23, 0.26, 0.34], uMoonColor: [0.95, 0.82, 0.62], uRoom: [0, 0, 0], uFlashColor: [0, 0, 0],
      uFog: [0, 0, 0, 0], uFogFrom: 9000, uFocus: [0, 0, 0, 0], uThrough: 0, uAlive: 0 });
    batch.draw();
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, drawn.frame);
    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, seen.frame);
    gl.blitFramebuffer(0, 0, w, h, 0, 0, w, h, gl.COLOR_BUFFER_BIT, gl.NEAREST);
    gl.bindFramebuffer(gl.FRAMEBUFFER, done.frame);
    gl.disable(gl.DEPTH_TEST);
    programs.final.use({ uPicture: { unit: 0, texture: seen.texture }, uGlare: { unit: 1, texture: dark.texture }, uGrey: 0, uBlind: 0, uTime: 0, uAlone: 1 });
    cover(gl);
    const pixels = new Uint8ClampedArray(w * h * 4);
    gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, pixels);
    programs.final.set({ uAlone: 0 });
    for (const target of [drawn, seen, done]) target.remove();
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    const large = document.createElement('canvas');
    large.width = w;
    large.height = h;
    large.getContext('2d').putImageData(new ImageData(pixels, w, h), 0, 0);
    return large;
  };
}

let square = null;
function cover(gl) {
  if (!square) {
    square = gl.createVertexArray();
    gl.bindVertexArray(square);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, 1, 1, -1, -1, 1, 1, -1, 1]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
  }
  gl.bindVertexArray(square);
  gl.drawArrays(gl.TRIANGLES, 0, 6);
  gl.bindVertexArray(null);
}

function picture(name, width, height, camera, draw) {
  const key = `${name} ${width} ${height}`;
  if (!taken.has(key) && studio) taken.set(key, studio(width, height, camera, draw));
  const canvas = make('canvas');
  canvas.width = width * 2;
  canvas.height = height * 2;
  canvas.style.width = `${width}px`;
  canvas.style.height = `${height}px`;
  if (!studio) return canvas;
  const ctx = canvas.getContext('2d');
  ctx.imageSmoothingQuality = 'high';
  // The graphics card counts its rows from below.
  ctx.translate(0, height * 2);
  ctx.scale(1, -1);
  ctx.drawImage(taken.get(key), 0, 0, width * 2, height * 2);
  return canvas;
}

// From the front and a little from above, down to the knees
export function personPicture(id, width, height) {
  const look = PEOPLE[id];
  const top = 47 * look.high;
  return picture(id, width, height, { eye: [92, top + 26, 34], at: [0, top - 15, 0], tall: 0.27 }, (pen) => {
    drawBody(pen, look, { lean: 0.03, arms: [[4, 21, 0], [5, 21, 0]], step: 0.7, stride: 2 });
  });
}

export function partPicture(id, width, height) {
  return picture(id, width, height, { eye: [36, 44, 56], at: [0, id === 'fuel' ? 12 : id === 'battery' ? 8 : 3, 0], tall: id === 'fuel' ? 0.21 : 0.19 }, (pen) => {
    pen.turn(-0.5);
    drawPart(pen, id, 0, 0);
  });
}
