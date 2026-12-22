// How far away a survivor's footsteps can be heard.
import { MOVE, SURVIVORS } from './config.js';

export function footstepRange(player) {
  if (!player.moving) return 0;
  return MOVE[player.mode].noise * SURVIVORS[player.survivor].noise;
}
