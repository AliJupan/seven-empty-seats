// Paints all light flat onto a map of the ground around the screen, which the
// shaders then look up. Every light stops at walls, by the same lines of
// sight that the rules use. Cold blue is moonlight, warm yellow is safety.
import { FINDS, LIGHT, TILE } from './config.js';
import { createLampLight } from './draw-lamps.js';
import { createProgram, createTarget } from './gl.js';
import { LAMP } from './shaders.js';
import { visibleShape } from './sight.js';

const SIZE = 1024;
const LAYERS = 7; // the beam is painted this many times, a little apart, for soft edges

const WARM = [0.62, 0.33, 0.1];
const COLD = [0.075, 0.13, 0.27];
const FLARE = [0.5, 0.95, 0.8];
const NEAR = [0.085, 0.095, 0.115];

// The bulb is never perfectly steady.
export const flicker = (time) => 0.97 + 0.03 * Math.sin(time * 11) * Math.sin(time * 4.3) * Math.sin(time * 1.7);

// How the light of a beam fades to its sides, for the shader
const cone = (angle, inner, outer) => [Math.cos(angle), Math.sin(angle), inner, outer];
const ALL_AROUND = [0, 0, 8, 9];

// Beams from slightly different points. Where they all overlap it is bright,
// and at the edges of shadows it fades.
function beamLayers(map, { x, y, angle }, range) {
  const half = LIGHT.flashlightHalfAngle * 1.04;
  return Array.from({ length: LAYERS }, (_, i) => {
    const aside = ((i / (LAYERS - 1)) * 2 - 1) * 5;
    const from = { x: x - Math.sin(angle) * aside, y: y + Math.cos(angle) * aside };
    return { ...from, points: visibleShape(map, from.x, from.y, angle - half, angle + half, range, 90),
      fade: cone(angle, LIGHT.flashlightHalfAngle * 0.62, half) };
  });
}

export function createLightPainter(gl, map) {
  const program = createProgram(gl, LAMP.vertex, LAMP.fragment);
  const target = createTarget(gl, SIZE, SIZE, 'soft');
  const lines = gl.createVertexArray();
  const store = gl.createBuffer();
  gl.bindVertexArray(lines);
  gl.bindBuffer(gl.ARRAY_BUFFER, store);
  gl.enableVertexAttribArray(0);
  gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
  gl.bindVertexArray(null);
  const home = homeLamps(map);
  const street = createLampLight(map);

  // All shapes of one picture go to the graphics card together.
  let shapes = [];
  let corners = [];

  // power: how much red, green and blue it adds, and how much flashlight
  function shine({ x, y, radius, points, fade = ALL_AROUND }, power) {
    const shape = points ?? circle(x, y, radius);
    shapes.push({ first: corners.length / 2, count: shape.length + 1, look: { uFrom: [x, y], uRadius: radius, uPower: power, uCone: fade } });
    corners.push(x, y);
    for (const p of shape) corners.push(p.x, p.y);
  }

  function drawShapes() {
    gl.bindBuffer(gl.ARRAY_BUFFER, store);
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(corners), gl.DYNAMIC_DRAW);
    gl.bindVertexArray(lines);
    for (const { first, count, look } of shapes) {
      program.set(look);
      gl.drawArrays(gl.TRIANGLE_FAN, first, count);
    }
    gl.bindVertexArray(null);
    shapes = [];
    corners = [];
  }

  // box: the ground that counts, as { x0, y0, x1, y1 }
  function paint(box, { player, flares, time, reach, beam }) {
    const uBox = [box.x0, box.y0, 1 / (box.x1 - box.x0), 1 / (box.y1 - box.y0)];
    const inBox = ({ x, y, radius }) => x + radius > box.x0 && x - radius < box.x1 && y + radius > box.y0 && y - radius < box.y1;
    const lamps = street(time);
    gl.bindFramebuffer(gl.FRAMEBUFFER, target.frame);
    gl.viewport(0, 0, SIZE, SIZE);
    gl.clearColor(0, 0, 0, 0);
    gl.clear(gl.COLOR_BUFFER_BIT);
    gl.disable(gl.DEPTH_TEST);
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE, gl.ONE);
    program.use({ uBox });

    const times = (color, power) => [...color.map((c) => c * power), 0];
    for (const lamp of home) if (inBox(lamp)) shine(lamp, times(WARM, lamp.power));
    for (const lamp of lamps) if (inBox(lamp)) shine(lamp, times(COLD, lamp.power));
    for (const { x, y, left } of flares) {
      const radius = FINDS.flareLight;
      const points = visibleShape(map, x, y, 0, Math.PI * 2, radius, 120);
      shine({ x, y, radius, points }, times(FLARE, Math.min(1, left) * (0.9 + 0.1 * Math.sin(time * 23))));
    }
    if (player) {
      const { x, y } = player;
      const radius = LIGHT.nearRange;
      shine({ x, y, radius, points: visibleShape(map, x, y, 0, Math.PI * 2, radius, 240) }, times(NEAR, 1));
      if (beam) for (const layer of beamLayers(map, player, reach)) shine({ ...layer, radius: reach }, [0, 0, 0, flicker(time) / LAYERS]);
    }
    drawShapes();
    gl.disable(gl.BLEND);
    return { box: uBox, texture: target.texture, lamps };
  }

  return { paint };
}

const circle = (x, y, radius) => Array.from({ length: 33 }, (_, i) => (
  { x: x + Math.cos((i / 32) * Math.PI * 2) * radius * 1.01, y: y + Math.sin((i / 32) * Math.PI * 2) * radius * 1.01 }));

// The windows of the school, and the headlights of the bus
function homeLamps(map) {
  const lamps = [];
  const school = map.props.find((p) => p.kind === 'school');
  const bus = map.props.find((p) => p.kind === 'bus');
  for (let i = 1.5; i < school.w; i += 3.5) lamps.push({ x: (school.x + i) * TILE, y: school.y * TILE - 6, radius: 150, power: 0.62 });
  for (let i = 2; i < school.h; i += 3.5) lamps.push({ x: (school.x + school.w) * TILE + 6, y: (school.y + i) * TILE, radius: 130, power: 0.62 });
  // Headlights shine out through the fence, so the way home can be seen.
  for (const side of [0.6, bus.w - 0.6]) {
    const [x, y] = [(bus.x + side) * TILE, bus.y * TILE];
    const [up, half] = [-Math.PI / 2, 0.36];
    lamps.push({ x, y, radius: 520, power: 0.8, points: visibleShape(map, x, y, up - half, up + half, 520, 60), fade: cone(up, 0.14, half) });
  }
  return lamps;
}
