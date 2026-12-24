// Short explanations, each shown once, the first time it is needed.
import { SURVIVORS } from './config.js';
import { inBeam } from './zombies.js';
import { inSight } from './draw-zombies.js';
import { findTarget } from './interact.js';
import { carriedTraps } from './traps.js';

const KEY = 'seven-empty-seats-hints';
const SHOWN = 8; // seconds

// The first that fits is shown, so the most urgent come first.
// urgent: doesn't wait for another hint to finish.
export const HINTS = [
  { id: 'grab', urgent: true, when: ({ player }) => player.grab && SURVIVORS[player.survivor].breakFree,
    text: 'Click as fast as you can to break free. If you fail, it bites.' },
  { id: 'turned', urgent: true, when: ({ player }) => player.turned?.waking <= 0,
    text: 'You are one of them now, and they ignore you. Carry the part closer to the gate, or lead them away with noise.' },
  { id: 'bitten', urgent: true, when: ({ player }) => player.bitten && !player.grab,
    text: 'The clock at the top is all you have left. Bring the part to the gate. Running makes the clock go faster.' },
  { id: 'escape', when: ({ escape }) => escape, text: 'Work at the front of the bus. Then lean on the gate with E to keep it shut, until the engine is warm.' },
  { id: 'hunted', urgent: true, when: near(300, (z) => z.state === 'hunt'),
    text: 'They heard you. Run with Shift, then go quiet and change direction. A bottle (R) sends them somewhere else.' },
  { id: 'track', urgent: true, when: near(320, (z) => z.state === 'track'),
    text: 'It follows your footprints. They only show it the way in deep snow, so walk along a street or through a building.' },
  { id: 'old', when: (town, map) => near(330, (z) => z.was && inSight(map, town.player, z))(town),
    text: 'One of your own. Shove twice in a row to knock them over, or steal from behind if they hold a part.' },
  { id: 'trap', when: (town) => carriedTraps(town).length && town.zombies.some((z) => z.was),
    text: 'You have a trap with you. Hold 5 to set it, step back, and make a noise behind it. One of your own drops its part when it is caught.' },
  { id: 'move', when: () => true, text: 'WASD to move, mouse to look. The top left says where the parts are, and road signs show the way.' },
  { id: 'light', when: ({ player, zombies }) => zombies.some((z) => z.state === 'idle' && inBeam(player, z.x, z.y, 230)),
    text: 'Light shining in a zombie\'s face from close by wakes it. F turns your flashlight off.' },
  { id: 'quiet', when: near(320, (z) => z.state === 'idle'),
    text: 'They hunt by sound. Hold Space to sneak past, and listen for the ripples of those you can\'t see.' },
  { id: 'locked', when: (town, map) => findTarget(town, map)?.door?.state === 'locked',
    text: 'A locked door. Smashing it is heard far away. There may be another way in.' },
  { id: 'device', when: (town, map) => findTarget(town, map)?.kind === 'device',
    text: 'You can use this with E, like everything else. Some people are better at it than others.' },
  { id: 'crate', when: (town, map) => findTarget(town, map)?.kind === 'spot',
    text: 'Hold E to search. You can\'t move while you do, so look around first.' },
  { id: 'part', when: ({ parts }) => parts.some((p) => p.where === 'carried'),
    text: 'Now get back to the school gate and hold E there. Q puts the part down if you need to run.' },
];

function near(range, test) {
  return ({ player, zombies }) => !player.turned && zombies.some((z) => test(z) && Math.hypot(z.x - player.x, z.y - player.y) < range);
}

export function nextHint(town, map, seen) {
  if (town.phase !== 'night') return null;
  return HINTS.find((hint) => !seen.has(hint.id) && hint.when(town, map)) ?? null;
}

export function createHints(element) {
  const seen = new Set(read());
  let current = null;
  let left = -1; // below zero: the pause between two hints

  function update(town, map, dt) {
    if (dt === 0) return;
    left -= dt;
    const next = nextHint(town, map, seen);
    if (next && (left < -1.5 || next.urgent && !current?.urgent)) {
      current = next;
      left = SHOWN;
      seen.add(next.id);
      write([...seen]);
      element.textContent = next.text;
    }
    element.hidden = left <= 0;
    if (left <= 0) current = null;
  }

  const again = () => {
    seen.clear();
    write([]);
  };
  return { update, again };
}

function read() {
  try {
    return JSON.parse(localStorage.getItem(KEY)) ?? [];
  } catch {
    return [];
  }
}

function write(ids) {
  try {
    localStorage.setItem(KEY, JSON.stringify(ids));
  } catch { /* they will just be shown again */ }
}
