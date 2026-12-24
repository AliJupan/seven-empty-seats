// The screens between nights: choosing who goes, what happened, the end.
import { NIGHT, PARTS, SURVIVORS } from './config.js';
import { drawPart } from './draw-items.js';
import { drawSurvivor } from './draw-people.js';
import { covers } from './bonds.js';
import { atSchool, helps } from './jobs.js';
import { SKY_TEXT, skyName } from './sky.js';
import { afterLines, sceneText, seatLines, tieLines } from './story.js';
import { placeAt } from './map.js';
import { alive } from './escape.js';
import { canGo, restLeft } from './night.js';
import { whereabouts } from './parts.js';
import { trapsAtHome, trapsInTown } from './traps.js';

const ABOUT = {
  boris: { best: 'Market: shoves a whole group aside', cost: 'Slow, and too wide for windows' },
  dani: { best: 'Gas station: fast on his feet, and at searching', cost: 'Loud, and a heavy part slows him a lot' },
  teo: { best: 'Apartments: picks locks silently', cost: 'Too weak to break free from a grab' },
  elena: { best: 'Police: knows the alarm code. Three bullets', cost: 'Every shot is heard far away' },
  viktor: { best: 'Factory: stops the machines. Opens any lock', cost: 'Heavy steps, and a bit slow' },
  mira: { best: 'Own bandage, works twice as long. Finds medicine fast', cost: 'Shoves only one zombie away' },
  petrov: { best: 'Never panics. Can ring the church bell safely', cost: 'Very slow, and can\'t climb' },
  ana: { best: 'Feels zombies through walls', cost: 'Shoves only one zombie away' },
};
// What the group loses with them
const JOB = {
  boris: 'The gate is weaker on the last night',
  dani: 'Zombies wait closer to the gate',
  teo: 'Nobody starts with a bottle',
  elena: 'Nobody covers you near the gate',
  viktor: 'Fitting parts takes three times as long',
  mira: 'A bite gives two minutes, not three',
  petrov: 'Everyone needs a night more to rest',
  ana: 'Nobody hears where the parts and old friends are',
};
// What each is good for on the last night
const ESCAPE_ABOUT = {
  boris: { best: 'Holds the gate best', cost: 'Slow, also with the engine' },
  dani: { best: 'Fastest between the gate and the bus', cost: 'Holds the gate only fairly well' },
  teo: { best: 'Starts the engine twice as fast', cost: 'Weak at the gate, and can\'t break free' },
  elena: { best: 'Three bullets for whoever gets in', cost: 'No help with the engine' },
  viktor: { best: 'Starts the engine fastest, mends the gate best', cost: 'A bit slow between the two' },
  mira: { best: 'Lasts longest after a bite', cost: 'Weak at the gate' },
  petrov: { best: 'Never panics', cost: 'Very slow between the gate and the bus' },
  ana: { best: 'Knows where they are gathering', cost: 'Weak at the gate' },
};
const DANGER = {
  'Gas station': 'Close. Open ground, nowhere to hide',
  'Market square': 'In the center. The biggest horde',
  'Police station': 'Far. A locked door with an alarm',
  'Old factory': 'Farthest. Machines whose noise keeps them moving',
  'Apartment block': 'Halfway. Dark and narrow, with a rusty back door',
};

// What a turned survivor can still do, for those who meet them
export const STILL = {
  boris: 'Reaches further, holds on hardest',
  dani: 'Still sprints. Run, don\'t walk',
  teo: 'Still makes no sound',
  elena: 'Still in body armor. Gets up fast',
  viktor: 'Breaks doors in a few blows',
  mira: 'Very hard to put down: shove three times',
  petrov: 'Slow, but his groan calls the others',
  ana: 'Feels you move through walls. Stand still',
};

export const partName = (id) => PARTS[id].name;
const isAre = (id) => (PARTS[id].plural ? 'are' : 'is');
export const capital = (text) => text[0].toUpperCase() + text.slice(1);

// actions: { choose(id), next(), restart() }
export function createScreens(root, actions) {
  let shown = '';

  return function showScreen(town, map) {
    const key = `${town.seed}-${town.night}-${town.phase}-${town.bonds.file}`;
    if (key === shown) return;
    shown = key;
    root.replaceChildren();
    root.hidden = town.phase === 'night';
    if (!root.hidden) root.append(SCREENS[town.phase](town, map, actions));
  };
}

const SCREENS = {
  choose(town, map, actions) {
    const panel = make('div', 'panel');
    const about = town.escape ? ESCAPE_ABOUT : ABOUT;
    panel.append(make('p', 'small', town.escape ? `The last night. ${passText(town)}` : `Night ${town.night} of ${NIGHT.count}`),
      make('h1', '', town.escape ? 'Who starts the bus?' : 'Who goes out tonight?'), make('p', 'small', SKY_TEXT[skyName(town)]));

    const parts = make('div', 'parts');
    for (const part of town.parts) {
      const row = make('div', part.where === 'home' ? 'part home' : 'part');
      const text = make('div');
      text.append(make('strong', '', capital(partName(part.id)) + (PARTS[part.id].heavy ? ' (heavy)' : '')),
        make('span', '', whereText(town, map, part)));
      row.append(picture(48, 48, 1.7, (ctx) => drawPart(ctx, part.id, 0, 0)), text);
      parts.append(row);
    }

    const cards = make('div', 'cards');
    Object.entries(SURVIVORS).forEach(([id, who], i) => {
      const card = make('button', 'card');
      card.disabled = !canGo(town, id);
      card.append(
        picture(96, 70, 1.8, (ctx) => drawSurvivor(ctx, { survivor: id, x: 0, y: -6, angle: Math.PI / 2, moving: false, walked: 0 })),
        make('strong', '', `${i + 1}. ${who.name}, ${who.job}`),
        ...(card.disabled
          ? [make('span', '', stateText(town, map, id)),
            ...(town.survivors[id].status === 'turned' ? [make('span', 'cost', STILL[id])] : [])]
          : [make('span', '', about[id].best), ...(id === 'teo' && !town.escape && atSchool(town, 'elena') && !covers(town, 'teo') ? [make('span', 'cost', 'Elena: "He\'s on his own out there."')] : []), make('span', 'cost', about[id].cost), ...(JOB[id] ? [make('span', 'job', `If lost: ${JOB[id]}`)] : [])]),
      );
      card.addEventListener('click', () => actions.choose(id));
      cards.append(card);
    });
    const ties = make('div', 'ties');
    for (const { done, text } of town.escape ? [] : tieLines(town)) ties.append(make('p', done ? 'done' : '', text));
    panel.append(parts, cards, ties, make('p', 'small',
      town.escape ? 'Fit the parts and start the engine. The noise brings the whole town, so hold the gate until it is warm, then drive. Anyone still alive can do it, also without rest.'
        : `One person goes out and brings back one part, then rests for ${helps(town, 'petrov') ? 'three' : 'four'} nights. Be at the school gate before sunrise.`));
    const { bandages, flares, medicine } = town.stash;
    const kept = [[bandages, 'bandage'], [flares, 'flare'], [medicine, 'dose'], [trapsAtHome(town).length, 'hunting trap']].filter(([n]) => n)
      .map(([n, name]) => `${n} ${name}${n > 1 ? 's' : ''}${name === 'dose' ? ' of medicine' : ''}`);
    if (kept.length) panel.append(make('p', 'small', `Kept at the school for whoever goes: ${kept.join(' and ')}.`));
    const left = trapsInTown(town).map((t) => placeAt(map, t.x, t.y)?.name ?? 'Streets');
    if (left.length) panel.append(make('p', 'small', `Hunting traps still out there: ${left.join(', ')}.`));
    for (const id of Object.keys(JOB)) {
      if (!helps(town, id)) panel.append(make('p', 'small', `Without ${SURVIVORS[id].name}: ${JOB[id]}.`));
    }
    if (!town.escape) panel.append(button('Nobody goes out tonight', actions.stay));
    if (town.night > 1) panel.append(startOver(actions));
    panel.append(hintsAgain(actions));
    return panel;
  },

  report(town, map, actions) {
    const { survivor, outcome, part, delivered, scenes } = town.report;
    const name = SURVIVORS[survivor]?.name;
    const panel = make('div', 'panel narrow');
    const the = (id) => `The ${partName(id)} ${isAre(id)}`;
    const [title, text] = {
      stayed: () => ['Nobody went out', 'The night passed slowly.'],
      home: () => [`${name} is home`, part ? `${the(part)} safe at the school.` : 'No part was brought back.'],
      sunrise: () => [`The sun rose on ${name}`, `${name} didn't make it to the gate, and now walks the town with the others.${
        part ? ` ${the(part)} still on their back.` : ''}`],
      handed: () => [`${name} walked back into the snow`,
        `${the(part)} safe at the school. ${name} passed it through the gate, and couldn't come in.`],
      'lost-escape': () => [`${name} didn't make it`,
        `The engine went cold, and the others drove the dead out of the yard by morning. ${!alive(town).length ? 'Nobody is left to try again.' : town.night < NIGHT.pass ? 'Someone has to try again.' : 'But the snow has closed the pass.'}`],
      'lost-control': () => [`${name} is gone`, `${
        delivered ? `${the(delivered)} at the gate in the morning. Nobody knows who came. ` : ''}What used to be ${name} walks the town now${
        part ? `, holding the ${partName(part)}` : ''}.`],
    }[outcome]();
    panel.append(make('p', 'small', `Morning after night ${town.night}`), make('h1', '', title), make('p', '', text));
    for (const scene of scenes) panel.append(sceneBlock(scene, town, actions));
    if (!scenes.some((s) => s.choice)) panel.append(button('Go on', actions.next));
    return panel;
  },

  over(town, map, actions) {
    const lost = Object.keys(SURVIVORS).filter((id) => town.survivors[id].status === 'turned').map((id) => SURVIVORS[id].name);
    const panel = make('div', 'panel narrow');
    const [title, text] = ending(town);
    const seats = make('div', 'seats');
    for (const id of Object.keys(SURVIVORS)) {
      const seat = make('div', town.survivors[id].status === 'home' ? '' : 'gone');
      seat.append(picture(76, 62, 1.7, (ctx) => drawSurvivor(ctx, { survivor: id, x: 0, y: -4, angle: Math.PI / 2, moving: false, walked: 0 })),
        make('span', '', town.survivors[id].status === 'home' ? SURVIVORS[id].name : 'Empty seat'));
      seats.append(seat);
    }
    panel.append(make('p', 'small', `After night ${town.night}`),
      make('h1', '', title), make('p', '', text), seats,
      make('p', '', lost.length ? `Lost to the town: ${lost.join(', ')}.` : 'Everyone is still alive.'),
      ...(town.result === 'won' ? seatLines(town).map((pair) => make('p', 'small', `${pair} sit together.`)) : []),
      ...(town.result === 'won' ? [make('div', 'after')] : []),
      button('New game', actions.restart));
    for (const line of town.result === 'won' ? afterLines(town) : []) panel.querySelector('.after').append(make('p', 'small', line));
    return panel;
  },
};

function sceneBlock(scene, town, actions) {
  const { title, text, choice } = sceneText(scene, town);
  const block = make('div', 'scene');
  block.append(make('strong', '', title), make('p', '', text));
  if (choice) block.append(button('Show it to Teo', () => actions.file(true)), button('Keep it to herself', () => actions.file(false)));
  return block;
}

function passText({ night }) {
  const left = NIGHT.pass - night;
  return left > 0 ? `Snow closes the pass in ${left + 1} nights` : 'Snow closes the pass in the morning';
}

function ending(town) {
  const left = alive(town).map((id) => SURVIVORS[id].name);
  if (town.report?.outcome === 'escaped') {
    if (left.length === Object.keys(SURVIVORS).length) return ['Everyone got out', 'The bus climbs over the pass before the snow closes it. Nobody looks back.'];
    if (left.length > 1) return ['They got out', `${left.slice(0, -1).join(', ')} and ${left.at(-1)} drive past the ones they lost, standing in the headlights.`];
    if (left.length === 1) return [`${left[0]} drives alone`, 'The bus climbs over the pass, past seven empty seats.'];
    return ['The bus got out, and nobody did', 'They found it at the pass in the morning, with the engine still warm and all its seats empty.'];
  }
  if (town.escape && left.length) return ['The pass is closed', 'The parts are in place, but the snow came first. Nobody leaves the town this winter.'];
  if (!left.length && town.parts.every((p) => p.where === 'home')) return ['The town wins', 'The parts are at the school, but nobody is left to drive the bus.'];
  return ['The town wins', 'There aren\'t enough nights left to bring the missing parts home.'];
}

export function whereText(town, map, part) {
  const { place, holder } = whereabouts(town, map, part);
  if (part.where === 'home') return 'Safe at the school';
  if (part.where === 'hidden' && !helps(town, 'ana')) return 'Somewhere in town. Nobody is at the radio';
  if (!helps(town, 'ana')) return part.where === 'zombie' ? `Held by what used to be ${SURVIVORS[holder].name}, somewhere` : 'Dropped somewhere in town';
  if (part.where === 'zombie') return `Held by what used to be ${SURVIVORS[holder].name}. Last seen: ${place}`;
  if (part.where === 'ground') return `Lying on the ground. ${place}`;
  return `${place}. ${DANGER[place]}`;
}

function stateText(town, map, id) {
  const { status, wentOut } = town.survivors[id];
  const { stays } = town.survivors[id];
  if (status !== 'turned' && stays?.night === town.night) return stays.why === 'grief' ? 'Sits by the radio. Not tonight' : 'Has lost too much. Not tonight';
  if (status !== 'turned') return `Resting. Ready again on night ${town.night + restLeft(town, id)}`;
  if (!helps(town, 'ana')) return `Turned on night ${wentOut}`;
  const old = town.zombies.find((z) => z.was === id);
  return `Turned on night ${wentOut}. Last seen: ${placeAt(map, old.x, old.y)?.name ?? 'Streets'}`;
}

function hintsAgain(actions) {
  const element = make('button', 'quiet', 'Show the hints again');
  element.addEventListener('click', () => {
    actions.hints();
    element.textContent = 'Hints are back on';
  });
  return element;
}

// Asks once more, because the old game is gone after it.
function startOver(actions) {
  const element = make('button', 'quiet', 'Start a new game');
  element.addEventListener('click', () => {
    if (element.dataset.sure) actions.restart();
    element.dataset.sure = 'yes';
    element.textContent = 'This game will be lost. Click again to start over';
  });
  return element;
}

function make(tag, className = '', text = '') {
  const element = document.createElement(tag);
  element.className = className;
  element.textContent = text;
  return element;
}

function button(text, action) {
  const element = make('button', 'main', text);
  element.addEventListener('click', action);
  return element;
}

function picture(width, height, scale, draw) {
  const canvas = make('canvas');
  canvas.width = width * 2;
  canvas.height = height * 2;
  canvas.style.width = `${width}px`;
  canvas.style.height = `${height}px`;
  const ctx = canvas.getContext('2d');
  ctx.translate(width, height);
  ctx.scale(scale * 2, scale * 2);
  draw(ctx);
  return canvas;
}
