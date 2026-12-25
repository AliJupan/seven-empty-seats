shader_type sky;
// A winter sky: blue between clouds from a photo, that take the color of the
// light, and stars at night.
uniform sampler2D photo : repeat_enable, filter_linear;
uniform vec3 top : source_color;
uniform vec3 haze : source_color;
uniform vec3 lit : source_color; // the color of clouds in the light
uniform float day = 1.0;
uniform float storm = 0.0;
uniform float drift = 0.0;
uniform float glow = 0.0; // of a low sun

float dice(vec3 at) {
	return fract(sin(dot(at, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	float high = max(EYEDIR.y, 0.0);
	vec2 at = vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5 + drift, acos(clamp(high, 0.0, 1.0)) / (PI * 0.5));
	at.y = clamp(at.y, 0.004, 0.97);
	float cloud = dot(textureLod(photo, at, 0.0).rgb, vec3(0.3, 0.5, 0.2));
	vec3 clear = mix(haze, top, pow(high, 0.55));
	float thick = clamp(smoothstep(0.6, 1.0, cloud) * 0.85 + storm, 0.0, 1.0);
	vec3 color = mix(clear, lit * (0.35 + 0.75 * cloud), thick * 0.75);
	if (LIGHT0_ENABLED && day > 0.02) {
		float near = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		float seen = 1.0 - storm;
		color += LIGHT0_COLOR * (pow(near, 900.0) * 14.0 * (1.0 - thick * 0.6) + pow(near, 60.0) * 0.35 + pow(near, 7.0) * 0.28 * glow) * seen * day;
	}
	if (day < 0.6) {
		vec3 cell = floor(EYEDIR * 190.0);
		float star = dice(cell);
		vec3 middle = (cell + 0.5) / 190.0;
		float size = smoothstep(0.0022, 0.0004, distance(EYEDIR, normalize(middle)) * (abs(length(middle) - 1.0) < 0.0035 ? 1.0 : 99.0));
		color += vec3(0.8, 0.88, 1.0) * step(0.982, star) * size * (0.25 + fract(star * 71.0)) * (1.0 - day / 0.6) * (1.0 - storm) * (1.0 - thick * 0.7) * smoothstep(0.03, 0.25, high);
		if (LIGHT1_ENABLED) {
			float near = max(dot(EYEDIR, LIGHT1_DIRECTION), 0.0);
			color += vec3(0.75, 0.85, 1.0) * (smoothstep(0.99985, 0.9999, near) * 1.4 + pow(near, 250.0) * 0.06) * (1.0 - storm) * (1.0 - day);
		}
	}
	COLOR = mix(color, haze, smoothstep(0.09, 0.0, EYEDIR.y));
}
