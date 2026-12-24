// Turns the notes of music.js into sound. Every instrument is made here.
import { MUSIC } from './config.js';
import { compose, follow, moodOf, stepTime, tensionOf } from './music.js';

const AHEAD = 0.2; // seconds written before they are heard
const pitch = (note) => 440 * 2 ** ((note - 69) / 12);

export function createMusic(ctx, output) {
  const out = ctx.createGain();
  out.gain.value = 0;
  const room = createRoom(ctx);
  out.connect(output);
  room.output.connect(out);
  // After turning, everything is heard as if through a wall.
  const tone = ctx.createBiquadFilter();
  tone.type = 'lowpass';
  tone.frequency.value = 5000;
  tone.connect(out);
  tone.connect(room.input);

  let step = 0;
  let next = 0;
  let tension = 0;
  let mood = '';

  function voice(level, at, length, attack, release) {
    const gain = ctx.createGain();
    gain.gain.setValueAtTime(0, at);
    gain.gain.linearRampToValueAtTime(level, at + attack);
    gain.gain.setValueAtTime(level, at + Math.max(attack, length));
    gain.gain.exponentialRampToValueAtTime(level * 0.001, at + Math.max(attack, length) + release);
    gain.gain.linearRampToValueAtTime(0, at + Math.max(attack, length) + release + 0.02);
    gain.connect(tone);
    return gain;
  }

  function wave(type, hertz, at, until, to, detune = 0) {
    const one = ctx.createOscillator();
    one.type = type;
    one.frequency.value = hertz;
    one.detune.value = detune;
    one.connect(to);
    one.start(at);
    one.stop(until);
    return one;
  }

  const PLAY = {
    pad(note, at, length, level) {
      const gain = voice(level * 0.05, at, length * 0.75, length * 0.35, length * 0.8);
      const soft = ctx.createBiquadFilter();
      soft.type = 'lowpass';
      soft.frequency.value = 520;
      soft.connect(gain);
      for (const detune of [-7, 6]) wave('sawtooth', pitch(note), at, at + length * 1.6 + 0.1, soft, detune);
    },
    pluck(note, at, length, level) {
      const gain = voice(level * 0.13, at, 0.01, 0.006, 1.7);
      wave('triangle', pitch(note), at, at + 1.8, gain);
      const over = voice(level * 0.035, at, 0.01, 0.004, 0.5);
      wave('sine', pitch(note + 12) * 1.003, at, at + 0.6, over);
    },
    bow(note, at, length, level) {
      const gain = voice(level * 0.09, at, length * 0.85, Math.min(0.16, length * 0.3), 0.3);
      const body = ctx.createBiquadFilter();
      body.type = 'lowpass';
      body.frequency.value = 900;
      body.connect(gain);
      const end = at + length + 0.5;
      const string = wave('sawtooth', pitch(note), at, end, body);
      const sway = ctx.createGain();
      sway.gain.setValueAtTime(0, at);
      sway.gain.linearRampToValueAtTime(9, at + length * 0.7); // cents
      sway.connect(string.detune);
      wave('sine', 5.2, at, end, sway);
    },
    bass(note, at, length, level) {
      const gain = voice(level * 0.2, at, length * 0.3, 0.008, length * 0.6 + 0.1);
      wave('triangle', pitch(note), at, at + length + 0.3, gain);
    },
    drum(note, at, length, level) {
      const gain = voice(level * 0.32, at, 0.02, 0.004, 0.24);
      const skin = wave('sine', pitch(note) * 1.9, at, at + 0.32, gain);
      skin.frequency.setValueAtTime(pitch(note) * 1.9, at);
      skin.frequency.exponentialRampToValueAtTime(pitch(note) * 0.8, at + 0.16);
    },
    shiver(note, at, length, level) {
      const gain = voice(level * 0.03, at, length * 0.8, length * 0.4, length * 0.4);
      const shake = ctx.createGain();
      shake.gain.value = 0.5;
      shake.connect(gain);
      const end = at + length * 1.3;
      const depth = ctx.createGain();
      depth.gain.value = 0.5;
      depth.connect(shake.gain);
      wave('sine', 11, at, end, depth);
      for (const detune of [-5, 5]) wave('triangle', pitch(note), at, end, shake, detune);
    },
  };

  return {
    // Writes the steps that are due. playing false lets it fade out.
    update(town, inMenu, dt, playing = true) {
      const now = ctx.currentTime;
      const heard = moodOf(town, inMenu);
      out.gain.setTargetAtTime(playing ? MUSIC.volume[heard] : 0, now, 0.3);
      if (heard !== mood) {
        // The theme starts from its beginning with every new mood, and after a
        // night it lets the bells of the morning ring first.
        const morning = ['home', 'lost', 'won'].includes(heard) && !['', 'menu', 'home', 'lost'].includes(mood);
        mood = heard;
        step = 0;
        next = now + (morning ? MUSIC.morning : 0.05);
        tone.frequency.setTargetAtTime(mood === 'turned' ? 420 : 5000, now, 0.4);
      }
      tension = inMenu ? 0 : follow(tension, tensionOf(town), dt);
      if (next < now) next = now + 0.05; // after a slow frame
      while (next < now + AHEAD) {
        const time = stepTime(mood, tension, town);
        if (playing) for (const { voice: name, note, steps, level } of compose(mood, tension, step)) PLAY[name](note, next, steps * time, level);
        step++;
        next += time;
      }
    },
  };
}

// The echo of a cold, empty town
function createRoom(ctx) {
  const seconds = 2.6;
  const buffer = ctx.createBuffer(2, Math.ceil(ctx.sampleRate * seconds), ctx.sampleRate);
  for (let side = 0; side < 2; side++) {
    const data = buffer.getChannelData(side);
    for (let i = 0; i < data.length; i++) data[i] = (Math.random() * 2 - 1) * (1 - i / data.length) ** 3.2;
  }
  const room = ctx.createConvolver();
  room.buffer = buffer;
  const wet = ctx.createGain();
  wet.gain.value = 0.35;
  room.connect(wet);
  return { input: room, output: wet };
}
