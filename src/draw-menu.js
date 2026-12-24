// Behind the menu: the school yard at night, with the bus waiting. Whoever
// is still alive in this game stands around it, so the yard empties as the
// group does. Someone who is out in town is missing too.
import { TILE } from './config.js';
import { drawSurvivor, shadowUnder } from './draw-people.js';
import { alive } from './escape.js';

// In tiles, and what they look at
const PLACES = {
  viktor: { x: 31.7, y: 54.0, at: [31.5, 56] }, // busy with the engine
  boris: { x: 28.7, y: 53.7, at: [30.6, 52.6] },
  elena: { x: 26.4, y: 52.6, at: [29, 48] }, // watches the fence
  dani: { x: 33.4, y: 53.2, at: [32, 51] },
  mira: { x: 27.4, y: 56.1, at: [26.6, 57.3] },
  teo: { x: 26.4, y: 57.2, at: [27.8, 56] },
  petrov: { x: 28.9, y: 56.6, at: [28, 54] },
  ana: { x: 24.6, y: 54.6, at: [27, 52] },
};
// Someone has to stand somewhere for the light to be worked out.
const EYE = { x: 31.5 * TILE, y: 53.6 * TILE, angle: -Math.PI / 2, light: false, survivor: 'viktor', turned: null };

// Low above the snow in front of the bus, drifting a little from side to side
export function menuCamera(view, time) {
  const wide = view.aspect > 1.05;
  const sway = Math.sin(time * 0.09) * 26;
  const [x, y] = [27.6 * TILE + sway, 45.6 * TILE];
  const aside = wide ? 118 : 0; // the menu covers the left side
  view.place([x, 104 + Math.sin(time * 0.07) * 6, y], [28.4 * TILE + aside * 0.9 + sway * 0.4, 58, 57 * TILE], wide ? 0.4 : 0.62);
}

// The town as the light and the weather need it: nobody is out tonight.
export const quietTown = (town) => ({ ...town, phase: 'menu', player: EYE, flares: [] });

export const inYard = (town) => alive(town).filter((id) => town.phase !== 'night' || id !== town.player.survivor);

export function drawYard(pen, mark, town, time) {
  for (const id of inYard(town)) {
    const { x, y, at } = PLACES[id];
    // They shift from foot to foot in the cold.
    const angle = Math.atan2(at[1] - y, at[0] - x) + Math.sin(time * 0.6 + x * 7) * 0.12;
    const body = { survivor: id, x: x * TILE, y: y * TILE, angle, mode: 'walk', moving: false, walked: 0, light: id === 'viktor' };
    drawSurvivor(pen, body, time + x);
    shadowUnder(mark, body);
  }
}
