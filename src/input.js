// Keyboard and mouse, turned into what the player wants to do.
export function createInput(target, onPress) {
  const held = new Set();
  let shove = false;
  let usePressed = false;
  let drop = false;
  let giveIn = false;
  const mouse = { x: 0, y: 0, known: false };
  const used = new Set(['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight']);

  target.addEventListener('keydown', (event) => {
    if (event.ctrlKey || event.metaKey || event.altKey) return;
    if (used.has(event.code)) event.preventDefault();
    if (!event.repeat) {
      held.add(event.code);
      if (event.code === 'KeyE') usePressed = true;
      if (event.code === 'KeyQ') drop = true;
      if (event.code === 'Enter') giveIn = true;
      onPress(event.code);
    }
  });
  target.addEventListener('keyup', (event) => held.delete(event.code));
  target.addEventListener('mousedown', (event) => {
    if (event.button !== 0) return;
    shove = true;
    onPress('Mouse');
  });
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
      shove = false;
      usePressed = false;
      drop = false;
      giveIn = false;
    },
    // "angle" is where the player should look. Presses count only once.
    intent: (angle) => {
      const intent = {
        dx: Number(down('KeyD', 'ArrowRight')) - Number(down('KeyA', 'ArrowLeft')),
        dy: Number(down('KeyS', 'ArrowDown')) - Number(down('KeyW', 'ArrowUp')),
        run: down('ShiftLeft', 'ShiftRight'),
        sneak: down('Space'),
        use: down('KeyE'),
        usePressed,
        shove,
        drop,
        giveIn,
        angle,
      };
      shove = false;
      usePressed = false;
      drop = false;
      giveIn = false;
      return intent;
    },
  };
}
