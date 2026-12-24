// Every sound in the game, built from tones and noise. There are no sound
// files. Each one is a function of (out, at, options): where it goes, when
// it starts in seconds, and what it should be like.
export function createSounds(ctx) {
  const noise = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
  const samples = noise.getChannelData(0);
  for (let i = 0; i < samples.length; i++) samples[i] = Math.random() * 2 - 1;
  const vary = (value, share = 0.12) => value * (1 + (Math.random() * 2 - 1) * share);

  // Loudness that rises quickly and dies away
  function envelope(out, at, { gain, length, attack = 0.005 }) {
    const node = ctx.createGain();
    node.gain.setValueAtTime(0.0001, at);
    node.gain.exponentialRampToValueAtTime(Math.max(0.0002, gain), at + attack);
    node.gain.exponentialRampToValueAtTime(0.0001, at + Math.max(length, attack + 0.01));
    node.connect(out);
    return node;
  }

  function tone(out, at, { type = 'sine', from, to = from, length, gain, attack }) {
    const source = ctx.createOscillator();
    source.type = type;
    source.frequency.setValueAtTime(from, at);
    source.frequency.exponentialRampToValueAtTime(to, at + length);
    source.connect(envelope(out, at, { gain, length, attack }));
    source.start(at);
    source.stop(at + length + 0.02);
  }

  function hiss(out, at, { filter = 'bandpass', from, to = from, q = 0.8, length, gain, attack }) {
    const source = ctx.createBufferSource();
    source.buffer = noise;
    source.loop = true;
    const shape = ctx.createBiquadFilter();
    shape.type = filter;
    shape.Q.value = q;
    shape.frequency.setValueAtTime(from, at);
    shape.frequency.exponentialRampToValueAtTime(to, at + length);
    source.connect(shape).connect(envelope(out, at, { gain, length, attack }));
    source.start(at, Math.random());
    source.stop(at + length + 0.02);
  }

  // A throat: a rough tone shaped by two hollows, with breath in it
  function voice(out, at, { from, to, length, gain, open = 1, rough = 24 }) {
    const source = ctx.createOscillator();
    source.type = 'sawtooth';
    source.frequency.setValueAtTime(from, at);
    source.frequency.linearRampToValueAtTime(from * 1.12, at + length * 0.3);
    source.frequency.exponentialRampToValueAtTime(to, at + length);
    const rattle = ctx.createOscillator();
    rattle.frequency.value = rough;
    const depth = ctx.createGain();
    depth.gain.value = from * 0.14;
    rattle.connect(depth).connect(source.frequency);
    const mouth = envelope(out, at, { gain, length, attack: length * 0.22 });
    for (const [frequency, share] of [[430, 1], [980, 0.45]]) {
      const hollow = ctx.createBiquadFilter();
      hollow.type = 'bandpass';
      hollow.Q.value = 4;
      hollow.frequency.setValueAtTime(frequency * open, at);
      hollow.frequency.linearRampToValueAtTime(frequency * open * 0.7, at + length);
      const level = ctx.createGain();
      level.gain.value = share * 3;
      source.connect(hollow).connect(level).connect(mouth);
    }
    for (const node of [source, rattle]) {
      node.start(at);
      node.stop(at + length + 0.02);
    }
    hiss(out, at, { from: 900 * open, to: 500, length, gain: gain * 0.25, attack: length * 0.3 });
  }

  const thud = (out, at, gain, pitch = 90) => {
    tone(out, at, { from: pitch, to: pitch * 0.45, length: 0.16, gain });
    hiss(out, at, { filter: 'lowpass', from: 600, to: 150, length: 0.09, gain: gain * 0.6 });
  };
  const click = (out, at, gain, pitch = 2600) => hiss(out, at, { from: pitch, q: 3, length: 0.045, gain: gain * 4, attack: 0.001 });
  const bell = (out, at, pitch, gain, length = 1.6) => {
    for (const [times, share] of [[1, 1], [2.01, 0.4], [2.98, 0.2], [4.2, 0.1]]) {
      tone(out, at, { from: pitch * times, length: length / Math.sqrt(times), gain: gain * share, attack: 0.004 });
    }
  };
  const chord = (out, at, pitches, gain, length, type = 'triangle') => pitches.forEach((pitch, i) => (
    tone(out, at + i * 0.09, { type, from: pitch, length, gain, attack: 0.05 })));

  return {
    // Walking. effort: 0 sneaking to 1 running
    snowStep(out, at, { effort }) {
      const gain = 0.05 + effort * 0.26;
      hiss(out, at, { from: vary(1500), to: 700, q: 0.7, length: 0.07 + effort * 0.03, gain });
      hiss(out, at + 0.045, { from: vary(2600), to: 1300, q: 1, length: 0.06, gain: gain * 0.6 });
      if (effort > 0.4) thud(out, at, 0.12 * effort, 80);
    },
    floorStep(out, at, { effort }) {
      thud(out, at, 0.05 + effort * 0.3, vary(125));
      click(out, at, 0.02 + effort * 0.07, 1200);
    },
    drag(out, at) { // a zombie's foot through the snow
      hiss(out, at, { from: vary(520), to: 900, q: 0.7, length: 0.26, gain: 0.75, attack: 0.09 });
      thud(out, at + 0.2, 0.22, 70);
    },

    // Zombies
    moan: (out, at) => voice(out, at, { from: vary(78, 0.2), to: 58, length: vary(1.3, 0.25), gain: 0.36, open: 0.8, rough: 17 }),
    groan: (out, at) => voice(out, at, { from: vary(98, 0.2), to: 70, length: vary(0.95), gain: 0.42, open: 1.1 }),
    snarl(out, at) {
      voice(out, at, { from: vary(150), to: 95, length: 0.45, gain: 0.7, open: 1.6, rough: 38 });
      hiss(out, at, { from: 1700, to: 700, length: 0.4, gain: 0.16, attack: 0.05 });
    },
    lungeSilent: (out, at) => hiss(out, at, { from: 500, to: 1600, length: 0.4, gain: 0.35, attack: 0.25 }),

    // Fighting
    shove(out, at) {
      hiss(out, at, { from: 500, to: 1400, length: 0.14, gain: 0.3, attack: 0.05 });
      thud(out, at + 0.07, 0.4, 105);
    },
    grab(out, at) {
      thud(out, at, 0.6, 80);
      hiss(out, at, { from: 2400, to: 900, length: 0.2, gain: 0.25 });
      voice(out, at + 0.04, { from: 165, to: 105, length: 0.6, gain: 0.6, open: 1.5, rough: 41 });
    },
    bite(out, at) {
      for (let i = 0; i < 4; i++) hiss(out, at + i * 0.045, { from: vary(1300, 0.4), q: 2, length: 0.05, gain: 0.5 });
      thud(out, at, 0.5, 70);
      chord(out, at + 0.12, [116.5, 123.5, 174.6], 0.14, 2.2, 'sawtooth');
    },
    turned(out, at) {
      tone(out, at, { type: 'sawtooth', from: 130, to: 34, length: 2, gain: 0.16, attack: 0.1 });
      tone(out, at, { from: 65, to: 38, length: 2.2, gain: 0.5, attack: 0.2 });
      voice(out, at + 1.3, { from: 70, to: 100, length: 1, gain: 0.5, open: 1 });
    },
    swing(out, at) {
      voice(out, at, { from: 120, to: 80, length: 0.4, gain: 0.4, open: 1.3 });
      thud(out, at + 0.08, 0.4, 95);
    },
    heartbeat(out, at, { strength }) {
      tone(out, at, { from: 62, to: 40, length: 0.14, gain: 0.35 + strength * 0.4 });
      tone(out, at + 0.17, { from: 54, to: 36, length: 0.16, gain: 0.22 + strength * 0.3 });
    },

    // Things in town
    bell(out, at) {
      for (const [pitch, gain, length] of [[196, 0.5, 3], [233, 0.22, 2.4], [392, 0.2, 1.8], [588, 0.12, 1.1], [987, 0.07, 0.6]]) {
        tone(out, at, { from: pitch, length, gain, attack: 0.004 });
      }
      click(out, at, 0.2, 900);
    },
    alarm(out, at) {
      tone(out, at, { type: 'square', from: 740, to: 720, length: 0.42, gain: 0.12, attack: 0.02 });
      tone(out, at + 0.5, { type: 'square', from: 560, to: 550, length: 0.42, gain: 0.12, attack: 0.02 });
    },
    machine(out, at) {
      for (let i = 0; i < 3; i++) {
        thud(out, at + i * 0.22, 0.5, 75);
        tone(out, at + i * 0.22, { type: 'triangle', from: vary(310), to: 240, length: 0.18, gain: 0.12 });
      }
      hiss(out, at + 0.6, { from: 2600, to: 1200, length: 0.7, gain: 0.2, attack: 0.1 });
    },

    // Doors, the gate and the guard
    door(out, at) {
      tone(out, at, { type: 'sawtooth', from: vary(210), to: 330, length: 0.22, gain: 0.03, attack: 0.05 });
      thud(out, at + 0.18, 0.22, 140);
      click(out, at + 0.2, 0.12);
    },
    smash(out, at) {
      thud(out, at, 0.9, 95);
      for (let i = 0; i < 5; i++) hiss(out, at + i * 0.03, { from: vary(1800, 0.5), q: 2, length: 0.07, gain: 0.3 });
    },
    snap(out, at) { // a trap: iron on iron
      click(out, at, 0.5, 2100);
      thud(out, at, 0.8, 120);
      for (const pitch of [830, 1370]) tone(out, at + 0.01, { type: 'triangle', from: pitch, length: 0.35, gain: 0.16, attack: 0.001 });
    },
    glass(out, at) {
      hiss(out, at, { from: 5200, to: 2600, q: 0.6, length: 0.14, gain: 0.9, attack: 0.001 });
      for (let i = 0; i < 9; i++) tone(out, at + Math.random() * 0.22, { type: 'triangle', from: vary(3600, 0.45), length: vary(0.12, 0.5), gain: 0.09, attack: 0.001 });
    },
    engine(out, at) {
      tone(out, at, { type: 'sawtooth', from: 47, to: 44, length: 0.5, gain: 0.3, attack: 0.08 });
      hiss(out, at, { from: 210, to: 170, q: 0.8, length: 0.48, gain: 0.5, attack: 0.08 });
    },
    crank: (out, at) => tone(out, at, { type: 'sawtooth', from: 74, to: 58, length: 0.2, gain: 0.22, attack: 0.02 }),
    stall(out, at) {
      for (let i = 0; i < 4; i++) tone(out, at + i * (0.16 + i * 0.05), { type: 'sawtooth', from: 46 - i * 5, to: 30, length: 0.2, gain: 0.4, attack: 0.01 });
    },
    fitted: (out, at) => { for (const wait of [0, 0.13]) tone(out, at + wait, { type: 'triangle', from: 880, to: 760, length: 0.12, gain: 0.16, attack: 0.002 }); },
    flare: (out, at) => hiss(out, at, { from: 3400, to: 2900, q: 0.5, length: 0.85, gain: 0.35, attack: 0.12 }),
    find: (out, at) => tone(out, at, { from: 620, to: 930, length: 0.22, gain: 0.12, attack: 0.01 }),
    bandaged: (out, at) => hiss(out, at, { from: 1500, to: 600, length: 0.4, gain: 0.3, attack: 0.1 }),
    throw: (out, at) => hiss(out, at, { from: 700, to: 2100, length: 0.2, gain: 0.3, attack: 0.09 }),
    bottle: (out, at) => tone(out, at, { from: 1250, to: 1180, length: 0.16, gain: 0.09, attack: 0.002 }),
    light: (out, at) => click(out, at, 0.12, 2300),
    stir: (out, at) => voice(out, at, { from: 118, to: 128, length: 0.3, gain: 0.4, open: 1.2, rough: 30 }),
    bash(out, at) {
      thud(out, at, 0.7, 78);
      hiss(out, at, { from: 700, to: 300, length: 0.18, gain: 0.25 });
    },
    pick(out, at) {
      click(out, at, 0.1, vary(3600, 0.2));
      if (Math.random() < 0.5) click(out, at + 0.09, 0.07, vary(2900, 0.2));
    },
    unlocked(out, at) {
      click(out, at, 0.3, 2400);
      click(out, at + 0.09, 0.4, 1500);
    },
    chain(out, at) {
      for (let i = 0; i < 5; i++) click(out, at + i * 0.05, vary(0.14, 0.4), vary(4200, 0.3));
    },
    aim(out, at) { // a rifle bolt
      click(out, at, 0.5, 1900);
      click(out, at + 0.11, 0.6, 1300);
    },
    gun(out, at) {
      hiss(out, at, { filter: 'lowpass', from: 7000, to: 300, length: 0.35, gain: 0.6, attack: 0.001 });
      tone(out, at, { from: 150, to: 38, length: 0.28, gain: 0.5 });
      hiss(out, at + 0.12, { filter: 'lowpass', from: 900, to: 150, length: 1.5, gain: 0.22, attack: 0.08 }); // echo off the mountains
    },

    // Parts and searching
    rummage: (out, at) => hiss(out, at, { from: vary(1100, 0.4), to: vary(700, 0.4), q: 1.4, length: vary(0.16, 0.3), gain: 0.4, attack: 0.03 }),
    cloth: (out, at) => hiss(out, at, { from: vary(2400), q: 0.8, length: 0.14, gain: 0.1, attack: 0.05 }),
    found(out, at) {
      thud(out, at, 0.2, 150);
      chord(out, at + 0.05, [392, 587.3, 784], 0.13, 0.7);
    },
    nothing: (out, at) => thud(out, at, 0.35, 115),
    dropped(out, at) {
      thud(out, at, 0.4, 90);
      click(out, at + 0.02, 0.12, 1700);
    },

    // The night
    hour(out, at, { strikes }) {
      for (let i = 0; i < strikes; i++) bell(out, at + i * 0.9, 293.7, 0.17, 2.2);
    },
    leave(out, at) {
      click(out, at, 0.3, 1100);
      thud(out, at + 0.05, 0.3, 120);
    },
    home: (out, at) => chord(out, at, [261.6, 329.6, 392, 523.3], 0.13, 2),
    lost: (out, at) => chord(out, at, [220, 174.6, 130.8], 0.16, 2.6),
    won: (out, at) => {
      chord(out, at, [261.6, 329.6, 392], 0.12, 1.6);
      chord(out, at + 0.8, [349.2, 440, 523.3, 698.5], 0.13, 3.2);
    },

    // Wind that never stops: returns the node that sets how loud it is.
    wind(out) {
      const source = ctx.createBufferSource();
      source.buffer = noise;
      source.loop = true;
      const shape = ctx.createBiquadFilter();
      shape.type = 'bandpass';
      shape.frequency.value = 420;
      shape.Q.value = 1.1;
      for (const [speed, amount] of [[0.09, 170], [0.23, 90]]) { // gusts
        const gust = ctx.createOscillator();
        const depth = ctx.createGain();
        gust.frequency.value = speed;
        depth.gain.value = amount;
        gust.connect(depth).connect(shape.frequency);
        gust.start();
      }
      const level = ctx.createGain();
      level.gain.value = 0;
      source.connect(shape).connect(level).connect(out);
      source.start();
      return level.gain;
    },
  };
}
