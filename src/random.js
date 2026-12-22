// Random numbers that are part of the town state, so a saved town goes on
// exactly as it would have.
export function random(town) {
  town.random = (town.random + 0x6d2b79f5) | 0;
  let t = town.random;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}

export const between = (town, low, high) => low + random(town) * (high - low);
