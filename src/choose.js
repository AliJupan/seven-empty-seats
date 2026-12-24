// The screen before each night. Everyone is on it with one line, and more is
// said about the one you point at.
import { NIGHT, PARTS, SURVIVORS } from './config.js';
import { drawPart } from './draw-items.js';
import { drawSurvivor } from './draw-people.js';
import { button, make, picture } from './elements.js';
import { helps } from './jobs.js';
import { canGo } from './night.js';
import { SKY_TEXT, skyName } from './sky.js';
import { capital, partName, passText, personText, stashLine, stateText, whereText } from './words.js';

export function choose(town, map, actions) {
  const panel = make('div', 'panel choose');
  const night = town.escape ? `The last night. ${passText(town)}` : `Night ${town.night} of ${NIGHT.count}`;
  const person = make('div', 'person');
  const cards = make('div', 'cards');

  function look(id, card) {
    for (const other of cards.children) other.classList.toggle('looked', other === card);
    describe(person, town, id);
  }
  Object.keys(SURVIVORS).forEach((id, i) => {
    const card = personCard(town, map, id, i + 1);
    card.addEventListener('mouseenter', () => look(id, card));
    card.addEventListener('focus', () => look(id, card));
    card.addEventListener('click', () => canGo(town, id) && actions.choose(id));
    cards.append(card);
  });
  const first = Math.max(0, Object.keys(SURVIVORS).findIndex((id) => canGo(town, id)));
  look(Object.keys(SURVIVORS)[first], cards.children[first]);

  const choices = make('div', 'choices');
  if (!town.escape) choices.append(button('Nobody goes out tonight', actions.stay));
  choices.append(button('Main menu', actions.menu, 'quiet'), make('p', 'small', stashLine(town, map)));

  panel.append(
    make('p', 'small', `${night} · ${SKY_TEXT[skyName(town)]}`),
    make('h1', '', town.escape ? 'Who starts the bus?' : 'Who goes out tonight?'),
    ...(town.escape ? [make('p', '', 'Fit the parts and start the engine. The noise brings the whole town, so hold the gate until it is warm, then drive. Anyone still alive can do it, also without rest.')] : [partList(town, map)]),
    cards, person, choices);
  return panel;
}

function partList(town, map) {
  const parts = make('div', 'parts');
  for (const part of town.parts) {
    const row = make('div', part.where === 'home' ? 'part home' : 'part');
    const text = make('div');
    const [where, ...more] = whereText(town, map, part).split('. ');
    text.append(make('strong', '', capital(partName(part.id)) + (PARTS[part.id].heavy ? ' (heavy)' : '')),
      make('span', '', where), make('span', 'cost', more.join('. ')));
    row.append(picture(40, 40, 1.5, (ctx) => drawPart(ctx, part.id, 0, 0)), text);
    parts.append(row);
  }
  return parts;
}

function personCard(town, map, id, number) {
  const card = make('button', canGo(town, id) ? 'card' : 'card out');
  const text = make('div');
  text.append(make('strong', '', `${number}. ${SURVIVORS[id].name}, ${SURVIVORS[id].job}`),
    make('span', '', canGo(town, id) ? personText(town, id).best : stateText(town, map, id)));
  card.append(picture(74, 66, 1.6, (ctx) => drawSurvivor(ctx, { survivor: id, x: 0, y: -6, angle: Math.PI / 2, moving: false, walked: 0 })), text);
  return card;
}

function describe(person, town, id) {
  const { name, job } = SURVIVORS[id];
  const { best, cost, job: loss, ties } = personText(town, id);
  const gone = !helps(town, id);
  const rest = helps(town, 'petrov') ? 'three' : 'four';
  person.replaceChildren(
    make('p', 'name', gone ? `What used to be ${name}` : `${name}, ${job}`),
    make('p', '', cost ? `${best}. ${cost}.` : `${best}.`),
    make('p', 'job', gone ? `Without ${name}: ${loss[0].toLowerCase()}${loss.slice(1)}.` : `If lost: ${loss[0].toLowerCase()}${loss.slice(1)}.`),
    ...ties.map(({ done, text }) => make('p', done ? 'done' : 'tie', text)),
    ...(gone || town.escape || !canGo(town, id) ? [] : [make('p', 'small', `Rests for ${rest} nights after going out.`)]));
}
