import test from 'node:test';
import assert from 'node:assert/strict';
import { SURVIVORS } from '../src/config.js';
import { createMap } from '../src/map.js';
import { createTown } from '../src/state.js';
import { STILL, personText, stashLine } from '../src/words.js';

test('pointing at someone tells everything about them, before and after', () => {
  const town = createTown(3, createMap());
  for (const id of Object.keys(SURVIVORS)) {
    const { best, cost, job, ties } = personText(town, id);
    assert.ok(best && cost && job && ties.length, id);
  }
  town.survivors.teo.status = 'turned';
  assert.deepEqual([personText(town, 'teo').best, personText(town, 'teo').ties], [STILL.teo, []]);
  assert.equal(personText(town, 'mira').ties.length, 0, 'a tie to someone who is gone is not told');
});

test('Teo is told that Elena will not cover him, also after she kept the file to herself', () => {
  const town = createTown(3, createMap());
  const covered = () => personText(town, 'teo').ties.map((t) => t.text).join(' ');
  assert.match(covered(), /won't cover Teo/);
  town.bonds.file = 'kept';
  assert.match(covered(), /on his own out there/);
  town.bonds.file = 'shown';
  assert.match(covered(), /Elena covers Teo/);
});

test('one line says what is at the school and which traps are still out there', () => {
  const map = createMap();
  const town = createTown(3, map);
  assert.equal(stashLine(town, map), 'At the school: 2 traps');
  town.stash = { bandages: 2, flares: 0, medicine: 1 };
  Object.assign(town.traps[0], { where: 'set', x: map.start.x, y: map.start.y });
  assert.match(stashLine(town, map), /^At the school: 2 bandages, 1 dose of medicine, 1 trap · Traps left in town: \S/);
});
