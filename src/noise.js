// Sounds, and which zombies hear them. Zombies hunt by sound alone.
import { FOOTSTEP_EVERY, MOVE, OLD_SELF, SURVIVORS } from './config.js';
import { carries } from './sky.js';

export function footstepRange(player) {
  // Other zombies don't care about a zombie's steps.
  if (!player.moving || player.turned) return 0;
  return MOVE[player.mode].noise * SURVIVORS[player.survivor].noise * (player.hush ?? 1);
}

export function makeNoise(town, events, x, y, loudness, source) {
  const range = loudness * carries(town, source);
  events.push({ type: 'noise', x, y, range, source });
  for (const zombie of town.zombies) {
    if (Math.hypot(zombie.x - x, zombie.y - y) > range) continue;
    if (zombie.state === 'idle' && !OLD_SELF[zombie.was]?.silent) events.push({ type: 'alert', x: zombie.x, y: zombie.y });
    if (['idle', 'look', 'track', 'hunt'].includes(zombie.state)) {
      zombie.state = 'hunt';
      zombie.targetX = x;
      zombie.targetY = y;
    }
  }
}

export function updateFootsteps(town, events, dt) {
  const { player } = town;
  player.nextStep = Math.max(0, player.nextStep - dt);
  const range = footstepRange(player);
  if (range === 0 || player.nextStep > 0) return;
  player.nextStep = FOOTSTEP_EVERY;
  makeNoise(town, events, player.x, player.y, range, 'step');
}
