// Snow on open ground: small and large bumps, soft waves, and single
// crystals that glitter in the light.
uniform sampler2D snow_bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

vec2 slopes(sampler2D from, vec2 at) {
	return texture(from, at).rg * 2.0 - 1.0;
}

// Where the snow points to. y is up
vec3 snow_way(vec2 at, float far) {
	vec2 small = slopes(snow_bumps, at / 2.6);
	mat2 turned = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 large = turned * slopes(snow_bumps, turned * at / 13.0);
	float e = 0.6;
	float here = texture(clouds, at / 70.0).r;
	vec2 waves = vec2(here - texture(clouds, (at + vec2(e, 0.0)) / 70.0).r, texture(clouds, (at + vec2(0.0, e)) / 70.0).r - here) * 2.2;
	vec2 all = small * 0.45 * (1.0 - far) + large * 0.55 + waves;
	return normalize(vec3(all.x, 1.0, -all.y));
}

vec3 snow_color(vec2 at) {
	float a = texture(clouds, at / 41.0).r;
	float b = texture(clouds, at.yx / 9.0).r;
	return mix(vec3(0.66, 0.72, 0.82), vec3(0.86, 0.89, 0.94), clamp(a * 0.7 + b * 0.5, 0.0, 1.0));
}

float dice(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

// 1 where a crystal catches the light
float glitter(vec2 at, vec3 view, float far) {
	vec2 cell = floor(at * 90.0);
	float one = dice(cell);
	return step(0.988, one) * step(0.8, fract(one * 91.0 + dot(view, vec3(7.0, 5.0, 9.0)))) * (1.0 - far);
}
