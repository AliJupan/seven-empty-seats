// The screens between nights: choosing who goes, what happened, the end.
import { NIGHT, SURVIVORS } from './config.js';
import { choose } from './choose.js';
import { MAP_WIDTH, drawRouteMap, mapHeight } from './draw-map.js';
import { drawSurvivor } from './draw-people.js';
import { button, make, picture } from './elements.js';
import { afterLines, sceneText, seatLines } from './story.js';
import { alive } from './escape.js';
import { routeKnown } from './route.js';
import { isAre, partName } from './words.js';

// actions: { choose(id), next(), stay(), file(show), restart(), menu() }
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
  choose,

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
    if (routeKnown(town)) {
      panel.classList.add('with-map');
      const drawn = picture(MAP_WIDTH, mapHeight(map), 1, (ctx) => {
        ctx.translate(-MAP_WIDTH / 2, -mapHeight(map) / 2);
        drawRouteMap(ctx, town, map);
      });
      drawn.className = 'route';
      panel.append(drawn);
    } else if (town.route && !town.escape) panel.append(make('p', 'small', 'Nobody was at the radio to hear where they went.'));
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
      button('New game', actions.restart), button('Main menu', actions.menu, 'quiet'));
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
