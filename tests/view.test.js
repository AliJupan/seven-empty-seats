import test from 'node:test';
import assert from 'node:assert/strict';
import { TILE } from '../src/config.js';
import { createMap } from '../src/map.js';
import { createQuality } from '../src/quality.js';
import { createView } from '../src/view.js';

function look(width, height, target = { x: 70 * TILE, y: 43 * TILE }) {
  globalThis.window = { innerWidth: width, innerHeight: height, devicePixelRatio: 1 };
  const view = createView({});
  view.follow(target, createMap());
  return { view, target };
}
const close = (a, b, most = 0.01) => assert.ok(Math.abs(a - b) < most, `${a} is not ${b}`);

test('the mouse points at what is drawn there', () => {
  const { view } = look(1280, 720);
  for (const [x, y] of [[640, 350], [30, 40], [1200, 650], [900, 100]]) {
    const at = view.toWorld(x, y);
    const back = view.toScreen(at.x, at.y, 20);
    close(back.x, x);
    close(back.y, y);
  }
});

test('up on the screen is north, and right is east', () => {
  const { view, target } = look(1280, 720);
  const here = view.toScreen(target.x, target.y);
  close(here.x, 640, 1);
  const north = view.toScreen(target.x, target.y - 100);
  const east = view.toScreen(target.x + 100, target.y);
  assert.ok(north.y < here.y && Math.abs(north.x - here.x) < 1);
  assert.ok(east.x > here.x && Math.abs(east.y - here.y) < 1);
  assert.ok(view.toScreen(target.x, target.y, 50).y < here.y, 'heads are above feet');
});

test('danger is on screen from 290 pixels away, on every side', () => {
  const keys = 36; // the list of keys covers the lowest part
  for (const [width, height] of [[1280, 720], [1920, 1080], [2560, 1080], [1024, 768]]) {
    const { view, target } = look(width, height);
    for (let i = 0; i < 24; i++) {
      const angle = (i / 24) * Math.PI * 2;
      const at = view.toScreen(target.x + Math.cos(angle) * 290, target.y + Math.sin(angle) * 290, 20);
      assert.ok(at.x > 0 && at.x < width && at.y > 0 && at.y < height - keys, `${width}x${height}, direction ${i}: ${at.x}, ${at.y}`);
    }
  }
});

test('the camera stays with you at the edges of the map', () => {
  const map = createMap();
  for (const [tx, ty] of [[2, 2], [map.width - 2, 2], [2, map.height - 2], [map.width - 2, map.height - 2]]) {
    const { view, target } = look(1280, 720, { x: tx * TILE, y: ty * TILE });
    const at = view.toScreen(target.x, target.y, 25);
    assert.ok(at.x > 10 && at.x < 1270 && at.y > 10 && at.y < 680, `${tx}, ${ty}: ${at.x}, ${at.y}`);
  }
});

test('slow computers get fewer dots, and more again once it runs well', () => {
  const quality = createQuality();
  const run = (picture, seconds) => { for (let t = 0; t < seconds; t += picture) quality.watch(picture); };
  run(1 / 60, 20);
  assert.equal(quality.scale(), 1);
  // It takes 40 ms at full size, and less with fewer dots.
  for (let i = 0; i < 400; i++) quality.watch(0.004 + 0.036 * quality.scale() ** 2);
  assert.ok(quality.scale() < 0.8 && quality.scale() > 0.5, `${quality.scale()}`);
});

test('a screen that only shows 30 pictures a second stays sharp', () => {
  const quality = createQuality();
  for (let i = 0; i < 900; i++) quality.watch(1 / 30);
  assert.equal(quality.scale(), 1);
});
