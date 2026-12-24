// Listens to what happens in the town and plays it. Like the drawing, it
// only looks at the state and never changes it.
import { BITE, HEARING, MOVE, OLD_SELF, SOUND, SURVIVORS, TILE } from './config.js';
import { hear } from './hearing.js';
import { GROUND } from './map.js';
import { createMusic } from './play-music.js';
import { sky } from './sky.js';
import { createSounds } from './sounds.js';

const KEY = 'seven-empty-seats-sound';
// Some want to hear the zombies and nothing else.
const MODES = ['on', 'no music', 'off'];

export function createAudio(map) {
  let ctx = null; // browsers allow sound only after a first key or click
  let sounds;
  let master;
  let wind;
  let music;
  let mode = readMode();
  let voices = [];
  const steps = new Map(); // how far each zombie had walked at its last step
  const moans = new Map(); // seconds until each one moans
  let untilBeat = 0;
  let untilWork = 0;
  let untilEngine = 0;
  let wasHeld = false;
  let before = '';

  function start() {
    if (ctx) return;
    const Context = window.AudioContext ?? window.webkitAudioContext;
    if (!Context) return;
    ctx = new Context();
    const limit = ctx.createDynamicsCompressor(); // many sounds at once stay bearable
    limit.threshold.value = -14;
    limit.ratio.value = 8;
    master = ctx.createGain();
    master.gain.value = mode === 'off' ? 0 : SOUND.volume;
    master.connect(limit).connect(ctx.destination);
    sounds = createSounds(ctx);
    wind = sounds.wind(master);
    music = createMusic(ctx, master);
  }

  // From the player, or the town as a whole
  function play(name, options = {}, level = 1, delay = 0) {
    if (!ctx) return;
    const out = ctx.createGain();
    out.gain.value = level;
    out.connect(master);
    sounds[name](out, ctx.currentTime + delay, options);
    setTimeout(() => out.disconnect(), (delay + 6) * 1000);
  }

  // From a place in the town
  function playAt(town, name, x, y, range, delay = 0, level = 1) {
    if (!ctx) return;
    const { volume, pan, muffled } = hear(map, town.player, x, y, range);
    voices = voices.filter((until) => until > ctx.currentTime);
    if (volume < 0.01 || voices.length >= SOUND.voices) return;
    voices.push(ctx.currentTime + delay + 1);
    const wall = ctx.createBiquadFilter();
    wall.type = 'lowpass';
    wall.frequency.value = muffled ? 520 : 9000;
    const side = ctx.createStereoPanner();
    side.pan.value = pan;
    const out = ctx.createGain();
    out.gain.value = volume * level;
    wall.connect(side).connect(out).connect(master);
    sounds[name](wall, ctx.currentTime + delay, {});
    setTimeout(() => out.disconnect(), (delay + 4) * 1000);
  }

  const inside = ({ x, y }) => {
    const ground = map.ground[Math.floor(y / TILE) * map.width + Math.floor(x / TILE)];
    return ground === GROUND.FLOOR || ground === GROUND.STAIRS;
  };

  function playEvent(town, event) {
    const { player } = town;
    const { x, y } = event;
    if (event.type === 'noise') {
      if (event.source === 'step') {
        const effort = Math.min(1, event.range / (MOVE.run.noise * 1.1));
        play(inside(player) ? 'floorStep' : 'snowStep', { effort });
      } else if (event.source === 'gun') playAt(town, 'gun', x, y, HEARING.gun);
      else if (['call'].includes(event.source)) playAt(town, 'groan', x, y, HEARING.alert);
      else if (['bell', 'alarm', 'machine'].includes(event.source)) playAt(town, event.source, x, y, HEARING[event.source]);
      else if (['door', 'smash', 'bash', 'snap', 'glass', 'flare'].includes(event.source)) playAt(town, event.source, x, y, HEARING.doors);
    } else if (event.type === 'stir') {
      if (!OLD_SELF[town.zombies.find((z) => z.id === event.id)?.was]?.silent) playAt(town, 'stir', x, y, HEARING.shuffle);
    } else if (event.type === 'alert') playAt(town, 'groan', x, y, HEARING.alert, Math.random() * 0.25);
    else if (event.type === 'lunge') {
      const gap = (z) => Math.hypot(z.x - x, z.y - y);
      const who = town.zombies.filter((z) => z.state === 'lunge').sort((a, b) => gap(a) - gap(b))[0];
      playAt(town, OLD_SELF[who?.was]?.silent ? 'lungeSilent' : 'snarl', x, y, HEARING.alert);
    } else if (event.type === 'shove') play(player.turned && !SURVIVORS[player.survivor].turned.silent ? 'swing' : 'shove');
    else if (event.type === 'time') play('hour', { strikes: Math.max(1, Math.round(event.left / 60)) });
    else if (event.type === 'took' || event.type === 'keepsake' || event.type === 'delivered') play('found');
    else if (event.type === 'trap-set') play('unlocked');
    else if (event.type === 'trap-taken') play('chain');
    else if (['fitted', 'find', 'bandaged', 'throw', 'bottle', 'light', 'grab', 'bite', 'turned', 'unlocked', 'found', 'nothing', 'dropped'].includes(event.type)) play(event.type);
    else if (event.type === 'gate-broken') playAt(town, 'smash', (map.gate.x + 2) * TILE, map.gate.y * TILE, HEARING.gun);
    else if (event.type === 'engine' && event.state === 'stalled') playAt(town, 'stall', ...busAt, HEARING.gun);
    else if (event.type === 'aim') playAt(town, 'aim', map.guard.x, map.guard.y, HEARING.gun);
  }

  // Dragging feet and moans, for everyone close enough
  function playZombies(town, dt) {
    for (const zombie of town.zombies) {
      const last = steps.get(zombie.id);
      if (last === undefined || zombie.walked < last) steps.set(zombie.id, zombie.walked);
      const wait = (moans.get(zombie.id) ?? 1 + Math.random() * SOUND.moanCalm) - dt;
      moans.set(zombie.id, wait);
      const stepped = zombie.walked - steps.get(zombie.id) > SOUND.stride;
      if (stepped) steps.set(zombie.id, zombie.walked);
      if (OLD_SELF[zombie.was]?.silent || zombie.state === 'down') continue;
      if (stepped) playAt(town, 'drag', zombie.x, zombie.y, HEARING.shuffle);
      if (wait > 0) continue;
      const busy = ['hunt', 'look', 'track', 'caught'].includes(zombie.state);
      moans.set(zombie.id, (0.5 + Math.random()) * (busy ? SOUND.moanBusy : SOUND.moanCalm));
      playAt(town, 'moan', zombie.x, zombie.y, HEARING.moan);
    }
  }

  const busAt = [(map.busFront.x + 1.5) * TILE, map.busFront.y * TILE];
  function playEngine(town, dt) {
    untilEngine -= dt;
    if (!['running', 'ready'].includes(town.escape?.engine) || untilEngine > 0) return;
    untilEngine = 0.42;
    playAt(town, 'engine', ...busAt, HEARING.gun, 0, 0.6);
  }

  // Whatever E is being held for
  function playWork(town, dt) {
    const { work, survivor } = town.player;
    untilWork -= dt;
    if (!work || untilWork > 0) return;
    untilWork = 0.28;
    if (work.job === 'steal') play('cloth');
    else if (['gate', 'brace', 'trap'].includes(work.job)) play('chain');
    else if (['start', 'restart'].includes(work.job)) play('crank');
    else if (!town.doors.some((d) => d.id === work.job)) play('rummage');
    else if (SURVIVORS[survivor].locks) play('pick');
  }

  function playHeart(player, dt) {
    untilBeat -= dt;
    if (untilBeat > 0 || player.turned || (!player.bitten && !player.grab)) return;
    const gone = player.bitten ? 1 - Math.max(0, player.bitten.left) / BITE.time : 0.5;
    untilBeat = player.grab ? 0.42 : 1.15 - gone * 0.65;
    play('heartbeat', { strength: gone });
  }

  function playPhase(town) {
    const phase = `${town.seed}-${town.night}-${town.phase}`;
    if (phase === before) return;
    const first = before === '';
    before = phase;
    if (first) return; // the page has just been opened
    if (town.phase === 'choose') return;
    if (town.phase === 'night') play('leave');
    else if (town.phase === 'report' && town.report.outcome !== 'stayed') play(town.report.outcome === 'home' ? 'home' : 'lost');
    else if (town.phase === 'over') play(town.result === 'won' ? 'won' : 'lost');
  }

  // silent: a pause, or a menu nobody looks at
  function update(town, events, dt, { silent, inMenu }) {
    if (!inMenu) playPhase(town);
    if (!ctx) return;
    if (silent && ctx.state === 'running') ctx.suspend();
    if (!silent && ctx.state === 'suspended') ctx.resume();
    if (silent) return;
    music.update(town, inMenu, dt, mode === 'on');
    const night = town.phase === 'night' && !inMenu;
    const level = !night ? SOUND.wind * 0.5 : inside(town.player) ? SOUND.wind * 0.25 : SOUND.wind;
    wind.setTargetAtTime(Math.min(1, level * (night ? 0.75 + sky(town).wind * 0.25 : 1)), ctx.currentTime, 0.4);
    if (!night) return;
    for (const event of events) playEvent(town, event);
    playZombies(town, dt);
    playWork(town, dt);
    playEngine(town, dt);
    playHeart(town.player, dt);
    // Breaking free has no event of its own.
    const held = Boolean(town.player.grab);
    if (wasHeld && !held && !events.some((e) => e.type === 'bite' || e.type === 'turned')) play('shove');
    wasHeld = held;
  }

  function toggle() {
    mode = MODES[(MODES.indexOf(mode) + 1) % MODES.length];
    if (master) master.gain.setTargetAtTime(mode === 'off' ? 0 : SOUND.volume, ctx.currentTime, 0.02);
    try {
      localStorage.setItem(KEY, mode);
    } catch { /* the choice just isn't remembered */ }
  }

  return { start, update, toggle, mode: () => mode, suspend: () => ctx?.suspend() };
}

function readMode() {
  try {
    const kept = localStorage.getItem(KEY);
    return MODES.includes(kept) ? kept : 'on';
  } catch {
    return 'on';
  }
}
