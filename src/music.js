// What the music plays, without playing it. One theme in 7/8 (2 + 2 + 3)
// runs through the whole game, and each mood does something else with it.
//
// compose() gives the notes of one step, an eighth:
// { voice, note, steps, level }, where note is a MIDI number.
import { BITE, MUSIC, OLD_SELF } from './config.js';

export const BAR = 7;
export const BARS = 8;

// [note, how many steps] for each bar, in D minor
const THEME = [
  [[69, 3], [65, 2], [64, 2]], [[62, 5], [64, 2]], [[65, 3], [67, 2], [69, 2]], [[64, 7]],
  [[70, 3], [69, 2], [67, 2]], [[69, 3], [65, 2], [62, 2]], [[64, 2], [65, 2], [61, 3]], [[62, 7]],
];
const CHORDS = { d: [50, 57, 65], b: [46, 53, 62], a: [45, 52, 61], g: [43, 55, 58], e: [51, 55, 58] };
const HARMONY = ['d', 'd', 'b', 'a', 'g', 'd', 'a', 'd'];
const DARK = ['d', 'd', 'e', 'e', 'd', 'd', 'e', 'd']; // the chord a half step up never lets go
// The same theme in D major, for those who got out
const BRIGHT = { 65: 66, 70: 71, 53: 54, 58: 59, 46: 47 };
const brighten = (note) => BRIGHT[note] ?? note;

// What is played now: menu, home, night, bitten, turned, siege, won or lost.
export function moodOf(town, inMenu = false) {
  if (inMenu) return 'menu';
  if (town.phase === 'over') return town.result === 'won' ? 'won' : 'lost';
  if (town.phase === 'report') return ['home', 'stayed'].includes(town.report.outcome) ? 'home' : 'lost';
  if (town.phase !== 'night') return 'home';
  if (town.player.turned) return 'turned';
  if (town.escape && town.escape.engine !== 'off') return 'siege';
  return town.player.bitten ? 'bitten' : 'night';
}

// 0 while nothing is after you, 1 with several of them close. Whoever makes
// no sound is not in the music either.
export function tensionOf(town) {
  const { player, phase, zombies } = town;
  if (phase !== 'night' || player.turned) return 0;
  if (player.grab) return 1;
  const near = zombies.filter((z) => ['hunt', 'lunge', 'track'].includes(z.state) && !OLD_SELF[z.was]?.silent)
    .map((z) => 1 - Math.hypot(z.x - player.x, z.y - player.y) / MUSIC.range).filter((n) => n > 0);
  return Math.min(1, near.reduce((sum, n) => sum + n, 0) * MUSIC.perZombie);
}

// It rises quickly and lets go slowly.
export const follow = (now, target, dt) => now + (target - now) * (1 - Math.exp(-dt / (target > now ? MUSIC.rise : MUSIC.fall)));

// Seconds for one step
export function stepTime(mood, tension, town) {
  const { slow, fast } = MUSIC.tempo[mood];
  const hurry = mood === 'bitten' ? Math.max(tension, 1 - Math.max(0, town.player.bitten?.left ?? 0) / BITE.time) : tension;
  return slow + (fast - slow) * Math.min(1, hurry);
}

export function compose(mood, tension, step, roll = Math.random) {
  const bar = Math.floor(step / BAR) % BARS;
  return PLAY[mood]({ bar, at: step % BAR, tension, roll });
}

// The note of the theme that starts here, if there is one
function themeAt(bar, at) {
  let start = 0;
  for (const [note, steps] of THEME[bar]) {
    if (start === at) return { note, steps };
    start += steps;
  }
  return null;
}

const pad = (bar, at, chords, level) => (at === 0 ? CHORDS[chords[bar]].map((note) => ({ voice: 'pad', note, steps: BAR, level })) : []);
const sing = (voice, bar, at, up, level) => {
  const one = themeAt(bar, at);
  return one ? [{ voice, note: one.note + up, steps: one.steps, level }] : [];
};

// Drums and a low string that come in as they come closer
function chase({ bar, at, tension }, chords) {
  if (tension < 0.12) return [];
  const root = CHORDS[chords[bar]][0] - 12;
  const notes = [];
  if (at === 0) notes.push({ voice: 'drum', note: 38, steps: 1, level: 0.5 + tension * 0.5 });
  if (at === 0 || at === 2 || at === 4) notes.push({ voice: 'bass', note: root, steps: 2, level: 0.45 + tension * 0.55 });
  if (tension > 0.45 && (at === 4 || at === 6)) notes.push({ voice: 'drum', note: 36, steps: 1, level: tension * 0.6 });
  if (tension > 0.6 && at % 2 === 1) notes.push({ voice: 'bass', note: root + 12, steps: 1, level: tension * 0.45 });
  if (tension > 0.75 && at === 0) notes.push({ voice: 'shiver', note: bar % 2 ? 82 : 81, steps: BAR, level: tension - 0.5 });
  return notes;
}

const PLAY = {
  menu: ({ bar, at }) => [...pad(bar, at, HARMONY, 0.8), ...sing('pluck', bar, at, 0, 0.9),
    ...(at === 0 ? [{ voice: 'bass', note: CHORDS[HARMONY[bar]][0] - 12, steps: BAR, level: 0.4 }] : [])],

  // At the school: half of the theme, as if someone hummed it
  home: ({ bar, at }) => [...pad(bar, at, HARMONY, 0.55), ...(bar < 4 ? sing('pluck', bar, at, 0, 0.5) : [])],

  // Outside: cold air, and now and then a few notes of it from far away
  night: (now) => {
    const { bar, at, tension, roll } = now;
    const lonely = tension < 0.12 && at < 4 && roll() < 0.22 ? sing('pluck', bar, at, 12, 0.3) : [];
    return [...(bar % 2 === 0 ? pad(bar, at, tension > 0.12 ? DARK : HARMONY, 0.4) : []), ...lonely, ...chase(now, DARK)];
  },

  // A lament on one low string
  bitten: (now) => [...pad(now.bar, now.at, DARK, 0.6), ...sing('bow', now.bar, now.at, -12, 0.75), ...chase(now, DARK)],

  // What is left of it: the theme backwards, far too low
  turned: ({ bar, at }) => [...(at === 0 && bar % 2 === 0 ? [38, 39].map((note) => ({ voice: 'pad', note, steps: BAR * 2, level: 0.7 })) : []),
    ...(at === 0 ? [{ voice: 'bow', note: THEME[BARS - 1 - bar][0][0] - 24, steps: BAR, level: 0.5 }] : [])],

  // The last night: everything at once
  siege: (now) => [...pad(now.bar, now.at, HARMONY, 0.6), ...sing('bow', now.bar, now.at, 0, 0.55),
    ...chase({ ...now, tension: Math.max(0.7, now.tension) }, HARMONY)],

  won: ({ bar, at }) => PLAY.menu({ bar, at }).map((n) => ({ ...n, note: brighten(n.note) })),

  lost: ({ bar, at }) => [...(bar % 4 === 0 ? pad(0, at, HARMONY, 0.5) : []), ...(bar < 2 ? sing('pluck', bar, at, 0, 0.35) : [])],
};
