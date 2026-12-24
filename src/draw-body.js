// A body that can walk, reach, crouch and fall. The living and the dead share
// it, so an old self still has the shape and the clothes of who it was.
// The pen stands at the feet: x is forward, y is up, z is to the right.
const BOOT = '#1b1e27';
const cloth = { stuff: 'cloth' };
const skinLike = { stuff: 'skin' };
const metal = { stuff: 'metal' };

// wide and thick: half the shoulders and half the chest. high: 1 is usual.
export const PEOPLE = {
  boris: { wide: 15.5, thick: 9.5, high: 1.08, arm: 4.1, coat: '#a04a3e', sleeve: '#8c3f35', legs: '#3b3a42', hair: '#3b2a22',
    body(pen) {
      pen.ball(4, 23, 0, 9, 9, 12, '#a04a3e', cloth); // his belly
      pen.box(9.5, 9, 0, 4.5, 25, 19, '#ddd6c6', { ...cloth, topZ: 0.7 }); // butcher's apron
      pen.box(12, 14, 4, 0.8, 8, 6, '#8d6f62', cloth);
      for (const z of [-6, 6]) pen.bar([9, 33, z], [0, 41, z * 0.8], 1.1, '#ddd6c6', cloth);
      pen.barrel(0, 20.5, 0, 11, 2.2, 14, '#ddd6c6', cloth);
    },
    head(pen) {
      pen.ball(3.2, -3.4, 0, 4.4, 5, 5, '#3b2a22', cloth); // beard
    } },
  dani: { wide: 10, thick: 6.2, high: 1, arm: 2.7, coat: '#2c9099', sleeve: '#257a82', legs: '#2f3a4c', hair: '#1f1b1a',
    body(pen) {
      pen.box(-11.5, 17, 0, 10, 19, 19, '#e0903a', cloth); // courier bag across the back
      pen.box(-12.5, 31, 0, 11, 6, 20, '#c27724', cloth);
      pen.box(-17.8, 24, 0, 1, 4, 6, '#f6e2b0');
      pen.bar([6, 20, 8], [3, 40, -7], 1.5, '#a5651d', cloth);
      pen.bar([-5, 40, -7], [3, 40, -7], 1.5, '#a5651d', cloth);
    },
    head(pen) {
      pen.barrel(0, 1, 0, 6.8, 2.6, 6.8, '#efbd55', cloth); // headband
      pen.bar([-6, 2, 1], [-12, -2, 4], 0.9, '#efbd55', cloth);
    } },
  teo: { wide: 7.8, thick: 5.4, high: 0.9, arm: 2.3, coat: '#5b5784', sleeve: '#4c4972', legs: '#23232e', hair: '#1d1b2c',
    body(pen) {
      pen.ball(-4.5, 38, 0, 4.5, 3.6, 6.5, '#4c4972', cloth);
      pen.box(5.4, 20, 0, 1, 7, 8, '#4c4972', cloth); // the pocket of his hoodie
    },
    head(pen) { // hood
      pen.ball(-1.6, 1.4, 0, 7.6, 7.7, 7.7, '#5b5784', cloth);
      pen.ball(3.4, 0.2, 0, 3.6, 5.4, 5.2, '#1d1b2c');
      pen.ball(4.4, -0.5, 0, 3, 4.2, 4.1, null, skinLike);
    } },
  elena: { wide: 10.6, thick: 6.4, high: 1, arm: 2.8, coat: '#34518a', sleeve: '#2b4474', legs: '#1f2a44', hair: '#1d1512',
    body(pen) {
      pen.barrel(0, 19, 0, 7.6, 18, 10.2, '#182136', cloth); // body armor
      pen.box(-7.4, 28, 0, 1.4, 5, 13, '#d6dde8'); // the word on the back
      pen.box(7.2, 30, -4, 1, 4, 5, '#e3c565', metal);
      pen.barrel(0, 18, 0, 7.4, 2.4, 9.8, '#0d1018');
      pen.box(0, 11, 9.4, 6, 9, 3, '#0d1018'); // holster
    },
    head(pen) { // police cap
      pen.barrel(-0.5, 2.6, 0, 7, 3.4, 7, '#1b284a', cloth);
      pen.barrel(-0.8, 5.6, 0, 8.4, 2.6, 8.4, '#24366a', cloth);
      pen.box(6.6, 2.4, 0, 5, 1.2, 9.6, '#0e1424', { stuff: 'glass' });
      pen.ball(6.4, 5.8, 0, 1, 1.6, 1.4, '#e3c565', metal);
      pen.ball(-7.2, -2.4, 0, 3, 4.4, 3, '#1d1512', cloth);
    } },
  viktor: { wide: 12, thick: 7.4, high: 1.03, arm: 3.4, coat: '#9d9782', sleeve: '#8b8676', legs: '#3f6496', hair: '#9a9792',
    body(pen) {
      pen.barrel(0, 15, 0, 8.3, 11, 10.8, '#3f6496', cloth); // overalls
      pen.box(7, 24, 0, 2.6, 11, 12, '#3f6496', cloth);
      pen.box(8.6, 27, 0, 0.8, 5, 6, '#335380', cloth);
      for (const z of [-5, 5]) {
        pen.bar([7.4, 34, z], [0, 42.5, z * 1.1], 1.3, '#335380', cloth);
        pen.bar([0, 42.5, z * 1.1], [-7, 25, z], 1.3, '#335380', cloth);
      }
      pen.bar([-8.6, 14, 8], [-8.6, 28, 4], 1.4, '#bcc5d2', metal); // wrench in the belt
      pen.ring(-8.6, 30, 3.4, 3.2, 3.2, 2.4, '#bcc5d2', metal);
    },
    head(pen) {
      pen.ball(5.8, -2.2, 0, 1.6, 1.4, 3.8, '#77736e', cloth); // moustache
    } },
  mira: { wide: 9, thick: 5.8, high: 0.96, arm: 2.5, coat: '#e9eff1', sleeve: '#dbe3e6', legs: '#4d6a78', hair: '#6d432a',
    body(pen) {
      pen.barrel(0, 9, 0, 7.4, 11, 9, '#e9eff1', { ...cloth, topX: 0.82, topZ: 0.86 }); // white coat
      pen.box(6.3, 11, 0, 0.8, 26, 0.9, '#a9b6bd');
      pen.box(-3, 13, -11, 13, 11, 6, '#2f9a8f', cloth); // medical bag, with a pale cross
      pen.box(-3, 15.5, -14.2, 2.2, 6.4, 0.8, '#f6fbfb');
      pen.box(-3, 17.6, -14.2, 6.4, 2.2, 0.8, '#f6fbfb');
      pen.bar([0, 23, -11], [2, 41, 5], 0.9, '#2f9a8f', cloth);
    },
    head(pen) {
      pen.ball(-6.4, 4, 0, 3.7, 3.7, 3.7, '#7b4d31', cloth); // hair tied up
    } },
  petrov: { wide: 10, thick: 6.6, high: 0.98, arm: 2.9, coat: '#8a6f51', sleeve: '#785f44', legs: '#33302f', hair: '#dcdcd8',
    body(pen) {
      pen.barrel(0, 6, 0, 8.6, 14, 10.4, '#8a6f51', { ...cloth, topX: 0.8, topZ: 0.86 }); // long coat
      pen.box(-6.2, 6, 0, 1, 14, 1, '#4b3c2d');
      pen.barrel(0.6, 38, 0, 5.8, 5, 6.6, '#93a878', cloth); // scarf
      pen.box(6.2, 27, 2.6, 1.6, 13, 4, '#93a878', cloth);
    },
    head(pen) { // wide hat
      pen.barrel(0, 3, 0, 10.8, 1.5, 10.8, '#474c58', cloth);
      pen.barrel(0, 4, 0, 6.8, 6, 6.8, '#4f5563', { ...cloth, topX: 0.86, topZ: 0.86 });
      pen.barrel(0, 4.2, 0, 7, 1.8, 7, '#b9a980', cloth);
      pen.ball(5.2, -2.6, 0, 1.6, 1.4, 3, '#dcdcd8', cloth);
    } },
  ana: { wide: 9.2, thick: 6.4, high: 0.96, arm: 2.8, coat: '#7a9a5e', sleeve: '#688550', legs: '#38404c', hair: '#c98f3e',
    body(pen) {
      pen.barrel(0, 12, 0, 7.4, 8, 9, '#7a9a5e', cloth); // parka
      pen.ball(-2.4, 38.5, 0, 6.4, 3.4, 8, '#b9a789', cloth);
      pen.box(-10.5, 18, 0, 8, 18, 14, '#2f3540', metal); // radio on the back
      pen.box(-14.8, 27, -2, 0.8, 5, 6, '#8ce6cb', { stuff: 'light', glow: 0.5 });
      for (const z of [-4.5, 0]) pen.ball(-15, 22, z, 1, 1.4, 1.4, '#c3cad6', metal);
      pen.bar([-11, 36, 5], [-15, 62, 7], 0.6, '#c3cad6', metal); // antenna
      pen.ball(-15, 62, 7, 1.4, 1.4, 1.4, '#e8edf5');
    },
    head(pen) { // headphones
      pen.barrel(0, 0, 0, 1.6, 7.4, 7.2, '#20242e');
      for (const z of [-6.6, 6.6]) pen.ball(0, -0.4, z, 3, 3.4, 1.9, '#454d5b', metal);
    } },
};

// pose, all of it optional:
// step: how far along in a stride, in radians. stride: how long it is
// crouch and lean: from 0. arms: where each hand is, left then right, and
// how far its elbow sticks out. tilt and roll: of the head. bare: no gloves
// of cloth below the elbow, as on the dead. dirty: how dull its colors are
export function drawBody(pen, look, pose) {
  const { wide, thick, high, arm, coat, sleeve, legs, hair } = look;
  const { step = 0, stride = 0, crouch = 0, lean = 0, skin = '#dcb08a', tilt = 0, nod = 0, twist = 0, drag = 0, bare = false } = pose;
  const hip = 19 - crouch * 6;
  pen.save();
  pen.scale(high);

  // Legs: a foot leaves the ground on its way forward.
  for (const side of [-1, 1]) {
    const swing = Math.sin(step) * side * -1;
    const lift = Math.max(0, Math.cos(step) * side * -1);
    const slow = side > 0 ? 1 - drag : 1;
    const foot = [swing * stride * slow - drag * side * 3, 2.4 + lift * stride * 0.38 * slow, side * wide * 0.4];
    const knee = [foot[0] * 0.45 + 3 + crouch * 5, hip * 0.55 + lift * stride * 0.16, side * wide * 0.44];
    const top = [0, hip, side * wide * 0.36];
    pen.limb([top, knee, [foot[0] - 1, foot[1] + 2.5, foot[2]]], arm * 0.98 + 0.5, legs, cloth);
    pen.save();
    pen.move(...foot);
    pen.lean(-Math.max(0, -swing) * stride * 0.03);
    pen.ball(2, 0, 0, 5.4 + arm * 0.3, 2.6, 2.6 + arm * 0.18, BOOT, { stuff: 'plain' });
    pen.restore();
  }

  pen.move(0, hip - 19 + Math.abs(Math.cos(step)) * stride * 0.1, 0);
  pen.move(0, 18, 0);
  pen.turn(twist);
  pen.lean(lean + crouch * 0.42);
  pen.move(0, -18, 0);
  pen.barrel(0, 16, 0, thick, 21, wide * 0.8, coat, { ...cloth, topX: 0.94, topZ: 1.06 });
  pen.ball(0, 36.5, 0, thick * 0.96, 5.4, wide * 0.94, coat, cloth);
  look.body?.(pen);

  const hands = pose.arms ?? [[2, 20, 0], [2, 20, 0]];
  hands.forEach(([x, y, inwards, out = 1], i) => {
    const side = i ? 1 : -1;
    const shoulder = [0, 36.5, side * wide * 0.88];
    const hand = [x, y, side * (wide * 0.98 - inwards)];
    const elbow = [(shoulder[0] + hand[0]) * 0.42 - 2.5, (shoulder[1] + hand[1]) / 2 - 2.5, side * (wide * 0.98 + 2.4 * out)];
    if (bare) {
      pen.limb([shoulder, elbow], arm + 0.6, sleeve, cloth);
      pen.limb([elbow, hand], arm * 0.72, skin, skinLike);
      pen.ball(...elbow, arm * 0.8, arm * 0.8, arm * 0.8, skin, skinLike);
    } else pen.limb([shoulder, elbow, hand], arm, sleeve, cloth);
    pen.ball(hand[0] + 0.8, hand[1], hand[2], arm * 0.95, arm * 0.8, arm * 0.8, skin, skinLike);
    if (bare) for (const k of [-1, 0, 1]) pen.bar(hand, [hand[0] + 5.4, hand[1] - 1.6, hand[2] + k * 2], 0.62, skin, skinLike);
    if (pose.holds?.[i]) {
      pen.save();
      pen.move(...hand);
      pose.holds[i](pen);
      pen.restore();
    }
  });

  pen.bar([0.5, 37, 0], [1.2, 43, 0], 2.8, skin, skinLike);
  pen.move(1, 47, 0);
  pen.roll(tilt);
  pen.lean(nod - lean * 0.6 - crouch * 0.3);
  drawHead(pen, look, skin, pose);
  pen.restore();
}

function drawHead(pen, look, skin, { dead = false }) {
  pen.ball(0.4, -0.4, 0, 6, 6.6, 5.7, skin, skinLike);
  pen.ball(2.4, -3.2, 0, 3.9, 3.3, 3.9, skin, skinLike); // the jaw
  if (dead) {
    pen.ball(4.6, -3.7, 0, 2, 1.9, 2.2, '#190f10');
    for (const z of [-2.3, 2.3]) {
      pen.ball(5, 0.7, z, 1.7, 1.7, 1.6, '#1b201b');
      pen.ball(6.1, 0.6, z, 0.75, 0.75, 0.75, '#d9e2c8', { stuff: 'light', glow: 0.1 });
    }
  } else {
    pen.ball(6.3, -0.9, 0, 1.2, 1.4, 1.1, skin, skinLike);
    for (const z of [-2.2, 2.2]) pen.ball(5.5, 0.9, z, 0.85, 1, 0.8, '#1a1512');
  }
  if (look.hair) {
    pen.ball(-1.5, 1.7, 0, 6.3, 6, 6.3, look.hair, cloth);
    if (!look.thin) pen.ball(1.2, 4, 0, 4.6, 3.2, 5.2, look.hair, cloth);
  }
  if (!look.head) return;
  // A hood shows the face it hides, whatever its color.
  const { ball } = pen;
  pen.ball = (x, y, z, rx, ry, rz, color, how) => ball(x, y, z, rx, ry, rz, color ?? skin, how);
  look.head(pen);
  pen.ball = ball;
}
