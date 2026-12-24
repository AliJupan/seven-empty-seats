// What the graphics card runs for every point and every pixel.
// Light comes from five places: the sky, the moon, the lamps, the little one
// can make out around oneself, and the flashlight. The last three are first
// painted flat onto a map of the ground by draw-light.js, which uses the same
// lines of sight as the rules. So light stops exactly where eyes do.

const HASH = `
float hash(vec2 p) {
  uvec2 q = uvec2(ivec2(floor(p))) * uvec2(1597334673u, 3812015801u);
  return float((q.x ^ q.y) * 1597334673u) / 4294967295.0;
}`;

const NOISE = `
uniform sampler2D uNoise;
${HASH}
float noise(vec2 p) {
  vec2 cell = floor(p), f = p - cell;
  return textureLod(uNoise, (cell + f * f * (3.0 - 2.0 * f) + 0.5) / 64.0, 0.0).r;
}
float clouds(vec2 p) { return noise(p) * 0.6 + noise(p * 2.7 + 7.3) * 0.28 + noise(p * 6.1 + 3.1) * 0.12; }
float grain(vec2 at) { return fract(52.9829189 * fract(dot(at, vec2(0.06711056, 0.00583715)))); }
`;

const LIGHT = `
uniform sampler2D uLight;
uniform sampler2D uTiles;
uniform sampler2DShadow uMoonMap;
uniform sampler2DShadow uFlashMap;
uniform vec4 uLightBox;
uniform vec2 uTown;
uniform mat4 uMoonMatrix;
uniform mat4 uFlashMatrix;
uniform vec3 uMoonWay;
uniform vec3 uLamp;
uniform vec3 uSky;
uniform vec3 uMoonColor;
uniform vec3 uRoom;
uniform vec3 uFlashColor;
uniform vec3 uEye;
uniform vec4 uFog;
uniform float uFogFrom;

float inside(vec2 at) { return textureLod(uTiles, at / uTown, 0.0).r; }

float moonlight(vec3 at, vec3 n) {
  vec3 p = (uMoonMatrix * vec4(at + n * 2.5, 1.0)).xyz * 0.5 + 0.5;
  if (any(lessThan(p, vec3(0.0))) || any(greaterThan(p, vec3(1.0)))) return 1.0;
  vec2 texel = 1.0 / vec2(textureSize(uMoonMap, 0));
  float sum = 0.0;
  for (int i = 0; i < 4; i++) {
    vec2 aside = vec2(i & 1, i >> 1) * 2.0 - 1.0;
    sum += textureLod(uMoonMap, vec3(p.xy + aside * texel * 0.9, p.z - 0.0008), 0.0);
  }
  return sum / 4.0;
}

float flashlight(vec3 at, vec3 n) {
  vec4 q = uFlashMatrix * vec4(at + n * 1.5, 1.0);
  if (q.w < 6.0) return 1.0;
  vec3 p = q.xyz / q.w * 0.5 + 0.5;
  if (any(lessThan(p.xy, vec2(0.0))) || any(greaterThan(p, vec3(1.0)))) return 1.0;
  float turn = grain(gl_FragCoord.xy) * 6.283;
  mat2 spin = mat2(cos(turn), sin(turn), -sin(turn), cos(turn));
  float sum = 0.0;
  for (int i = 0; i < 6; i++) {
    float k = (float(i) + 0.5) / 6.0;
    vec2 aside = spin * vec2(cos(k * 14.0), sin(k * 14.0)) * sqrt(k) * 0.0032;
    sum += textureLod(uFlashMap, vec3(p.xy + aside, p.z - 0.0006), 0.0);
  }
  // Walls have already stopped the light. What is left are low things that
  // eyes can see over, so nobody may vanish completely behind them.
  return 0.4 + 0.6 * sum / 6.0;
}

// The light on a point that faces n. shine: how much it glitters
vec3 light(vec3 at, vec3 n, float shine) {
  vec2 where = at.xz + n.xz * 7.0;
  vec4 painted = textureLod(uLight, (where - uLightBox.xy) * uLightBox.zw, 0.0);
  float room = inside(at.xz + n.xz * 14.0);
  float up = n.y * 0.5 + 0.5;
  float moon = max(dot(n, uMoonWay), 0.0) * (1.0 - room);
  if (moon > 0.0) moon *= moonlight(at, n);
  vec3 sum = mix(uSky * (0.35 + 0.65 * up), uRoom, room) + uMoonColor * moon;
  // Lamps hang low, so roofs and treetops stay dark.
  sum += painted.rgb * (0.45 + 0.55 * up) * smoothstep(150.0, 40.0, at.y);
  if (painted.a > 0.002) {
    vec3 to = uLamp - at;
    float far = length(to);
    to /= far;
    float facing = max(dot(n, to), 0.0);
    float wall = 0.12 + 1.15 * facing;
    float ground = 0.62 + 0.75 * facing;
    float beam = painted.a * mix(wall, ground, smoothstep(0.3, 0.9, n.y)) * smoothstep(125.0, 45.0, at.y);
    vec3 half_ = normalize(to + normalize(uEye - at));
    beam += painted.a * shine * pow(max(dot(n, half_), 0.0), 40.0) * 3.0;
    sum += uFlashColor * beam * flashlight(at, n);
  }
  return sum;
}

vec3 fogged(vec3 color, vec3 at) {
  float far = max(distance(at, uEye) - uFogFrom, 0.0);
  return mix(uFog.rgb, color, exp(-far * uFog.a));
}
`;

const SOLID_POINT = `
layout(location = 0) in vec3 point;
layout(location = 1) in vec3 normal;
layout(location = 2) in vec3 sideX;
layout(location = 3) in vec3 sideY;
layout(location = 4) in vec3 sideZ;
layout(location = 5) in vec3 place;
layout(location = 6) in vec4 paint;
layout(location = 7) in vec4 rest;
uniform mat4 uMatrix;
vec3 tapered() {
  vec2 top = mix(vec2(1.0), rest.zw, clamp(point.y, 0.0, 1.0));
  return vec3(point.x * top.x, point.y, point.z * top.y);
}
vec3 inTown(vec3 p) { return sideX * p.x + sideY * p.y + sideZ * p.z + place; }
`;

export const SOLID = {
  vertex: `${SOLID_POINT}
out vec3 vAt;
out vec3 vOwn;
out vec3 vNormal;
flat out vec4 vPaint;
flat out vec2 vRest;
void main() {
  vec3 p = tapered();
  vAt = inTown(p);
  vec3 size = vec3(length(sideX), length(sideY), length(sideZ));
  vOwn = p * size + fract(place.zxy * 0.013) * 64.0;
  vec3 n = normal;
  if (abs(n.y) < 0.7) n.y += 0.5 * (n.x * n.x * (1.0 - rest.z) * size.x + n.z * n.z * (1.0 - rest.w) * size.z) / max(size.x * n.x * n.x + size.z * n.z * n.z, 0.001);
  vNormal = sideX * n.x / dot(sideX, sideX) + sideY * n.y / dot(sideY, sideY) + sideZ * n.z / dot(sideZ, sideZ);
  vPaint = paint;
  vRest = rest.xy;
  gl_Position = uMatrix * vec4(vAt, 1.0);
}`,
  fragment: `${NOISE}${LIGHT}
in vec3 vAt;
in vec3 vOwn;
in vec3 vNormal;
flat in vec4 vPaint;
flat in vec2 vRest;
uniform vec4 uFocus;
uniform float uThrough;
uniform float uAlive;
out vec4 color;

vec2 lines(vec2 p, float wide) {
  vec2 w = max(fwidth(p), vec2(0.001));
  vec2 near = abs(fract(p - 0.5) - 0.5);
  return smoothstep(vec2(wide) - w, vec2(wide) + w, near);
}

void main() {
  float dither = grain(gl_FragCoord.xy);
  if (vRest.y < 0.995 && dither >= vRest.y) discard;
  // Whatever stands between the camera and the one you follow opens up,
  // down to a stump, so that nobody is ever hidden behind a wall.
  if (uFocus.w > 0.0 && vAt.y > 13.0) {
    vec3 way = uFocus.xyz - uEye;
    float t = dot(vAt - uEye, way) / dot(way, way);
    float aside = distance(vAt, uEye + way * t) / max(t, 0.01);
    float open = smoothstep(uFocus.w, uFocus.w * 0.72, aside) * smoothstep(0.995, 0.97, t);
    if (open > dither * 0.98 + 0.01) discard;
  }
  vec3 n = normalize(vNormal);
  int code = int(vPaint.a + 0.5);
  int stuff = code & 31;
  bool snowy = (code & 32) != 0;
  vec3 base = vPaint.rgb;
  float shine = 0.0;
  float glow = vRest.x;
  vec3 facing = abs(n);
  vec2 q = facing.y > 0.6 ? vAt.xz : facing.x > facing.z ? vAt.zy : vAt.xy;
  vec2 own = facing.y > 0.6 ? vOwn.xz : facing.x > facing.z ? vOwn.zy : vOwn.xy;

  if (stuff == 0) base *= 0.9 + 0.2 * noise(own * 0.4);
  else if (stuff == 1) {
    base *= 0.8 + 0.4 * clouds(own * 0.8);
    base *= 0.94 + 0.06 * sin(own.x * 5.0) * sin(own.y * 5.0);
  } else if (stuff == 2) base *= 0.86 + 0.28 * noise(own * 1.2);
  else if (stuff == 3) {
    float row = floor(own.y / 7.0);
    float bright = 0.75 + 0.45 * hash(vec2(row, 3.0));
    base *= bright * (0.78 + 0.44 * noise(vec2(own.x * 0.12, own.y * 1.6)));
    base *= 0.45 + 0.55 * lines(vec2(own.y / 7.0), 0.07).x;
  } else if (stuff == 4) {
    vec2 size = vec2(10.5, 4.8);
    vec2 b = q / size;
    b.x += mod(floor(b.y), 2.0) * 0.5;
    vec2 gap = lines(b, 0.06);
    base *= 0.72 + 0.5 * hash(floor(b));
    base *= 0.82 + 0.3 * noise(q * 0.5);
    base = mix(base * 0.35, base, gap.x * gap.y);
  } else if (stuff == 5) {
    base *= 0.9 + 0.2 * clouds(vAt.xz * 0.16);
  } else if (stuff == 6) {
    float up = vAt.y / max(sqrt(1.0 - n.y * n.y), 0.1);
    vec2 b = vec2((facing.x > facing.z ? vOwn.z : vOwn.x) / 9.0, up / 8.0);
    b.x += mod(floor(b.y), 2.0) * 0.5;
    base *= 0.7 + 0.5 * hash(floor(b));
    base *= 0.45 + 0.55 * smoothstep(0.0, 0.35, fract(b.y));
  } else if (stuff == 7) {
    shine = 0.7;
    base *= 0.8 + 0.4 * noise(own * vec2(0.25, 1.4));
  } else if (stuff == 8) {
    shine = 1.6;
    base *= 0.8 + 0.8 * smoothstep(0.45, 0.6, noise(own * 0.18));
  } else if (stuff == 9) {
    float needles = noise(own * vec2(1.7, 0.9)) * 0.7 + noise(own * 0.35) * 0.5;
    base *= 0.45 + 0.95 * needles;
  } else if (stuff == 10) {
    base *= 0.76 + 0.42 * clouds(q * 0.13);
    base *= mix(0.62, 1.0, smoothstep(0.0, 22.0, vAt.y + 10.0 * noise(q * 0.2)));
  } else if (stuff == 11) base *= 0.72 + 0.5 * clouds(own * 0.3);
  else if (stuff == 13) {
    vec2 d = vec2(own.x + own.y, own.x - own.y) / 7.5;
    vec2 near = abs(fract(d) - 0.5);
    float wide = 0.07 + length(fwidth(d)) * 0.25;
    if (min(near.x, near.y) > wide) discard;
    shine = 0.4;
  } else if (stuff == 14) {
    shine = 0.5;
    base *= 0.84 + 0.3 * clouds(own * 0.12);
  }

  if (snowy) {
    float ragged = clouds(vAt.xz * 0.22) * 0.55 + noise(vAt.xz * 0.9) * 0.12;
    float bare = smoothstep(0.07, 0.2, noise(vAt.xz * 0.05 + 5.0) + (ragged - 0.33) * 0.35);
    float lies = smoothstep(0.52, 0.7, n.y + ragged - 0.24) * bare;
    base = mix(base, vec3(0.50, 0.60, 0.74) * (0.88 + 0.24 * clouds(vAt.xz * 0.15)), lies);
    if (lies > 0.5) { shine = 0.0; stuff = 5; }
  }
  vec3 lit = light(vAt, n, shine);
  if (stuff == 5) lit *= 1.0 + 2.5 * step(0.9985, hash(floor(vAt.xz * 0.9) + floor(vAt.y)));
  vec3 out_ = base * lit + vPaint.rgb * glow;
  if (uAlive > 0.0) { // a pale edge, so that whoever moves stands out in the dark
    float edge = pow(1.0 - max(dot(n, normalize(uEye - vAt)), 0.0), 2.0);
    out_ += (uSky * (0.9 * edge + 0.8 * base) + uMoonColor * 0.22 * edge) * uAlive * mix(1.0, 0.16, inside(vAt.xz));
  }
  if (uThrough > 0.0) {
    color = vec4(mix(out_, vec3(0.16, 0.2, 0.26) * (lit + 0.12), 0.75), uThrough);
    return;
  }
  color = vec4(fogged(out_, vAt), (code & 64) != 0 ? 1.0 : 0.0);
}`,
};

// Only how far away things are, for shadows
export const SHADOW = {
  vertex: `${SOLID_POINT}
flat out vec2 vRest;
void main() {
  vRest = vec2(paint.a, rest.y);
  gl_Position = uMatrix * vec4(inTown(tapered()), 1.0);
}`,
  fragment: `
flat in vec2 vRest;
void main() { if (vRest.y < 0.5 || (int(vRest.x + 0.5) & 31) == 13) discard; }`,
};

// The painted ground, and the painted boards of the road signs
export const GROUND = {
  vertex: `
layout(location = 0) in vec3 point;
layout(location = 1) in vec3 normal;
layout(location = 2) in vec2 paper;
uniform mat4 uMatrix;
uniform vec3 uShift;
out vec3 vAt;
out vec3 vNormal;
out vec2 vPaper;
void main() {
  vAt = point + uShift;
  vNormal = normal;
  vPaper = paper;
  gl_Position = uMatrix * vec4(vAt, 1.0);
}`,
  fragment: `${NOISE}${LIGHT}
in vec3 vAt;
in vec3 vNormal;
in vec2 vPaper;
uniform sampler2D uPicture;
uniform float uPlain;
out vec4 color;
void main() {
  vec4 painted = texture(uPicture, vPaper);
  if (painted.a < 0.5) discard;
  vec3 base = uPlain > 0.5 ? vec3(0.36, 0.45, 0.58) : pow(painted.rgb, vec3(2.2)) + 0.012;
  vec3 n = normalize(vNormal);
  // Snow is the only bright ground. It is uneven, and it glitters.
  float snow = n.y > 0.9 ? smoothstep(0.26, 0.40, base.b) * smoothstep(1.12, 1.35, base.b / max(base.r, 0.01)) : 0.0;
  if (n.y > 0.9) {
    vec2 p = vAt.xz * 0.055;
    vec2 slope = vec2(clouds(p + vec2(0.35, 0.0)) - clouds(p - vec2(0.35, 0.0)), clouds(p + vec2(0.0, 0.35)) - clouds(p - vec2(0.0, 0.35)));
    n = normalize(vec3(-slope.x * (0.12 + 0.75 * snow), 1.0, -slope.y * (0.12 + 0.75 * snow)));
  }
  vec3 lit = light(vAt, n, 0.12);
  float spark = step(0.9988, hash(floor(vAt.xz * 0.9))) * snow;
  // Road signs stay readable in the dark.
  if (n.y < 0.9) lit += 0.055;
  color = vec4(fogged(base * lit * (1.0 + 4.0 * spark), vAt), 0.0);
}`,
};

// Flat dark marks on the ground: soft shadows under things, and footprints
export const MARK = {
  vertex: `
layout(location = 0) in vec2 corner;
layout(location = 1) in vec4 where;
layout(location = 2) in vec4 look;
uniform mat4 uMatrix;
out vec2 vCorner;
flat out vec2 vLook;
void main() {
  vec2 p = corner * vec2(where.w, look.x);
  float c = cos(where.z), s = sin(where.z);
  vCorner = corner;
  vLook = look.yz;
  gl_Position = uMatrix * vec4(where.x + p.x * c - p.y * s, 0.6, where.y + p.x * s + p.y * c, 1.0);
}`,
  fragment: `
in vec2 vCorner;
flat in vec2 vLook;
out vec4 color;
void main() {
  float dark;
  if (vLook.x < 0.5) dark = pow(max(1.0 - dot(vCorner, vCorner), 0.0), 1.4);
  else if (vLook.x < 1.5) { // a boot: the sole and the heel
    float sole = length((vCorner - vec2(0.32, 0.0)) / vec2(0.62, 0.92));
    float heel = length((vCorner + vec2(0.62, 0.0)) / vec2(0.36, 0.74));
    dark = smoothstep(1.0, 0.8, min(sole, heel));
  } else dark = smoothstep(1.0, 0.7, abs(vCorner.y)) * smoothstep(-1.0, 1.0, vCorner.x) * smoothstep(1.0, 0.92, vCorner.x);
  color = vec4(0.0, 0.0, 0.0, dark * vLook.y);
}`,
};

// Soft round lights and puffs that always face the camera
export const GLOW = {
  vertex: `
layout(location = 0) in vec2 corner;
layout(location = 1) in vec4 where;
layout(location = 2) in vec4 look;
uniform mat4 uMatrix;
uniform vec3 uRight;
uniform vec3 uOver;
out vec2 vCorner;
flat out vec4 vLook;
void main() {
  vCorner = corner;
  vLook = look;
  vec3 at = where.xyz + (uRight * corner.x + uOver * corner.y) * where.w;
  gl_Position = uMatrix * vec4(at, 1.0);
  // As if it were closer by its own size, so the ground never cuts it off
  vec4 closer = uMatrix * vec4(at + cross(uRight, uOver) * where.w, 1.0);
  gl_Position.z = closer.z / closer.w * gl_Position.w;
}`,
  fragment: `
in vec2 vCorner;
flat in vec4 vLook;
out vec4 color;
void main() {
  float far = dot(vCorner, vCorner);
  float soft = pow(max(1.0 - far, 0.0), 2.0);
  if (vLook.a > 1.5) soft = max(0.0, 1.0 - abs(vCorner.x) * 1.0) * max(0.0, 1.0 - abs(vCorner.y) * 14.0) + max(0.0, 1.0 - abs(vCorner.y)) * max(0.0, 1.0 - abs(vCorner.x) * 14.0) + soft * soft * 0.5;
  color = vec4(vLook.rgb * soft, vLook.a > 1.5 ? soft : soft * vLook.a);
}`,
};

// Paints light onto the map of the ground.
export const LAMP = {
  vertex: `
layout(location = 0) in vec2 point;
uniform vec4 uBox;
out vec2 vAt;
void main() {
  vAt = point;
  gl_Position = vec4((point - uBox.xy) * uBox.zw * 2.0 - 1.0, 0.0, 1.0);
}`,
  fragment: `
in vec2 vAt;
uniform vec2 uFrom;
uniform float uRadius;
uniform vec4 uPower;
uniform vec4 uCone; // which way a beam points, and between which angles it fades
out vec4 color;
void main() {
  float far = distance(vAt, uFrom) / uRadius;
  float aside = acos(clamp(dot(normalize(vAt - uFrom + 0.001), uCone.xy), -1.0, 1.0));
  float left = far < 0.55 ? mix(1.0, 0.7, far / 0.55) : mix(0.7, 0.0, (far - 0.55) / 0.45);
  color = uPower * max(left, 0.0) * clamp((uCone.w - aside) / (uCone.w - uCone.z), 0.0, 1.0);
}`,
};

// Layers of cold air that the lights shine through, like a real beam in snow
export const AIR = {
  vertex: `
layout(location = 0) in vec2 corner;
uniform mat4 uMatrix;
uniform vec4 uLightBox;
uniform float uHeight;
out vec2 vAt;
void main() {
  vAt = uLightBox.xy + (corner * 0.5 + 0.5) / uLightBox.zw;
  gl_Position = uMatrix * vec4(vAt.x, uHeight, vAt.y, 1.0);
}`,
  fragment: `${NOISE}
in vec2 vAt;
uniform sampler2D uLight;
uniform sampler2D uTiles;
uniform vec4 uLightBox;
uniform vec2 uTown;
uniform vec3 uFlashColor;
uniform float uHeight;
uniform float uTime;
uniform float uThick;
out vec4 color;
void main() {
  vec4 painted = texture(uLight, (vAt - uLightBox.xy) * uLightBox.zw);
  float smoke = clouds(vAt * 0.035 + vec2(uTime * 0.12 + uHeight * 0.1, uTime * 0.05)) * 1.5 - 0.15;
  float room = texture(uTiles, vAt / uTown).r;
  vec3 lit = uFlashColor * painted.a + painted.rgb * 0.7;
  color = vec4(lit * max(smoke, 0.0) * uThick * mix(1.0, 0.45, room) * smoothstep(60.0, 10.0, abs(uHeight - 30.0)), 0.0);
}`,
};

export const SNOWFALL = {
  vertex: `
layout(location = 0) in vec2 corner;
layout(location = 1) in vec4 seed;
uniform mat4 uMatrix;
uniform vec3 uRight;
uniform vec3 uOver;
uniform vec3 uMiddle;
uniform vec3 uRoomFor;
uniform float uTime;
uniform float uWind;
uniform sampler2D uLight;
uniform sampler2D uTiles;
uniform vec4 uLightBox;
uniform vec2 uTown;
uniform vec3 uSky;
uniform vec3 uFlashColor;
out vec2 vCorner;
flat out vec4 vColor;
void main() {
  float fall = 46.0 * (0.7 + seed.w * 0.6);
  vec3 drift = vec3(22.0 * uWind * (0.6 + seed.w), -fall, 12.0 * uWind * (0.6 + seed.w)) * uTime;
  drift.x += sin(uTime * 1.3 + seed.w * 40.0) * 9.0;
  vec3 from = uMiddle - uRoomFor * vec3(0.5, 0.0, 0.5);
  vec3 p = from + mod(seed.xyz * uRoomFor + drift - from, uRoomFor);
  vec4 painted = textureLod(uLight, (p.xz - uLightBox.xy) * uLightBox.zw, 0.0);
  float room = textureLod(uTiles, p.xz / uTown, 0.0).r;
  float low = smoothstep(130.0, 50.0, p.y);
  vec3 lit = uSky * 4.0 + (painted.rgb * 1.2 + uFlashColor * painted.a * 1.6) * low;
  float size = (0.7 + seed.w * 0.9) * (room > 0.5 ? 0.0 : 1.0);
  vec2 long_ = vec2(1.0, 1.0 + uWind * 0.12);
  vCorner = corner;
  vColor = vec4(lit, 0.75);
  gl_Position = uMatrix * vec4(p + (uRight * corner.x * long_.y + uOver * corner.y) * size, 1.0);
}`,
  fragment: `
in vec2 vCorner;
flat in vec4 vColor;
out vec4 color;
void main() {
  float soft = max(1.0 - dot(vCorner, vCorner), 0.0);
  color = vec4(vColor.rgb * soft, soft * vColor.a * 0.5);
}`,
};

const FULL = `
layout(location = 0) in vec2 corner;
out vec2 vUv;
void main() { vUv = corner * 0.5 + 0.5; gl_Position = vec4(corner, FAR, 1.0); }`;
const COVER = FULL.replace('FAR', '0.0');

// Only seen from the menu, where the camera hangs low
export const SKY = {
  vertex: FULL.replace('FAR', '0.99999'),
  fragment: `${NOISE}
in vec2 vUv;
uniform vec3 uRight;
uniform vec3 uOver;
uniform vec3 uBack;
uniform vec2 uLens;
uniform vec4 uFog;
out vec4 color;
void main() {
  vec2 p = (vUv * 2.0 - 1.0) * uLens;
  vec3 way = normalize(uRight * p.x + uOver * p.y - uBack);
  vec3 sum = mix(uFog.rgb, uFog.rgb * vec3(0.22, 0.27, 0.42), smoothstep(0.0, 0.45, way.y));
  vec2 dome = way.xz / max(way.y + 0.25, 0.05);
  vec2 cell = floor(dome * 90.0);
  sum += vec3(0.7, 0.8, 1.0) * step(0.9965, hash(cell)) * smoothstep(0.08, 0.35, way.y) * 0.35 * smoothstep(0.5, 0.0, length(fract(dome * 90.0) - 0.5));
  sum += vec3(0.02, 0.028, 0.045) * clouds(dome * 5.0) * smoothstep(0.0, 0.2, way.y);
  color = vec4(sum, 0.0);
}`,
};

export const BLUR = {
  vertex: COVER,
  fragment: `
in vec2 vUv;
uniform sampler2D uPicture;
uniform vec2 uStep;
uniform float uBright;
out vec4 color;
void main() {
  vec3 sum = vec3(0.0);
  float all = 0.0;
  for (int i = -4; i <= 4; i++) {
    float share = exp(-float(i * i) / 7.0);
    vec3 c = min(texture(uPicture, vUv + uStep * float(i)).rgb, vec3(12.0));
    if (uBright > 0.0) c *= smoothstep(uBright * 0.7, uBright * 1.8, max(c.r, max(c.g, c.b)));
    sum += c * share;
    all += share;
  }
  color = vec4(sum / all, 1.0);
}`,
};

// The last step: glare, contrast, and the eyes of a zombie
export const FINAL = {
  vertex: COVER,
  fragment: `
in vec2 vUv;
uniform sampler2D uPicture;
uniform sampler2D uGlare;
uniform float uGrey;
uniform float uAlone;
uniform float uBlind;
uniform float uTime;
out vec4 color;
${HASH}
vec3 film(vec3 x) { return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0); }
void main() {
  vec4 seen = texture(uPicture, vUv);
  vec3 c = seen.rgb;
  if (uAlone > 0.0) { // a picture of someone, cut out
    color = vec4(pow(film(c / max(seen.a, 0.01) * 1.5), vec3(1.0 / 2.2)), seen.a);
    return;
  }
  vec3 glare = texture(uGlare, vUv).rgb;
  if (uGrey > 0.0) {
    float bright = dot(c, vec3(0.25, 0.6, 0.15));
    float warm = max(c.r - c.b * 1.6, 0.0);
    c = mix(c, vec3(0.93, 0.98, 1.06) * bright + vec3(1.0, 0.55, 0.2) * warm * 0.25, uGrey * (1.0 - clamp(seen.a, 0.0, 1.0)));
  }
  c += glare * 0.55;
  c = pow(film(c * 1.55), vec3(1.0 / 2.2));
  c += vec3(1.0, 0.86, 0.6) * uBlind;
  vec2 off = vUv - 0.5;
  c *= 1.0 - dot(off, off) * 0.55;
  c += (hash(gl_FragCoord.xy + fract(uTime) * 91.0) - 0.5) * 0.016;
  color = vec4(c, 1.0);
}`,
};
