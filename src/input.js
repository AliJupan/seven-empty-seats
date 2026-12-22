// Keyboard and mouse, turned into what the player wants to do.
export function createInput(target, onPress) {
  const held = new Set();
  let shove = false;
  let usePressed = false;
  let drop = false;
  let giveIn = false;
  let throwing = false;
  let light = false;
  let bandage = false;
  let flare = false;
  let shoot = false;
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
      if (event.code === 'KeyR') throwing = true;
      if (event.code === 'KeyF') light = true;
      if (event.code === 'Digit1') bandage = true;
      if (event.code === 'Digit2') flare = true;
      if (event.code === 'Digit3') shoot = true;
      onPress(event.code);
    }
  });
  target.addEventListener('keyup', (event) => held.delete(event.code));
  target.addEventListener('mousedown', (event) => {
    if (event.button === 2) throwing = true;
    else if (event.button === 0) shove = true;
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
      shove = false;
      usePressed = false;
      drop = false;
      giveIn = false;
      throwing = false;
      light = false;
      bandage = false;
      flare = false;
      shoot = false;
    },
    // "angle" is where the player should look, "reach" how far away that is. Presses count only once.
    intent: (angle, reach) => {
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
        throwing,
        light,
        bandage,
        flare,
        shoot,
        angle,
        reach,
      };
      shove = false;
      usePressed = false;
      drop = false;
      giveIn = false;
      throwing = false;
      light = false;
      bandage = false;
      flare = false;
      shoot = false;
      return intent;
    },
  };
}
