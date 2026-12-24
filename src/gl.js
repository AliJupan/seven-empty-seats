// The thin layer over WebGL: programs, textures, and batches of shapes that
// are drawn in one go. Nothing here knows about the game.
import { NUMBERS, SHAPES } from './pen.js';

export function createProgram(gl, vertex, fragment) {
  const program = gl.createProgram();
  for (const [type, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, `#version 300 es\nprecision highp float;\nprecision highp int;\nprecision highp sampler2DShadow;\n${source}`);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS) && !gl.isContextLost()) throw new Error(gl.getShaderInfoLog(shader));
    gl.attachShader(program, shader);
  }
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS) && !gl.isContextLost()) throw new Error(gl.getProgramInfoLog(program));
  const places = {};
  const count = gl.getProgramParameter(program, gl.ACTIVE_UNIFORMS);
  for (let i = 0; i < count; i++) {
    const { name, type } = gl.getActiveUniform(program, i);
    places[name] = { at: gl.getUniformLocation(program, name), type };
  }
  const send = {
    [gl.FLOAT]: (at, v) => gl.uniform1f(at, v),
    [gl.INT]: (at, v) => gl.uniform1i(at, v),
    [gl.FLOAT_VEC2]: (at, v) => gl.uniform2fv(at, v),
    [gl.FLOAT_VEC3]: (at, v) => gl.uniform3fv(at, v),
    [gl.FLOAT_VEC4]: (at, v) => gl.uniform4fv(at, v),
    [gl.FLOAT_MAT4]: (at, v) => gl.uniformMatrix4fv(at, false, v),
  };
  return {
    // values: { name: number, list, matrix, or a texture as { unit, texture } }
    use(values = {}) {
      gl.useProgram(program);
      this.set(values);
    },
    set(values) {
      for (const [name, value] of Object.entries(values)) {
        const place = places[name];
        if (!place) continue;
        if (value?.texture) {
          gl.activeTexture(gl.TEXTURE0 + value.unit);
          gl.bindTexture(gl.TEXTURE_2D, value.texture);
          gl.uniform1i(place.at, value.unit);
        } else send[place.type](place.at, value);
      }
    },
  };
}

// Textures are made in a place of their own, so that they never push out one
// that a program is about to read.
const makeRoom = (gl) => gl.activeTexture(gl.TEXTURE0 + 7);

// A picture that can be drawn into. kind: color, soft (light brighter than
// white) or depth (for shadows)
export function createTarget(gl, width, height, kind, { linear = true, samples = 0 } = {}) {
  const frame = gl.createFramebuffer();
  gl.bindFramebuffer(gl.FRAMEBUFFER, frame);
  const target = { frame, width, height, texture: null };
  const format = { color: gl.RGBA8, soft: gl.RGBA16F, depth: gl.DEPTH_COMPONENT24 }[kind];
  if (samples) {
    target.parts = [[gl.COLOR_ATTACHMENT0, format], [gl.DEPTH_ATTACHMENT, gl.DEPTH_COMPONENT24]].map(([place, form]) => {
      const part = gl.createRenderbuffer();
      gl.bindRenderbuffer(gl.RENDERBUFFER, part);
      gl.renderbufferStorageMultisample(gl.RENDERBUFFER, samples > 1 ? samples : 0, form, width, height);
      gl.framebufferRenderbuffer(gl.FRAMEBUFFER, place, gl.RENDERBUFFER, part);
      return part;
    });
  } else {
    target.texture = gl.createTexture();
    makeRoom(gl);
    gl.bindTexture(gl.TEXTURE_2D, target.texture);
    gl.texStorage2D(gl.TEXTURE_2D, 1, format, width, height);
    const filter = linear ? gl.LINEAR : gl.NEAREST;
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, filter);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, filter);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    if (kind === 'depth') {
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, target.texture, 0);
      gl.drawBuffers([gl.NONE]);
      gl.readBuffer(gl.NONE);
    } else gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, target.texture, 0);
  }
  target.remove = () => {
    gl.deleteFramebuffer(frame);
    gl.deleteTexture(target.texture);
    for (const part of target.parts ?? []) gl.deleteRenderbuffer(part);
  };
  return target;
}

export function paintedTexture(gl, canvas, { smooth = true, repeat = false } = {}) {
  const texture = gl.createTexture();
  makeRoom(gl);
  gl.bindTexture(gl.TEXTURE_2D, texture);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, canvas);
  const wrap = repeat ? gl.REPEAT : gl.CLAMP_TO_EDGE;
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, wrap);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, wrap);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, smooth ? gl.LINEAR_MIPMAP_LINEAR : gl.LINEAR);
  if (smooth) {
    gl.generateMipmap(gl.TEXTURE_2D);
    const sharp = gl.getExtension('EXT_texture_filter_anisotropic');
    if (sharp) gl.texParameterf(gl.TEXTURE_2D, sharp.TEXTURE_MAX_ANISOTROPY_EXT, 8);
  }
  return texture;
}

// Points with whatever belongs to each, given as a list of sizes
export function buffer(gl, sizes, data, { each = 0, first = 0, usage = gl.STATIC_DRAW } = {}) {
  const store = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, store);
  if (data) gl.bufferData(gl.ARRAY_BUFFER, data, usage);
  const stride = sizes.reduce((a, b) => a + b, 0) * 4;
  let offset = 0;
  sizes.forEach((size, i) => {
    gl.enableVertexAttribArray(first + i);
    gl.vertexAttribPointer(first + i, size, gl.FLOAT, false, stride, offset);
    gl.vertexAttribDivisor(first + i, each);
    offset += size * 4;
  });
  return store;
}

const LOOK = [3, 3, 3, 3, 4, 4]; // three directions, the place, the color and the rest

export function createShapes(gl) {
  const meshes = Object.fromEntries(Object.entries(MESHES).map(([shape, make]) => {
    const data = new Float32Array(make());
    const points = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, points);
    gl.bufferData(gl.ARRAY_BUFFER, data, gl.STATIC_DRAW);
    return [shape, { points, count: data.length / 6 }];
  }));

  // What a pen has written down, on the graphics card
  return function createBatch() {
    const usage = gl.DYNAMIC_DRAW;
    const parts = SHAPES.map((shape) => {
      const lines = gl.createVertexArray();
      gl.bindVertexArray(lines);
      gl.bindBuffer(gl.ARRAY_BUFFER, meshes[shape].points);
      for (const i of [0, 1]) {
        gl.enableVertexAttribArray(i);
        gl.vertexAttribPointer(i, 3, gl.FLOAT, false, 24, i * 12);
      }
      const store = buffer(gl, LOOK, null, { each: 1, first: 2, usage });
      return { shape, lines, store, many: 0, room: 0, data: new Float32Array(0) };
    });
    gl.bindVertexArray(null);
    return {
      fill(pen) {
        for (const part of parts) {
          const list = pen.lists[part.shape];
          part.many = list.length / NUMBERS;
          if (!part.many) continue;
          if (part.data.length < list.length) part.data = new Float32Array(Math.ceil(list.length * 1.5));
          part.data.set(list);
          gl.bindBuffer(gl.ARRAY_BUFFER, part.store);
          if (part.room < list.length) {
            part.room = part.data.length;
            gl.bufferData(gl.ARRAY_BUFFER, part.data, usage);
          } else gl.bufferSubData(gl.ARRAY_BUFFER, 0, part.data, 0, list.length);
        }
      },
      // Once it never changes again, its copy here can go.
      keep() {
        for (const part of parts) part.data = new Float32Array(0);
      },
      draw() {
        for (const { shape, lines, many } of parts) {
          if (!many) continue;
          gl.bindVertexArray(lines);
          gl.drawArraysInstanced(gl.TRIANGLES, 0, meshes[shape].count, many);
        }
      },
    };
  };
}

// Each shape is one unit large, as triangles: a point and which way it faces.
const MESHES = {
  box() {
    const out = [];
    const face = (a, b, n) => { // a and b: the two directions of the face
      const corner = (s, t) => [0, 1, 2].map((i) => (n[i] + a[i] * s + b[i] * t) / 2 + (i === 1 ? 0.5 : 0));
      for (const [s, t] of [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]) out.push(...corner(s, t), ...n);
    };
    face([0, 0, -1], [0, 1, 0], [1, 0, 0]);
    face([0, 0, 1], [0, 1, 0], [-1, 0, 0]);
    face([1, 0, 0], [0, 0, -1], [0, 1, 0]);
    face([1, 0, 0], [0, 0, 1], [0, -1, 0]);
    face([1, 0, 0], [0, 1, 0], [0, 0, 1]);
    face([-1, 0, 0], [0, 1, 0], [0, 0, -1]);
    return out;
  },
  ball: () => turned(12, 8, (u, v) => {
    const [a, b] = [u * Math.PI * 2, (v - 0.5) * Math.PI];
    const n = [Math.cos(a) * Math.cos(b), Math.sin(b), Math.sin(a) * Math.cos(b)];
    return [...n.map((k) => k / 2), ...n];
  }),
  tube() {
    const sides = 12;
    const out = turned(sides, 1, (u, v) => {
      const [x, z] = [Math.cos(u * Math.PI * 2), Math.sin(u * Math.PI * 2)];
      return [x / 2, v, z / 2, x, 0, z];
    });
    for (const [y, up] of [[1, 1], [0, -1]]) {
      for (let i = 0; i < sides; i++) {
        const [a, b] = [i, i + 1].map((k) => (k / sides) * Math.PI * 2 * -up);
        out.push(0, y, 0, 0, up, 0);
        for (const c of [a, b]) out.push(Math.cos(c) / 2, y, Math.sin(c) / 2, 0, up, 0);
      }
    }
    return out;
  },
  ring: () => turned(18, 6, (u, v) => {
    const [a, b] = [u * Math.PI * 2, -v * Math.PI * 2];
    const out = 0.43 + 0.07 * Math.cos(b);
    return [Math.cos(a) * out, Math.sin(b) / 2, Math.sin(a) * out, Math.cos(a) * Math.cos(b), Math.sin(b), Math.sin(a) * Math.cos(b)];
  }),
  // Eight flat sides, for trees and spires
  cone() {
    const out = [];
    for (let i = 0; i < 8; i++) {
      const [a, b] = [i, i + 1].map((k) => (k / 8) * Math.PI * 2);
      const mid = (a + b) / 2;
      const n = [Math.cos(mid) * 0.9, 0.44, Math.sin(mid) * 0.9];
      out.push(Math.cos(b) / 2, 0, Math.sin(b) / 2, ...n, Math.cos(a) / 2, 0, Math.sin(a) / 2, ...n, 0, 1, 0, ...n);
    }
    return out;
  },
};

// A surface over u and v, both from 0 to 1, facing outwards
function turned(across, up, at) {
  const out = [];
  for (let i = 0; i < across; i++) {
    for (let j = 0; j < up; j++) {
      const [a, b, c, d] = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]].map(([u, v]) => at(u / across, v / up));
      out.push(...a, ...c, ...b, ...a, ...d, ...c);
    }
  }
  return out;
}
