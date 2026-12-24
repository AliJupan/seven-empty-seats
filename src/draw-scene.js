// Turns the town into a picture, step by step: the light on the ground, the
// shadows, everything solid, then air and snow, and at last glare and contrast.
import { CAMERA, LIGHT, TILE } from './config.js';
import { createLightPainter, flicker } from './draw-light.js';
import { createTown3D, nearCamera } from './draw-town.js';
import { buffer, createProgram, createShapes, createTarget, paintedTexture } from './gl.js';
import { flat, lookAt, multiply, perspective, unit } from './matrix.js';
import { createPen } from './pen.js';
import { AIR, BLUR, FINAL, GLOW, GROUND, MARK, SHADOW, SKY, SNOWFALL, SOLID } from './shaders.js';

const MOON_WAY = unit([-0.52, 0.95, -0.42]); // it stands in the upper left
const MOON_MAP = 4096;
const FLASH_MAP = 1024;
const HAND = 34; // how high the flashlight is held
const FLAKES = 2600;
const MOST = 3.7e6; // dots to work out for one picture. Larger screens stretch it a little
const AIR_LAYERS = [6, 14, 22, 30, 38, 46];
const CORNERS = new Float32Array([-1, -1, 1, -1, 1, 1, -1, -1, 1, 1, -1, 1]);

export function createScene(canvas, map) {
  const gl = canvas.getContext('webgl2', { alpha: false, antialias: false, depth: false, powerPreference: 'high-performance' });
  if (!gl || !gl.getExtension('EXT_color_buffer_float') && !gl.getExtension('EXT_color_buffer_half_float')) return null;
  gl.getExtension('OES_texture_float_linear');
  const programs = Object.fromEntries(Object.entries({ solid: SOLID, shadow: SHADOW, ground: GROUND, mark: MARK, glow: GLOW, air: AIR, snow: SNOWFALL, sky: SKY, blur: BLUR, final: FINAL })
    .map(([name, { vertex, fragment }]) => [name, createProgram(gl, vertex, fragment)]));
  const createBatch = createShapes(gl);
  const town = createTown3D(gl, map, createBatch);
  const lights = createLightPainter(gl, map);
  const noise = paintedTexture(gl, paintNoise(), { smooth: false, repeat: true });
  const tiles = paintedTexture(gl, paintRooms(map), { smooth: false });
  const size = [map.width * TILE, map.height * TILE];
  const moon = bakeMoon(gl, programs.shadow, town, size);
  const flash = createTarget(gl, FLASH_MAP, FLASH_MAP, 'depth');
  const [most = 0] = gl.getInternalformatParameter(gl.RENDERBUFFER, gl.RGBA16F, gl.SAMPLES) ?? [];
  const samples = Math.min(4, Math.max(1, most));

  // things: what changes in the town. beings: whoever walks in it, seen
  // through walls. me: the player, who throws no shadow into the own beam.
  const pens = { things: createPen(), beings: createPen(), me: createPen() };
  const batches = { things: createBatch(), beings: createBatch(), me: createBatch() };
  const marks = createList(gl, [4, 4]);
  const glows = { air: createList(gl, [4, 4]), light: createList(gl, [4, 4]), over: createList(gl, [4, 4]) };
  const corner = gl.createVertexArray();
  gl.bindVertexArray(corner);
  buffer(gl, [2], CORNERS);
  const flakes = gl.createVertexArray();
  gl.bindVertexArray(flakes);
  buffer(gl, [2], CORNERS);
  buffer(gl, [4], Float32Array.from({ length: FLAKES * 4 }, () => Math.random()), { each: 1, first: 1 });
  gl.bindVertexArray(null);

  let screens = null;
  function resize(width, height) {
    if (screens?.width === width && screens.height === height) return;
    if (screens) for (const target of Object.values(screens.targets)) target.remove();
    const [gw, gh] = [Math.max(1, width >> 2), Math.max(1, height >> 2)];
    screens = { width, height, targets: {
      drawn: createTarget(gl, width, height, 'soft', { samples }),
      seen: createTarget(gl, width, height, 'soft'),
      glareA: createTarget(gl, gw, gh, 'soft'),
      glareB: createTarget(gl, gw, gh, 'soft') } };
  }

  // Marks lie flat on the ground, and glows always face the camera.
  const mark = (x, y, angle, long, wide, kind, dark) => marks.add(x, y, angle, long, wide, kind, dark, 0);
  const glow = (list) => ({ add: (x, height, y, radius, [r, g, b], a = 0) => glows[list].add(x, height, y, radius, r, g, b, a) });
  const puff = { add: (x, height, y, radius, [r, g, b], a) => glows.air.add(x, height, y, radius, r, g, b, a) };

  function begin() {
    for (const pen of Object.values(pens)) pen.clear();
    marks.clear();
    for (const list of Object.values(glows)) list.clear();
  }

  // The town as the flashlight sees it
  function shadowsOfBeam(player, reach, on) {
    const { x, y, angle } = player;
    const [dx, dy] = [Math.cos(angle), Math.sin(angle)];
    const lamp = [x + dx * 14 - dy * 5, HAND, y + dy * 14 + dx * 5];
    const wide = Math.tan(LIGHT.flashlightHalfAngle * 1.12 + 0.06);
    const matrix = multiply(perspective(wide, 0.62, 6, reach + 80), lookAt(lamp, [lamp[0] + dx * 100, HAND - 22, lamp[2] + dy * 100]).matrix);
    gl.bindFramebuffer(gl.FRAMEBUFFER, flash.frame);
    gl.viewport(0, 0, FLASH_MAP, FLASH_MAP);
    gl.clear(gl.DEPTH_BUFFER_BIT);
    if (on) {
      programs.shadow.use({ uMatrix: matrix });
      const far = reach + 40;
      town.draw({ x0: Math.min(x, x + dx * far) - 180, x1: Math.max(x, x + dx * far) + 180, y0: Math.min(y, y + dy * far) - 180, y1: Math.max(y, y + dy * far) + 180 });
      batches.things.draw();
      batches.beings.draw();
    }
    return { lamp, matrix };
  }

  // look: { player, focus, flares, time, dark, dawn, reach, flakes, wind, thick, grey, blind, beam, fog, scale }
  function draw(view, look) {
    if (gl.isContextLost()) return;
    const { time, dark, dawn, reach } = look;
    const scale = look.scale * Math.min(1, Math.sqrt(MOST / (canvas.width * canvas.height)));
    const width = Math.max(1, Math.round(canvas.width * scale));
    const height = Math.max(1, Math.round(canvas.height * scale));
    resize(width, height);
    for (const name of Object.keys(pens)) batches[name].fill(pens[name]);

    const box = nearCamera(view);
    const ground = { x0: Math.max(box.x0, -200), y0: Math.max(box.y0, -200), x1: Math.min(box.x1, size[0] + 200), y1: Math.min(box.y1, size[1] + 200) };
    const painted = lights.paint(ground, look);
    gl.enable(gl.DEPTH_TEST);
    gl.enable(gl.CULL_FACE);
    gl.depthMask(true);
    gl.depthFunc(gl.LEQUAL);
    const { lamp, matrix } = shadowsOfBeam(look.player ?? { x: 0, y: 0, angle: 0 }, reach, look.beam);

    // How light the night is: less in a blizzard, more towards morning
    const night = Math.max(0.2, (1 - dark) / 0.24) ** 1.6;
    const morning = dawn ** 1.4;
    const grey = look.grey;
    const blend = (a, b, k) => a.map((v, i) => v + (b[i] - v) * k);
    const sky = blend(blend([0.0165, 0.0235, 0.041], [0.13, 0.145, 0.2], morning).map((v) => v * night), [0.13, 0.14, 0.155], grey);
    const moonColor = blend(blend([0.05, 0.07, 0.112], [0.2, 0.15, 0.14], morning).map((v) => v * night), [0.2, 0.21, 0.225], grey);
    const room = blend([0.0042, 0.0052, 0.0085], [0.085, 0.09, 0.1], grey);
    const power = 0.92 * flicker(time) * (1 - grey);
    const values = {
      uMatrix: view.matrix, uEye: view.eye, uRight: view.look.right, uOver: view.look.over, uTime: time % 1000,
      uNoise: { unit: 1, texture: noise }, uTiles: { unit: 2, texture: tiles }, uLight: { unit: 3, texture: painted.texture },
      uMoonMap: { unit: 4, texture: moon.texture }, uFlashMap: { unit: 5, texture: flash.texture },
      uLightBox: painted.box, uTown: size, uMoonMatrix: moon.matrix, uMoonWay: MOON_WAY, uFlashMatrix: matrix, uLamp: lamp,
      uSky: sky, uMoonColor: moonColor, uRoom: room, uFlashColor: [1.0 * power, 0.74 * power, 0.42 * power],
      uFog: look.fog ?? [0.01, 0.016, 0.034, 0.00055], uFogFrom: look.fog ? 150 : 1500,
    };

    const { drawn, seen, glareA, glareB } = screens.targets;
    gl.bindFramebuffer(gl.FRAMEBUFFER, drawn.frame);
    gl.viewport(0, 0, width, height);
    gl.clearColor(0.004, 0.006, 0.013, 0);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);

    programs.ground.use(values);
    town.ground.draw(programs.ground, look.fog ? nearCamera(view, 1300) : box);
    drawMarks(values);

    const { focus } = look;
    const uFocus = focus ? [focus.x, 24, focus.y, CAMERA.opening] : [0, 0, 0, 0];
    programs.solid.use({ ...values, uFocus, uThrough: 0, uAlive: 0 });
    town.draw(box);
    batches.things.draw();
    programs.ground.use(values);
    town.signs.draw(programs.ground);

    // Whoever stands behind a wall shows through it, faintly.
    programs.solid.use({ uFocus: [0, 0, 0, 0], uThrough: 0.5, uAlive: 1 });
    gl.enable(gl.BLEND);
    gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE);
    gl.depthFunc(gl.GREATER);
    gl.depthMask(false);
    batches.beings.draw();
    batches.me.draw();
    gl.depthFunc(gl.LEQUAL);
    gl.depthMask(true);
    gl.disable(gl.BLEND);
    programs.solid.set({ uThrough: 0 });
    batches.beings.draw();
    batches.me.draw();

    if (look.fog) {
      programs.sky.use({ ...values, uBack: view.look.back, uLens: [view.tall * view.aspect, view.tall] });
      cover();
    }
    drawAir(values, view, look);

    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, drawn.frame);
    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, seen.frame);
    gl.blitFramebuffer(0, 0, width, height, 0, 0, width, height, gl.COLOR_BUFFER_BIT, gl.NEAREST);

    gl.disable(gl.DEPTH_TEST);
    blur(seen, glareA, [1 / glareA.width, 0], 0.75);
    blur(glareA, glareB, [0, 1 / glareA.height], 0);
    blur(glareB, glareA, [2.6 / glareA.width, 0], 0);
    blur(glareA, glareB, [0, 2.6 / glareA.height], 0);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.viewport(0, 0, canvas.width, canvas.height);
    programs.final.use({ uPicture: { unit: 0, texture: seen.texture }, uGlare: { unit: 1, texture: glareB.texture }, uGrey: grey, uBlind: look.blind ?? 0, uTime: time % 100 });
    cover();
    gl.bindVertexArray(null);
  }

  function cover() {
    gl.bindVertexArray(corner);
    gl.drawArrays(gl.TRIANGLES, 0, 6);
  }

  function blur(from, to, uStep, uBright) {
    gl.bindFramebuffer(gl.FRAMEBUFFER, to.frame);
    gl.viewport(0, 0, to.width, to.height);
    programs.blur.use({ uPicture: { unit: 0, texture: from.texture }, uStep, uBright });
    cover();
  }

  function drawMarks(values) {
    gl.enable(gl.BLEND);
    gl.disable(gl.CULL_FACE);
    gl.depthMask(false);
    gl.blendFuncSeparate(gl.ZERO, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE);
    programs.mark.use(values);
    marks.draw();
    gl.depthMask(true);
    gl.enable(gl.CULL_FACE);
    gl.disable(gl.BLEND);
  }

  // Beams in the cold air, breath, falling snow, and the bulbs
  function drawAir(values, view, look) {
    gl.enable(gl.BLEND);
    gl.disable(gl.CULL_FACE);
    gl.depthMask(false);
    gl.blendFuncSeparate(gl.ONE, gl.ONE, gl.ZERO, gl.ONE);
    if (look.thick > 0) {
      programs.air.use({ ...values, uThick: look.thick });
      gl.bindVertexArray(corner);
      for (const uHeight of AIR_LAYERS) {
        programs.air.set({ uHeight });
        gl.drawArrays(gl.TRIANGLES, 0, 6);
      }
    }
    programs.glow.use(values);
    glows.light.draw();
    gl.blendFuncSeparate(gl.ONE, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE);
    glows.air.draw();
    if (look.flakes) {
      const wide = Math.min(view.ground.x1 - view.ground.x0, 2400);
      programs.snow.use({ ...values, uMiddle: [view.at[0], 0, view.at[2]], uRoomFor: [wide, look.fog ? 420 : 360, look.fog ? 1500 : 1000], uWind: look.wind, });
      gl.bindVertexArray(flakes);
      gl.drawArraysInstanced(gl.TRIANGLES, 0, 6, Math.min(FLAKES, look.flakes));
    }
    gl.disable(gl.DEPTH_TEST);
    gl.blendFuncSeparate(gl.ONE, gl.ONE, gl.ZERO, gl.ONE);
    programs.glow.use(values);
    glows.over.draw();
    gl.enable(gl.DEPTH_TEST);
    gl.depthMask(true);
    gl.enable(gl.CULL_FACE);
    gl.disable(gl.BLEND);
  }

  return { gl, pens, mark, puff, light: glow('light'), over: glow('over'), begin, draw, programs, createBatch, noise };
}

// A list of flat squares that all look the same way
function createList(gl, sizes) {
  const lines = gl.createVertexArray();
  gl.bindVertexArray(lines);
  buffer(gl, [2], CORNERS);
  const store = buffer(gl, sizes, null, { each: 1, first: 1 });
  gl.bindVertexArray(null);
  const list = [];
  const wide = sizes.reduce((a, b) => a + b, 0);
  return {
    clear: () => { list.length = 0; },
    add: (...values) => list.push(...values),
    draw() {
      if (!list.length) return;
      gl.bindBuffer(gl.ARRAY_BUFFER, store);
      gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(list), gl.DYNAMIC_DRAW);
      gl.bindVertexArray(lines);
      gl.drawArraysInstanced(gl.TRIANGLES, 0, 6, list.length / wide);
    },
  };
}

// The moon never moves, and neither do houses. So their shadows are worked
// out once for the whole town.
function bakeMoon(gl, shadow, town, [width, height]) {
  const target = createTarget(gl, MOON_MAP, MOON_MAP, 'depth');
  const middle = [width / 2, 0, height / 2];
  const eye = middle.map((v, i) => v + MOON_WAY[i] * 3600);
  const matrix = multiply(flat(width * 0.56, height * 0.62, 900, 6400), lookAt(eye, middle, [0, 0, -1]).matrix);
  gl.bindFramebuffer(gl.FRAMEBUFFER, target.frame);
  gl.viewport(0, 0, MOON_MAP, MOON_MAP);
  gl.enable(gl.DEPTH_TEST);
  gl.enable(gl.CULL_FACE);
  gl.clear(gl.DEPTH_BUFFER_BIT);
  shadow.use({ uMatrix: matrix });
  town.drawAll();
  return { texture: target.texture, matrix };
}

function paintNoise() {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 64;
  const ctx = canvas.getContext('2d');
  const image = ctx.createImageData(64, 64);
  for (let i = 0; i < image.data.length; i += 4) {
    image.data.fill(Math.floor(Math.random() * 256), i, i + 3);
    image.data[i + 3] = 255;
  }
  ctx.putImageData(image, 0, 0);
  return canvas;
}

// White where there is a roof overhead, one dot for each tile
function paintRooms(map) {
  const canvas = document.createElement('canvas');
  canvas.width = map.width;
  canvas.height = map.height;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = '#000000';
  ctx.fillRect(0, 0, map.width, map.height);
  ctx.fillStyle = '#ffffff';
  for (const { x, y, w, h } of map.interiors) ctx.fillRect(x, y, w, h);
  return canvas;
}
