// Keyboard and mouse, turned into what the player wants to do.
export function createInput(target, onPress) {
  const held = new Set();
  const mouse = { x: 0, y: 0, known: false };
  const used = new Set(['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight']);

  target.addEventListener('keydown', (event) => {
    if (event.ctrlKey || event.metaKey || event.altKey) return;
    if (used.has(event.code)) event.preventDefault();
    if (!event.repeat) {
      held.add(event.code);
      onPress(event.code);
    }
  });
  target.addEventListener('keyup', (event) => held.delete(event.code));
  target.addEventListener('mousemove', (event) => {
    mouse.x = event.clientX;
    mouse.y = event.clientY;
    mouse.known = true;
  });

  const down = (...codes) => codes.some((code) => held.has(code));
  return {
    mouse,
    release: () => held.clear(),
    // "angle" is where the player should look.
    intent: (angle) => ({
      dx: Number(down('KeyD', 'ArrowRight')) - Number(down('KeyA', 'ArrowLeft')),
      dy: Number(down('KeyS', 'ArrowDown')) - Number(down('KeyW', 'ArrowUp')),
      run: down('ShiftLeft', 'ShiftRight'),
      sneak: down('Space'),
      angle,
    }),
  };
}
