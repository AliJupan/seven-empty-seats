// Every balance number lives here. Distances are in world pixels, times in
// seconds, speeds in pixels per second. One map tile is TILE pixels wide.
export const TILE = 32;

export const MOVE = {
  sneak: { speed: 45, noise: 35 },
  walk: { speed: 85, noise: 130 },
  run: { speed: 160, noise: 330 },
  windowSpeed: 0.3, // share of normal speed while climbing through a window
};

// speed and noise multiply the MOVE numbers above.
export const SURVIVORS = {
  boris: { name: 'Boris', job: 'butcher', speed: 0.85, noise: 1, radius: 14, climbs: false },
  dani: { name: 'Dani', job: 'courier', speed: 1.18, noise: 1.35, radius: 11, climbs: true },
  teo: { name: 'Teo', job: 'thief', speed: 1, noise: 0.55, radius: 9, climbs: true },
};

export const LIGHT = {
  flashlightRange: 400,
  flashlightHalfAngle: 0.42, // radians
  nearRange: 105, // what you can make out around you without the beam
  outdoorDark: 0.8, // 0 is daylight, 1 is black
  indoorDark: 0.96,
};

// World height shown on screen, the same for every window size.
export const VIEW_HEIGHT = 620;

// Longest time one frame may simulate, so a slow frame can't skip ahead.
export const MAX_FRAME = 0.1;
