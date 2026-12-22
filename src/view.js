// The camera: which part of town is on screen, and how large.
import { TILE, VIEW_HEIGHT } from './config.js';

export function createView(canvas) {
  const view = { x: 0, y: 0, scale: 1, width: 0, height: 0 };

  view.resize = () => {
    const ratio = window.devicePixelRatio || 1;
    canvas.width = Math.max(1, Math.round(window.innerWidth * ratio));
    canvas.height = Math.max(1, Math.round(window.innerHeight * ratio));
    // A whole number of screen pixels per tile keeps gaps out of the ground.
    view.scale = Math.max(8, Math.round((canvas.height / VIEW_HEIGHT) * TILE)) / TILE;
    view.width = canvas.width / view.scale;
    view.height = canvas.height / view.scale;
    view.pixelRatio = ratio;
  };

  view.follow = (target, map) => {
    const place = (centre, size, limit) => {
      const start = size >= limit ? (limit - size) / 2 : Math.max(0, Math.min(centre - size / 2, limit - size));
      return Math.round(start * view.scale) / view.scale;
    };
    view.x = place(target.x, view.width, map.width * TILE);
    view.y = place(target.y, view.height, map.height * TILE);
  };

  view.toWorld = (clientX, clientY) => ({
    x: view.x + (clientX * view.pixelRatio) / view.scale,
    y: view.y + (clientY * view.pixelRatio) / view.scale,
  });

  view.apply = (ctx, factor = 1) => {
    const s = view.scale * factor;
    ctx.setTransform(s, 0, 0, s, -view.x * s, -view.y * s);
  };

  view.resize();
  return view;
}
