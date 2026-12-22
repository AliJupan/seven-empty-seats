// The screens between nights: choosing who goes, what happened, the end.
import { NIGHT, PARTS, SURVIVORS } from './config.js';
import { drawPart } from './draw-items.js';
import { drawSurvivor } from './draw-people.js';
import { placeAt } from './map.js';
import { canGo } from './night.js';
import { whereabouts } from './parts.js';

const ABOUT = {
  boris: { best: 'Market: shoves a whole group aside', cost: 'Slow, and too wide for windows' },
  dani: { best: 'Gas station: crosses open ground fast', cost: 'Loud, and a heavy part slows him a lot' },
  teo: { best: 'Apartments: picks locks silently', cost: 'Too weak to break free from a grab' },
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
    panel.append(make('p', 'small', `Night ${town.night} of ${NIGHT.count}`), make('h1', '', 'Who goes out tonight?'));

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
          : [make('span', '', ABOUT[id].best), make('span', 'cost', ABOUT[id].cost)]),
      );
      card.addEventListener('click', () => actions.choose(id));
      cards.append(card);
    });
    panel.append(parts, cards, make('p', 'small',
      'One person goes out once, and brings back one part. Be at the school gate before sunrise.'));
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
    const won = town.result === 'won';
    panel.append(make('p', 'small', `After night ${town.night}`),
      make('h1', '', won ? 'Both parts are home' : 'The town wins'),
      make('p', '', won ? 'The bus can leave.' : 'There aren\'t enough nights left to bring the missing parts home.'),
      make('p', '', lost.length ? `Lost to the town: ${lost.join(', ')}.` : 'Everyone is still alive.'),
      button('New game', actions.restart));
    return panel;
  },
};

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
