// The camera: where it hangs over the town, what of the town is on screen,
// and which point of the ground lies under the mouse. It always looks north,
// so W is always up. Everything here counts in the pixels of the town.
import { CAMERA, TILE } from './config.js';
import { lookAt, multiply, perspective, through, unit } from './matrix.js';

export function createView(canvas) {
  const view = { width: 0, height: 0, aspect: 1, pixelRatio: 1, shake: 0 };

  view.resize = () => {
    const ratio = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.max(1, Math.round(window.innerWidth * ratio));
    canvas.height = Math.max(1, Math.round(window.innerHeight * ratio));
    view.pixelRatio = ratio;
    view.width = window.innerWidth;
    view.height = window.innerHeight;
    view.aspect = canvas.width / canvas.height;
  };

  // Hangs the camera over someone, and holds it back at the edge of the map.
  view.follow = (target, map) => aimCamera(view, target, map);

  // Or puts it anywhere at all, as the menu does.
  view.place = (eye, at, tall = CAMERA.tall) => setCamera(view, eye, at, tall);

  // Hands are where people aim, so the mouse points at that height.
  view.toWorld = (clientX, clientY) => {
    const far = rayAt(view, (clientX / view.width) * 2 - 1, 1 - (clientY / view.height) * 2);
    const point = onGround(view.eye, far, CAMERA.aimHeight);
    return { x: point[0], y: point[2] };
  };

  // Where a point of the town is on the page
  view.toScreen = (x, y, height = 0) => {
    const [px, py, , w] = through(view.matrix, [x, height, y]);
    return { x: (px / w / 2 + 0.5) * view.width, y: (0.5 - py / w / 2) * view.height, behind: w <= 0, near: w };
  };

  // The path of a circle that lies on the ground
  view.circle = (ctx, x, y, radius) => {
    ctx.beginPath();
    for (let i = 0; i <= 48; i++) {
      const angle = (i / 48) * Math.PI * 2;
      const at = view.toScreen(x + Math.cos(angle) * radius, y + Math.sin(angle) * radius);
      if (!at.behind) ctx.lineTo(at.x, at.y);
    }
  };

  view.resize();
  return view;
}

function setCamera(view, eye, at, tall) {
  const look = lookAt(eye, at);
  view.eye = eye;
  view.at = at;
  view.tall = tall;
  view.look = look;
  view.lens = perspective(tall * view.aspect, tall, CAMERA.near, CAMERA.far);
  view.matrix = multiply(view.lens, look.matrix);
  view.ground = groundOnScreen(view);
}

function aimCamera(view, target, map) {
  const { pitch, away, ahead, tall, margin } = CAMERA;
  // How much of the ground shows on each side at the middle of the screen
  const side = Math.min(tall * view.aspect * away - margin, (map.width * TILE) / 2);
  const x = Math.max(side, Math.min(target.x, map.width * TILE - side)) + (view.shake || 0);
  const y = Math.max(CAMERA.top, Math.min(target.y, map.height * TILE - CAMERA.bottom)) + ahead;
  const at = [x, 0, y];
  setCamera(view, [x, Math.sin(pitch) * away, y + Math.cos(pitch) * away], at, tall);
}

// The direction in which a point of the screen lies, from -1 to 1 each way
function rayAt({ look, tall, aspect }, sx, sy) {
  const [r, o, b] = [look.right, look.over, look.back];
  const [a, u] = [sx * tall * aspect, sy * tall];
  return unit([0, 1, 2].map((i) => r[i] * a + o[i] * u - b[i]));
}

function onGround(eye, ray, height) {
  const reach = ray[1] < -0.02 ? (height - eye[1]) / ray[1] : 6000;
  return [0, 1, 2].map((i) => eye[i] + ray[i] * Math.min(reach, 6000));
}

// The rectangle of ground that the four corners of the screen span
function groundOnScreen(view) {
  const corners = [[-1, -1], [1, -1], [-1, 1], [1, 1]].map(([sx, sy]) => onGround(view.eye, rayAt(view, sx, sy), 0));
  const xs = corners.map((c) => c[0]);
  const ys = corners.map((c) => c[2]);
  return { x0: Math.min(...xs), y0: Math.min(...ys), x1: Math.max(...xs), y1: Math.max(...ys) };
}

