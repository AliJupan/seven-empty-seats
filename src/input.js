// Keyboard and mouse, turned into what the player wants to do.
const PRESS = { KeyE: 'usePressed', KeyQ: 'drop', Enter: 'giveIn', KeyR: 'throwing', KeyF: 'light',
  Digit1: 'bandage', Digit2: 'flare', Digit3: 'shoot', Digit4: 'medicine' };

export function createInput(target, onPress) {
  const held = new Set();
  // Presses count only once.
  let pressed = {};
  const mouse = { x: 0, y: 0, known: false };
  const used = new Set(['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight']);

  target.addEventListener('keydown', (event) => {
    if (event.ctrlKey || event.metaKey || event.altKey) return;
    if (used.has(event.code)) event.preventDefault();
    if (!event.repeat) {
      held.add(event.code);
      if (PRESS[event.code]) pressed[PRESS[event.code]] = true;
      onPress(event.code);
    }
  });
  target.addEventListener('keyup', (event) => held.delete(event.code));
  target.addEventListener('mousedown', (event) => {
    if (event.button === 2) pressed.throwing = true;
    else if (event.button === 0) pressed.shove = true;
    else return;
    onPress('Mouse');
  });
  target.addEventListener('contextmenu', (event) => event.preventDefault());
  target.addEventListener('mousemove', (event) => {
    mouse.x = event.clientX;
    mouse.y = event.clientY;
    mouse.known = true;
  });

  const down = (...codes) => codes.some((code) => held.has(code));
  return {
    mouse,
    release: () => {
      held.clear();
      pressed = {};
    },
    // "angle" is where the player should look, "reach" how far away that is.
    intent: (angle, reach) => {
      const intent = {
        dx: Number(down('KeyD', 'ArrowRight')) - Number(down('KeyA', 'ArrowLeft')),
        dy: Number(down('KeyS', 'ArrowDown')) - Number(down('KeyW', 'ArrowUp')),
        run: down('ShiftLeft', 'ShiftRight'),
        sneak: down('Space'),
        use: down('KeyE'),
        trap: down('Digit5'),
        ...Object.fromEntries(Object.values(PRESS).map((name) => [name, Boolean(pressed[name])])),
        shove: Boolean(pressed.shove),
        angle,
        reach,
      };
      pressed = {};
      return intent;
    },
  };
}
