import test from 'node:test';
import assert from 'node:assert/strict';
import { BONDS, COVER, ESCAPE, SURVIVORS, TILE } from '../src/config.js';
import { covers, decideFile, fitFactor, hesitation, hush, TIES } from '../src/bonds.js';
import { createMap } from '../src/map.js';
import { canGo, comeHome, nextNight, restLeft, startNight, stayIn } from '../src/night.js';
import { pathField } from '../src/paths.js';
import { updateTown } from '../src/rules.js';
import { fromText, toText } from '../src/save.js';
import { createTown } from '../src/state.js';
import { afterLines, sceneText, seatLines, tieLines } from '../src/story.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };

function begin(who, lost = []) {
  const map = createMap();
  const town = createTown(4, map);
  for (const id of lost) town.survivors[id].status = 'turned';
  startNight(town, map, who);
  town.zombies = [];
  return { map, town };
}
function run({ map, town }, intent, seconds) {
  const events = [];
  for (let i = 0; i < seconds * 60 && town.phase === 'night'; i++) events.push(...updateTown(town, map, { ...STAND, ...intent }, 1 / 60));
  return events;
}
// Come home with an object, and see the morning
function bring(who, id, lost = []) {
  const game = begin(who, lost);
  game.town.keepsakes[id].where = 'carried';
  comeHome(game.town, []);
  return { ...game, scenes: game.town.report.scenes };
}

test('every hidden object can be reached, found and carried', () => {
  const map = createMap();
  const ways = pathField(map, 21, 48);
  for (const [id, { x, y }] of Object.entries(map.keepsakes)) {
    const beside = [[1, 0], [-1, 0], [0, 1], [0, -1]].find(([dx, dy]) => ways[(y + dy) * map.width + x + dx] < Infinity);
    assert.ok(beside, `${id} can be reached`);
    const game = begin('mira');
    Object.assign(game.town.player, { x: (x + beside[0] + 0.5) * TILE, y: (y + beside[1] + 0.5) * TILE, safe: 1e6 });
    const events = run(game, { use: true }, BONDS.searchTime + 0.3);
    assert.ok(events.some((e) => e.type === 'keepsake' && e.id === id), id);
    assert.equal(game.town.keepsakes[id].where, 'carried');
  }
});

test('an object is never lost: it lies where its finder turned', () => {
  const game = begin('boris');
  const { town } = game;
  town.keepsakes.tape.where = 'carried';
  Object.assign(town.player, { x: 45 * TILE, y: 42 * TILE });
  town.time = 1e6;
  run(game, {}, 1);
  assert.equal(town.phase, 'report');
  assert.equal(town.survivors.boris.status, 'turned');
  assert.equal(town.keepsakes.tape.where, 'ground');
  assert.ok(Math.hypot(town.keepsakes.tape.x - 45 * TILE, town.keepsakes.tape.y - 42 * TILE) < TILE);
});

test('Boris and Viktor work slowly until they talk', () => {
  assert.equal(fitFactor(begin('ana').town), BONDS.notSpeaking);
  assert.equal(fitFactor(bring('ana', 'envelope').town), 1);
  assert.equal(fitFactor(begin('ana', ['viktor']).town), ESCAPE.notesTime);
  const { town } = begin('ana');
  comeHome(town, []);
  assert.equal(town.bonds.peace, null);
  nextNight(town);
  stayIn(town);
  assert.deepEqual([town.phase, town.bonds.peace, town.report.scenes[0].id], ['report', 'made', 'peace']);
  nextNight(town);
  assert.deepEqual([town.phase, town.night], ['choose', 3]);
});

test('Boris takes over once he brings back what Viktor died carrying', () => {
  const { town } = begin('boris', ['viktor']);
  Object.assign(town.parts[0], { where: 'carried', from: 'viktor' });
  comeHome(town, []);
  assert.equal(town.bonds.peace, 'late');
  assert.equal(fitFactor(town), BONDS.borisRepairs);
  assert.ok(town.report.scenes.some((s) => s.id === 'late'));
});

test('Elena covers Teo only once he has read the file', () => {
  const { town } = begin('teo');
  assert.ok(!covers(town, 'teo') && covers(town, 'dani') && COVER.bullets > 0);
  assert.ok(covers(bring('teo', 'file').town, 'teo'));
  const own = bring('elena', 'file');
  assert.ok(own.scenes[0].choice && !covers(own.town, 'teo'));
  const kept = fromText(toText(own.town), createMap());
  decideFile(own.town, true);
  assert.ok(covers(own.town, 'teo'));
  decideFile(kept, false);
  assert.ok(!covers(kept, 'teo') && !kept.report.scenes[0].choice);
});

test('Dani is quieter for Mr. Petrov, or once the parcel is delivered', () => {
  assert.equal(hush(begin('dani').town, 'dani'), BONDS.quietDani);
  assert.equal(hush(begin('dani', ['petrov']).town, 'dani'), 1);
  const { town } = bring('ana', 'parcel');
  town.survivors.petrov.status = 'turned';
  assert.equal(hush(town, 'dani'), BONDS.quietDani);
  assert.equal(hush(town, 'boris'), 1);
});

test('the tape costs Elena one night, then she rests a night less', () => {
  const { town } = bring('ana', 'tape');
  nextNight(town);
  assert.ok(!canGo(town, 'elena') && canGo(town, 'dani'));
  stayIn(town);
  nextNight(town);
  assert.ok(canGo(town, 'elena'));
  town.survivors.elena.wentOut = town.night;
  town.survivors.dani.wentOut = town.night;
  assert.equal(restLeft(town, 'elena'), restLeft(town, 'dani') - 1);
});

test('without the scarf, losing Teo keeps Mira home for a night', () => {
  for (const scarf of [false, true]) {
    const game = begin('teo');
    game.town.bonds.scarf = scarf;
    Object.assign(game.town, { time: 1e6 });
    run(game, {}, 1);
    nextNight(game.town);
    assert.equal(canGo(game.town, 'mira'), scarf);
    stayIn(game.town);
    nextNight(game.town);
    assert.ok(canGo(game.town, 'mira'));
  }
});

test('too late: the object still tells its story, but changes nothing', () => {
  for (const [id, pair] of Object.entries(TIES)) {
    const { town, scenes } = bring('dani' === pair[1] ? 'ana' : 'dani', id, [pair[0]]);
    assert.ok(scenes[0].late, id);
    assert.ok(sceneText(scenes[0], town).text.length > 20);
    assert.ok(!town.bonds[id === 'envelope' ? 'peace' : id], id);
  }
});

test('an old self hesitates only before someone it loved', () => {
  const { town } = begin('mira', ['teo', 'boris']);
  assert.equal(hesitation(town, 'teo'), BONDS.hesitate);
  assert.equal(hesitation(town, 'boris'), 0);
  town.keepsakes.scarf.where = 'carried';
  assert.equal(hesitation(town, 'teo'), BONDS.hesitateScarf);
});

test('older saves get the new things, and every text is there', () => {
  const map = createMap();
  const { town } = begin('ana');
  const old = JSON.parse(toText(town));
  delete old.bonds;
  delete old.keepsakes;
  for (const one of Object.values(old.survivors)) delete one.stays;
  const loaded = fromText(JSON.stringify(old), map);
  assert.ok(loaded.bonds && loaded.keepsakes.scarf);
  const about = Object.keys(SURVIVORS).map((id) => tieLines(town, id).length);
  assert.deepEqual(about, [1, 1, 2, 2, 1, 1, 1, 1], 'each of the five ties is told for both people');
  assert.equal(afterLines(town).length, Object.keys(SURVIVORS).length);
  assert.deepEqual(seatLines(bring('ana', 'scarf').town), ['Mira and Teo']);
});
