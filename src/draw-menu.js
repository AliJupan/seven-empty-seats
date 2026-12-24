// Behind the menu: the school yard at night, with the bus waiting. Whoever
// is still alive in this game stands around it, so the yard empties as the
// group does. Someone who is out in town is missing too.
import { TILE } from './config.js';
import { drawSurvivor } from './draw-people.js';
import { alive } from './escape.js';

// In tiles, and what they look at
const PLACES = {
  viktor: { x: 31.3, y: 54.1, at: [31.5, 56] }, // busy with the engine
  boris: { x: 28.7, y: 53.7, at: [31, 55] },
  elena: { x: 26.4, y: 52.4, at: [25, 48] }, // watches the fence
  dani: { x: 33.4, y: 52.6, at: [31, 50] },
  mira: { x: 27.6, y: 56.1, at: [26.6, 57.3] },
  teo: { x: 26.5, y: 57.2, at: [27.8, 56] },
  petrov: { x: 28.9, y: 58.2, at: [27, 57] },
  ana: { x: 28.8, y: 61.2, at: [24, 62] },
};
const EYE = { x: 31.5 * TILE, y: 53.6 * TILE, angle: -Math.PI / 2, light: false, survivor: 'viktor', turned: null };

// The bus to the right of the menu, or in the middle of a narrow window
export function menuSpot(view) {
  const aside = view.width > view.height ? 0.2 : 0;
  return { x: EYE.x - view.width * aside, y: EYE.y + view.height * 0.1 };
}

// The town as the light and the weather need it: nobody is out tonight.
export const quietTown = (town) => ({ ...town, phase: 'menu', player: EYE, flares: [] });

export const inYard = (town) => alive(town).filter((id) => town.phase !== 'night' || id !== town.player.survivor);

export function drawYard(ctx, town, time) {
  for (const id of inYard(town)) {
    const { x, y, at } = PLACES[id];
    // They shift from foot to foot in the cold.
    const angle = Math.atan2(at[1] - y, at[0] - x) + Math.sin(time * 0.6 + x * 7) * 0.12;
    drawSurvivor(ctx, { survivor: id, x: x * TILE, y: y * TILE, angle, moving: false, walked: 0, light: false }, time + x);
  }
}
