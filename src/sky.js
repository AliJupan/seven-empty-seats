// The weather of each night. It follows from the seed and the night alone,
// so it needs no place in the saved town.
import { WEATHER } from './config.js';

// A number from 0 to 1 that is always the same for this game and night
function chance(seed, night) {
  let t = Math.imul(seed ^ (night * 0x9e3779b1), 0x85ebca6b);
  t = Math.imul(t ^ (t >>> 13), 0xc2b2ae35);
  return ((t ^ (t >>> 16)) >>> 0) / 4294967296;
}

// snow, blizzard or clear. The first night is always plain snow.
export function skyName({ seed, night }) {
  if (night === 1) return 'snow';
  const { blizzard, clear } = WEATHER.chances;
  const roll = chance(seed, night);
  if (roll < blizzard.first + blizzard.more * night) return 'blizzard';
  return roll > 1 - Math.max(0, clear.first + clear.more * night) ? 'clear' : 'snow';
}

export const sky = (town) => WEATHER[skyName(town)];

// How far a sound goes tonight. Nothing drowns out the bell and the bus.
export const carries = (town, source) => (['bell', 'engine'].includes(source) ? 1 : sky(town).noise);

export const SKY_TEXT = {
  snow: 'Light snow tonight.',
  blizzard: 'Blizzard tonight. The wind swallows noise, light doesn\'t reach far, and tracks are gone in seconds.',
  clear: 'Clear sky tonight. You see further, but noise carries, light gives you away sooner, and tracks stay.',
};
