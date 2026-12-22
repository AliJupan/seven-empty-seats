// The screens between nights: choosing who goes, what happened, the end.
import { NIGHT, PARTS, SURVIVORS } from './config.js';
import { drawPart } from './draw-items.js';
import { drawSurvivor } from './draw-people.js';
import { placeAt } from './map.js';
import { alive } from './escape.js';
import { canGo } from './night.js';
import { whereabouts } from './parts.js';

const ABOUT = {
  boris: { best: 'Market: shoves a whole group aside', cost: 'Slow, and too wide for windows' },
  dani: { best: 'Gas station: crosses open ground fast', cost: 'Loud, and a heavy part slows him a lot' },
  teo: { best: 'Apartments: picks locks silently', cost: 'Too weak to break free from a grab' },
};
// What each is good for on the last night
const ESCAPE_ABOUT = {
  boris: { best: 'Holds the gate best', cost: 'Slow, also with the engine' },
  dani: { best: 'Fastest between the gate and the bus', cost: 'Holds the gate only fairly well' },
  teo: { best: 'Starts the engine twice as fast', cost: 'Weak at the gate, and can\'t break free' },
};
const DANGER = {
  'Gas station': 'Close. Open ground, nowhere to hide',
  'Market square': 'In the center. The biggest horde',
  'Apartment block': 'Far. Dark, narrow, one way in and out',
};

// What a turned survivor can still do, for those who meet them
export const STILL = {
  boris: 'Reaches further, holds on hardest',
  dani: 'Still sprints. Run, don\'t walk',
  teo: 'Still makes no sound',
};

export const partName = (id) => PARTS[id].name;
const isAre = (id) => (PARTS[id].plural ? 'are' : 'is');
export const capital = (text) => text[0].toUpperCase() + text.slice(1);

// actions: { choose(id), next(), restart() }
export function createScreens(root, actions) {
  let shown = '';

  return function showScreen(town, map) {
    const key = `${town.seed}-${town.night}-${town.phase}`;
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
    panel.append(make('p', 'small', town.escape ? 'The last night' : `Night ${town.night} of ${NIGHT.count}`),
      make('h1', '', town.escape ? 'Who starts the bus?' : 'Who goes out tonight?'));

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
        picture(110, 84, 2, (ctx) => drawSurvivor(ctx, { survivor: id, x: 0, y: -6, angle: Math.PI / 2, moving: false, walked: 0 })),
        make('strong', '', `${i + 1}. ${who.name}, ${who.job}`),
        ...(card.disabled
          ? [make('span', '', stateText(town, map, id)),
            ...(town.survivors[id].status === 'turned' ? [make('span', 'cost', STILL[id])] : [])]
          : [make('span', '', about[id].best), make('span', 'cost', about[id].cost)]),
      );
      card.addEventListener('click', () => actions.choose(id));
      cards.append(card);
    });
    panel.append(parts, cards, make('p', 'small',
      town.escape ? 'Fit the parts and start the engine. The noise brings the whole town, so hold the gate until it is warm, then drive. Anyone still alive can do it, also if they have been out.'
        : 'One person goes out once, and brings back one part. Be at the school gate before sunrise.'));
    const { bandages, flares } = town.stash;
    const kept = [[bandages, 'bandage'], [flares, 'flare']].filter(([n]) => n).map(([n, name]) => `${n} ${name}${n > 1 ? 's' : ''}`);
    if (kept.length) panel.append(make('p', 'small', `Kept at the school for whoever goes: ${kept.join(' and ')}.`));
    if (town.night > 1) panel.append(startOver(actions));
    return panel;
  },

  report(town, map, actions) {
    const { survivor, outcome, part, delivered } = town.report;
    const { name } = SURVIVORS[survivor];
    const panel = make('div', 'panel narrow');
    const the = (id) => `The ${partName(id)} ${isAre(id)}`;
    const [title, text] = {
      home: () => [`${name} is home`, part ? `${the(part)} safe at the school.` : 'Nothing was brought back.'],
      sunrise: () => [`The sun rose on ${name}`, `${name} didn't make it to the gate, and now walks the town with the others.${
        part ? ` ${the(part)} still on their back.` : ''}`],
      handed: () => [`${name} walked back into the snow`,
        `${the(part)} safe at the school. ${name} passed it through the gate, and couldn't come in.`],
      'lost-escape': () => [`${name} didn't make it`,
        `The engine went cold, and the others drove the dead out of the yard by morning. ${alive(town).length ? 'Someone has to try again.' : 'Nobody is left to try again.'}`],
      'lost-control': () => [`${name} is gone`, `${
        delivered ? `${the(delivered)} at the gate in the morning. Nobody knows who came. ` : ''}What used to be ${name} walks the town now${
        part ? `, holding the ${partName(part)}` : ''}.`],
    }[outcome]();
    panel.append(make('p', 'small', `Morning after night ${town.night}`), make('h1', '', title), make('p', '', text),
      button('Go on', actions.next));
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
      button('New game', actions.restart));
    return panel;
  },
};

function ending(town) {
  const left = alive(town).map((id) => SURVIVORS[id].name);
  if (town.report?.outcome === 'escaped') {
    if (left.length === 3) return ['Everyone got out', 'The bus climbs over the pass before the snow closes it. Nobody looks back.'];
    if (left.length === 2) return ['They got out', `${left.join(' and ')} drive past the ones they lost, standing in the headlights.`];
    if (left.length === 1) return [`${left[0]} drives alone`, 'The bus climbs over the pass, past everyone who should have been on it.'];
    return ['The bus got out, and nobody did', 'They found it at the pass in the morning, with the engine still warm and all its seats empty.'];
  }
  if (town.parts.every((p) => p.where === 'home')) return ['The town wins', 'The parts are at the school, but nobody is left to drive the bus.'];
  return ['The town wins', 'There aren\'t enough nights left to bring the missing parts home.'];
}

export function whereText(town, map, part) {
  const { place, holder } = whereabouts(town, map, part);
  if (part.where === 'home') return 'Safe at the school';
  if (part.where === 'zombie') return `Held by what used to be ${SURVIVORS[holder].name}. Last seen: ${place}`;
  if (part.where === 'ground') return `Lying on the ground. ${place}`;
  return `${place}. ${DANGER[place]}`;
}

function stateText(town, map, id) {
  const { status, wentOut } = town.survivors[id];
  if (status !== 'turned') return `Resting. Went out on night ${wentOut}`;
  const old = town.zombies.find((z) => z.was === id);
  return `Turned on night ${wentOut}. Last seen: ${placeAt(map, old.x, old.y)?.name ?? 'Streets'}`;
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
