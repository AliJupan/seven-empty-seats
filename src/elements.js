// Small helpers to build the pages of the menu and the screens.
export function make(tag, className = '', text = '') {
  const element = document.createElement(tag);
  element.className = className;
  element.textContent = text;
  return element;
}

export function button(text, action, className = 'main') {
  const element = make('button', className, text);
  element.addEventListener('click', action);
  return element;
}

export function picture(width, height, scale, draw) {
  const canvas = make('canvas');
  canvas.width = width * 2;
  canvas.height = height * 2;
  canvas.style.width = `${width}px`;
  canvas.style.height = `${height}px`;
  const ctx = canvas.getContext('2d');
  ctx.translate(width, height);
  ctx.scale(scale * 2, scale * 2);
  draw(ctx);
  return canvas;
}
