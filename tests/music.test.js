import test from 'node:test';
import assert from 'node:assert/strict';
import { MUSIC } from '../src/config.js';
import { bite, turn } from '../src/bite.js';
import { createMap } from '../src/map.js';
import { BAR, BARS, compose, follow, moodOf, stepTime, tensionOf } from '../src/music.js';
import { startNight } from '../src/night.js';
import { createTown } from '../src/state.js';
import { createZombie } from '../src/zombies.js';

const MOODS = Object.keys(MUSIC.tempo);
const whole = (mood, tension, roll = () => 0.1) => Array.from({ length: BAR * BARS }, (_, step) => compose(mood, tension, step, roll)).flat();
const weight = (notes) => notes.reduce((sum, n) => sum + n.level, 0);

function begin(who = 'dani') {
  const town = createTown(4, createMap());
  startNight(town, createMap(), who);
  town.zombies = [];
  return town;
}
const hunter = (town, away, was = null, state = 'hunt') => {
  town.zombies.push(Object.assign(createZombie(town, town.player.x + away, town.player.y, was), { state }));
};

test('every mood has music, and every note can be played', () => {
  for (const mood of MOODS) {
    for (const tension of [0, 0.5, 1]) {
      const notes = whole(mood, tension);
      assert.ok(notes.length > 4, mood);
      for (const { voice, note, steps, level } of notes) {
        assert.ok(['pad', 'pluck', 'bow', 'bass', 'drum', 'shiver'].includes(voice), voice);
        assert.ok(Number.isInteger(note) && note >= 26 && note <= 84 && steps > 0 && level > 0 && level <= 1, `${mood} ${voice} ${note} ${level}`);
      }
    }
  }
});

test('the melody stays in D minor, and in D major for those who got out', () => {
  const minor = [2, 4, 5, 7, 9, 10, 1];
  const major = [2, 4, 6, 7, 9, 11, 1];
  const sung = (mood) => whole(mood, 0).filter((n) => ['pluck', 'bow'].includes(n.voice)).map((n) => n.note % 12);
  for (const mood of ['menu', 'home', 'night', 'bitten', 'siege', 'lost']) for (const n of sung(mood)) assert.ok(minor.includes(n), `${mood} ${n}`);
  for (const n of sung('won')) assert.ok(major.includes(n), `won ${n}`);
  assert.ok(sung('won').includes(6));
});

test('it grows as zombies close in, and is close to silence while you sneak', () => {
  const [calm, some, worst] = [0, 0.4, 1].map((t) => weight(whole('night', t, () => 0.9)));
  assert.ok(calm < some && some < worst && worst > calm * 4, `${calm} ${some} ${worst}`);
  assert.ok(!whole('night', 0).some((n) => ['drum', 'bass', 'shiver'].includes(n.voice)));
  const town = begin();
  assert.ok(stepTime('night', 1, town) < stepTime('night', 0, town));
});

test('only what hunts you is heard in it, and never someone who makes no sound', () => {
  const town = begin();
  hunter(town, 60, null, 'idle');
  hunter(town, 60, 'teo');
  hunter(town, MUSIC.range + 20);
  assert.equal(tensionOf(town), 0);
  hunter(town, 400);
  const far = tensionOf(town);
  town.zombies.at(-1).x = town.player.x + 60;
  assert.ok(far > 0 && tensionOf(town) > far * 2);
  hunter(town, 60);
  hunter(town, 60);
  assert.equal(tensionOf(town), 1);
  let [up, down] = [0, 1];
  for (let t = 0; t < 1; t += 0.05) [up, down] = [follow(up, 1, 0.05), follow(down, 0, 0.05)];
  assert.ok(up > 0.6 && down > 0.8, 'it rises quickly and lets go slowly');
});

test('a bite, turning and the last night each have their own', () => {
  const town = begin();
  assert.deepEqual([moodOf(town), moodOf(town, true)], ['night', 'menu']);
  bite(town, []);
  assert.equal(moodOf(town), 'bitten');
  const early = stepTime('bitten', 0, town);
  town.player.bitten.left = 5;
  assert.ok(stepTime('bitten', 0, town) < early, 'it hurries as time runs out');
  turn(town, [], false);
  assert.equal(moodOf(town), 'turned');
  const last = begin();
  last.escape = { engine: 'off' };
  assert.equal(moodOf(last), 'night');
  last.escape.engine = 'stalled';
  assert.equal(moodOf(last), 'siege');
  for (const [phase, more, mood] of [['choose', {}, 'home'], ['report', { report: { outcome: 'home' } }, 'home'], ['report', { report: { outcome: 'sunrise' } }, 'lost'],
    ['over', { result: 'won' }, 'won'], ['over', { result: 'lost' }, 'lost']]) assert.equal(moodOf({ ...last, phase, ...more }), mood);
});
