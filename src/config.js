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
// weight: share of a bump that moves the zombie instead of the survivor.
// shove: how many zombies one shove hits, how long they stay down, and
// if not the usual, how far to the sides it reaches and how soon the next can follow.
// breakFree: shoves needed to escape a grab, or null if they can't.
// heavySpeed: share of normal speed while carrying a heavy part.
// locks: how long and how loudly they open a lock, or null to smash it.
// throws: how far, how loud the throw itself is, and whether they can run.
// brace: share of a blow that still hurts the gate while they lean on it,
// and how fast they mend it. engine: time they need for work on the bus.
// search: share of the usual time they need for a crate.
// turned: what they can do as a zombie. doorHits: blows to break a door.
// extraHands: more shoves needed for each further zombie holding on.
export const SURVIVORS = {
  boris: { name: 'Boris', job: 'butcher', speed: 0.85, noise: 1, radius: 14, climbs: false,
    weight: 0.9, shove: { hits: 9, down: 3, halfAngle: Math.PI, cooldown: 0.7 }, breakFree: 7, extraHands: 2, heavySpeed: 0.95, locks: null,
    throws: { range: 460, noise: 90, running: false }, brace: { force: 0.1, repair: 2 }, engine: 1.2,
    turned: { speed: 50, sprint: null, doorHits: 1, silent: false } },
  dani: { name: 'Dani', job: 'courier', speed: 1.18, noise: 1.35, radius: 11, climbs: true, search: 0.6,
    weight: 0.5, shove: { hits: 2, down: 2.2 }, breakFree: 8, extraHands: 2, heavySpeed: 0.6, locks: null,
    throws: { range: 340, noise: 90, running: true }, brace: { force: 0.35, repair: 1 }, engine: 1,
    turned: { speed: 50, sprint: 130, doorHits: 4, silent: false } },
  teo: { name: 'Teo', job: 'thief', speed: 1, noise: 0.55, radius: 9, climbs: true,
    weight: 0.3, shove: { hits: 1, down: 1.2 }, breakFree: null, extraHands: 0, heavySpeed: 0.8, locks: { time: 3, noise: 0 },
    throws: { range: 300, noise: 0, running: false }, brace: { force: 0.5, repair: 0.7 }, engine: 0.5,
    turned: { speed: 50, sprint: null, doorHits: 4, silent: true } },
  // bullets: in her gun each night
  elena: { name: 'Elena', job: 'police officer', speed: 1, noise: 1, radius: 11, climbs: true,
    weight: 0.5, shove: { hits: 2, down: 2.4 }, breakFree: 8, extraHands: 2, heavySpeed: 0.8, locks: null, bullets: 3,
    throws: { range: 340, noise: 90, running: false }, brace: { force: 0.3, repair: 1.2 }, engine: 1,
    turned: { speed: 50, sprint: null, doorHits: 4, silent: false, armor: 0.25 } },
  viktor: { name: 'Viktor', job: 'mechanic', speed: 0.9, noise: 1.1, radius: 12, climbs: true,
    weight: 0.7, shove: { hits: 2, down: 2.2 }, breakFree: 8, extraHands: 2, heavySpeed: 0.9, locks: { time: 5, noise: 190 },
    throws: { range: 340, noise: 90, running: false }, brace: { force: 0.25, repair: 2.4 }, engine: 0.35,
    turned: { speed: 50, sprint: null, doorHits: 2, silent: false, clears: true } },
  // bandages: their own, each night. bandageBonus: extra seconds from one
  mira: { name: 'Mira', job: 'nurse', speed: 1, noise: 0.85, radius: 10, climbs: true,
    weight: 0.4, shove: { hits: 1, down: 2 }, breakFree: 9, extraHands: 2, heavySpeed: 0.8, locks: null, bandages: 1, bandageBonus: 45,
    throws: { range: 300, noise: 90, running: false }, brace: { force: 0.45, repair: 0.8 }, engine: 1,
    turned: { speed: 50, sprint: null, doorHits: 4, silent: false, extraTime: 40 } },
  // calm: the bite clock never runs faster. grabTime: extra seconds to break free
  petrov: { name: 'Mr. Petrov', job: 'retired teacher', speed: 0.75, noise: 0.7, radius: 11, climbs: false,
    weight: 0.5, shove: { hits: 1, down: 2 }, breakFree: 9, extraHands: 2, heavySpeed: 0.95, locks: null, calm: true, grabTime: 0.3,
    throws: { range: 300, noise: 90, running: false }, brace: { force: 0.45, repair: 0.8 }, engine: 0.9,
    turned: { speed: 42, sprint: null, doorHits: 4, silent: false, swingNoise: 700 } },
  // senses: how far she feels zombies through walls
  ana: { name: 'Ana', job: 'radio operator', speed: 1, noise: 0.85, radius: 10, climbs: true,
    weight: 0.4, shove: { hits: 1, down: 2 }, breakFree: 9, extraHands: 2, heavySpeed: 0.8, locks: null, senses: 460,
    throws: { range: 300, noise: 90, running: false }, brace: { force: 0.45, repair: 0.8 }, engine: 0.9,
    turned: { speed: 50, sprint: null, doorHits: 4, silent: false } },
};

export const PARTS = {
  fuel: { name: 'fuel can', heavy: true },
  chains: { name: 'snow chains', heavy: false, plural: true },
  keys: { name: 'bus keys', heavy: false, plural: true },
  battery: { name: 'battery', heavy: false },
  belt: { name: 'engine belt', heavy: false },
};
export const PARTS_NEEDED = 5;

export const NIGHT = {
  count: 8, // to find the parts
  pass: 10, // snow closes the pass after this night
  rest: 3, // nights between two trips of the same person
  restWithoutPetrov: 4,
  roam: 600, // zombies further than this from their place drift back by day
  length: 270,
  dawn: 60, // the sky brightens for this long before sunrise
  warnings: [120, 60, 20], // seconds left
  gateReach: 26,
  gateTime: 0.8, // holding E, so nobody goes home by accident
  clearGate: 420, // zombies start each night at least this far away
  scatter: 1100, // on the last night, at least this far
  clearGateAlone: 290, // without Dani to lead them off
};

// amid: the crate the horde stands around is broken open already. That is
// just enough time for someone who has shoved all of them over.
export const SEARCH = { time: 4, amid: 2.5, reach: 20, pickUpReach: 24 };

export const THROW = {
  atStart: 1, // bottles in hand each night
  most: 3,
  inTown: 26,
  apart: 220,
  pickUp: 12,
  shortest: 60,
  speed: 520,
  noise: 450, // where it breaks
};

// What changes from game to game
export const LAYOUT = {
  crates: 3, // in each place
  hordePart: 0.5, // chance that the market's part is in the crate the horde stands around
  fullLocked: 2, // locked apartments with a crate
  emptyLocked: 1, // and without one
  hallLocked: 0.5, // chance that one of the two hall doors is locked
  gasLocked: 0.35,
  cellsLocked: 1,
  pharmacyLocked: 0.5,
  blocks: 3, // streets
  clearReach: 34, // for Viktor's old self to break a barrier
};

export const FINDS = {
  // Shared out over the crates without a part
  crates: ['bandage', 'bandage', 'bandage', 'flare', 'flare', 'flare', 'bottles', 'bottles', 'bottles', null],
  // In the crate the horde stands around, if the part isn't
  horde: 'supplies', // a bandage, a flare and medicine
  bottles: 2,
  bandageTime: 45, // added to the bite clock
  flareTime: 9,
  flareEvery: 0.8, // seconds between its noises
  flareNoise: 620,
  flareRange: 300,
  flareLight: 190,
};

export const DEVICES = {
  reach: 22,
  // The whole town comes to it. delay: before it rings for Mr. Petrov
  bell: { time: 2.5, delay: 18, lasts: 24, every: 2.4, noise: 6500 },
  alarm: { time: 2.5, lasts: 26, every: 1.2, noise: 800 },
  machines: { time: 3, every: 6, noise: 420, near: 1400 },
  medicine: { doses: 3, time: 9, timeMira: 3, adds: 60 },
  codeTime: 1.5, // for Elena, at the door of the police station
};

// How people get along
export const BONDS = {
  searchTime: 5, // to find a hidden object
  nightsForPeace: 2, // at the school together, for Boris and Viktor
  notSpeaking: 1.6, // times longer to fit a part
  borisRepairs: 1.8, // if he takes over from Viktor
  quietDani: 0.8, // share of his noise
  hesitate: 1, // seconds an old self stops before someone it loved
  hesitateScarf: 3,
};

// noise, light and notice multiply how far sound carries, how far the
// flashlight reaches, and from how far it wakes a zombie.
// tracks: seconds a footprint lasts. dark: added to the darkness outdoors.
export const WEATHER = {
  chances: { blizzard: { first: 0.1, more: 0.05 }, clear: { first: 0.36, more: -0.03 } }, // more: for each night
  snow: { noise: 1, light: 1, notice: 1, tracks: 70, oldTracks: true, dark: 0, flakes: 240, wind: 1 },
  blizzard: { noise: 0.7, light: 0.68, notice: 0.7, tracks: 15, oldTracks: false, dark: 0.05, flakes: 900, wind: 6 },
  clear: { noise: 1.15, light: 1.2, notice: 1.2, tracks: 180, oldTracks: true, dark: -0.1, flakes: 25, wind: 0.6 },
};

export const TRACKS = {
  every: 20, // pixels walked between two prints
  reach: 46, // how close a searching zombie must be to find one
  fresh: 40, // seconds during which zombies can follow one
  speed: 40, // slower than sneaking
  sniff: 0.4, // seconds between two looks for prints
  trail: 60, // steps an old self's trail is long
};

// The map in the morning: a point for every so many pixels walked
export const ROUTE = { every: 48 };

export const FOOTSTEP_EVERY = 0.35;

export const ZOMBIE = {
  counts: { market: 12, gas: 4, apartments: 4, police: 5, factory: 13, church: 2, pharmacy: 2, garage: 1, streets: 21 },
  horde: 5, // of those at the market, how many stand around one crate
  hordeRange: 65, // this close to it
  hordeApart: 36, // and at least this far from each other
  hordeLeash: 30, // they come back to their place from further than this
  safeStart: 480, // none closer than this to the school gate at first
  radius: 11,
  wanderSpeed: 18,
  huntSpeed: 100,
  speedSpread: 0.12, // each one is up to this much faster or slower
  searchTime: 6, // how long it feels around where the sound was
  touch: 3, // gap at which even a calm one notices you
  reach: 10, // gap at which a hunting one lunges
  lungeTime: 0.45, // the warning before a grab
  lungeSpeed: 95,
  lungeSlack: 6, // extra gap a lunge still closes
};

// Zombies are blind to everything but a flashlight shining in their face.
export const NOTICE = {
  range: 165,
  time: 0.9, // seconds in the beam before they come
  warning: 0.15, // when they first stir
  facing: 1.7, // radians to each side of where they look
};

// An old self without a part waits near one that is still out there.
export const POST = { near: 70, far: 150, leash: 110 };

// What a turned survivor keeps when you meet them later. Anything not
// listed for one of them comes from "any".
const ANY_OLD_SELF = {
  huntSpeed: ZOMBIE.huntSpeed,
  reach: ZOMBIE.reach,
  lungeTime: ZOMBIE.lungeTime,
  grip: 2, // more shoves needed to break free
  bashForce: 1,
  silent: false,
  shoves: 2, // in a row, to knock them over
  downShare: 0.6, // of the usual time before they get up
};
export const OLD_SELF = {
  boris: { ...ANY_OLD_SELF, reach: 26, lungeTime: 0.6, grip: 4, bashForce: 3 },
  dani: { ...ANY_OLD_SELF, huntSpeed: 121 },
  teo: { ...ANY_OLD_SELF, silent: true, lungeTime: 0.7 },
  elena: { ...ANY_OLD_SELF, grip: 3, downShare: 0.35 },
  viktor: { ...ANY_OLD_SELF, bashForce: 4 },
  mira: { ...ANY_OLD_SELF, shoves: 3, downShare: 0.35 },
  petrov: { ...ANY_OLD_SELF, huntSpeed: 78, calls: 620 },
  ana: { ...ANY_OLD_SELF, senses: 240 },
};
export const CALL_EVERY = 5; // seconds between Petrov's groans while he hunts
// Ana's old self feels anyone who moves near her, also through walls.
export const SENSE = { time: 2, warning: 0.4 };
export const TOUGH = {
  stagger: 1, // seconds the first shove holds them off
  window: 4, // the next shove counts only within this time
  noise: 260, // shoving one is loud
};

export const GUN = {
  range: 460,
  slack: 5, // pixels beside a zombie that still hit
  cooldown: 0.8,
  down: 60, // seconds a shot zombie stays down
  downOldSelf: 12,
  noise: 700,
};

export const STEAL = {
  time: 1.2,
  reach: 24, // gap in pixels
  behind: 1.9, // radians away from where it faces, at least
};

// Hunting traps. The group has only these. each: how many go along at night
export const TRAP = {
  count: 2,
  each: 1,
  setTime: 2.5, // standing still
  reach: 15, // from its middle to the middle of whoever steps in
  apart: 45, // between two of them
  pickUpReach: 20,
  partFalls: 26, // from the trap
  holds: 20,
  holdsOldSelf: 12, // they are tougher
  noise: 320,
};

export const SHOVE = {
  reach: 30,
  halfAngle: 1.0, // radians
  cooldown: 0.9,
  push: 260, // starting speed of a shoved zombie
  noise: 110,
};

export const GRAB = {
  time: 2, // to shove free before it counts as failed
  clearRange: 45, // breaking free also knocks down zombies this close
  safeTime: 1.2, // no new grab right after one ends
};

export const BITE = {
  time: 180, // until you turn
  timeWithoutMira: 120,
  runSpeed: 1.5, // the clock runs this much faster while running
  heldSpeed: 2, // and this much while something holds you
  warnings: [60, 30, 10],
};

export const TURNED = {
  time: 120, // of control
  timeIfKilled: 60,
  waking: 2.2, // the moment of turning, when nothing can be done
  sprintCost: 2, // control runs out this much faster while sprinting
  gateTime: 2.5, // to push a part through, in front of the guard
  swingNoise: 260,
};

export const GUARD = {
  range: 340,
  aim: 1.1, // the warning before a shot
  steady: 0.45, // the last part of it, when the aim no longer follows
  reload: 1.8,
  cost: 40, // seconds of control lost to a hit
  noise: 500,
};

// Elena covers whoever comes home.
export const COVER = {
  bullets: 3, // each night
  range: 330, // from the guard to the zombie
  near: 420, // from the gate to the survivor
  every: 2.2,
  down: 9,
};

export const DOOR = {
  reach: 30,
  useNoise: 50,
  smashHits: 3,
  smashEvery: 0.7,
  smashNoise: 340,
  thin: { smashHits: 2, smashNoise: 190 }, // the doors of the apartments
  strength: 9, // zombie hits before it breaks
  bashEvery: 0.9,
  bashNoise: 150,
  detour: 10, // tiles a zombie walks around rather than break a door
};

// How far away you hear zombies you can't see.
export const HEARING = { shuffle: 300, moan: 420, alert: 900, doors: 1100, gun: 2200, bell: 7000, alarm: 2600, machine: 900 };

export const SOUND = {
  volume: 0.8,
  wind: 0.05,
  voices: 14, // sounds from the town at once, so a horde doesn't become a roar
  stride: 24, // pixels between a zombie's steps
  moanCalm: 9, // seconds between moans, about
  moanBusy: 2.6, // while it hunts or searches
};

export const MUSIC = {
  volume: { menu: 0.7, home: 0.55, night: 0.34, bitten: 0.34, turned: 0.45, siege: 0.34, won: 0.7, lost: 0.55 }, // never over the zombies
  range: 520, // zombies further away than this don't drive it
  perZombie: 0.75, // how much one of them right beside you adds
  rise: 1, // seconds until it has caught up with danger
  fall: 6, // and until it has let go
  morning: 3, // seconds of quiet after a night
  // Seconds for an eighth, calm and at its worst
  tempo: { menu: { slow: 0.34, fast: 0.34 }, home: { slow: 0.38, fast: 0.38 }, night: { slow: 0.4, fast: 0.2 },
    bitten: { slow: 0.4, fast: 0.24 }, turned: { slow: 0.55, fast: 0.55 }, siege: { slow: 0.24, fast: 0.2 },
    won: { slow: 0.3, fast: 0.3 }, lost: { slow: 0.5, fast: 0.5 } },
};

export const ESCAPE = {
  fitTime: 4,
  startTime: 3,
  restartTime: 3,
  driveTime: 1,
  reach: 26, // to the front of the bus
  warmTime: 75, // before the bus can leave
  stallsAt: [20, 40, 58], // seconds of warming at which the engine dies
  gate: 115, // zombie hits before it breaks
  gateWithoutBoris: 85,
  notesTime: 3, // times longer to fit a part without Viktor
  noise: 2600, // most of the town, but not the far east
  noiseEvery: 5, // a bottle can lead them off for this long at most
};

export const LIGHT = {
  flashlightRange: 400,
  flashlightHalfAngle: 0.42, // radians
  nearRange: 105, // what you can make out around you without the beam
  dawnDark: 0.4, // outdoors at sunrise
  outdoorDark: 0.76, // 0 is daylight, 1 is black
  indoorDark: 0.96,
  glareRange: 900, // how far away the school hurts a zombie's eyes
};

// Where the camera hangs. You must see at least as far as danger can start,
// so a wider window shows more, and nothing shows less than about 300 pixels
// of ground on any side of you.
export const CAMERA = {
  pitch: 1.0, // radians down from the horizon
  away: 1010,
  tall: 0.295, // half the opening angle, as a tangent
  ahead: 14, // it looks this far below you, because the lower half shows less
  margin: 60, // of the forest at the sides
  top: 250, // closest to the upper and lower edge of the map that it goes
  bottom: 190,
  aimHeight: 20, // the mouse points at hands, not at feet
  near: 40,
  far: 5200,
  reach: 2600, // nothing further away is drawn
  opening: 92, // how wide walls open up around you
};

export const SAVE_EVERY = 5; // seconds of play

// Longest time one frame may simulate, so a slow frame can't skip ahead.
export const MAX_FRAME = 0.1;
