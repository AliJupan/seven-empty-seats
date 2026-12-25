shader_type spatial;
// Asphalt that shows where wheels went. UV is how far, in meters, from the
// middle of the road, and at a crossing also from the middle of the other.
#include "snow.gdshaderinc"
uniform sampler2D asphalt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slush : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float half_width = 4.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// 0 bare, 1 deep in snow
float cover(float aside) {
	aside = abs(aside);
	float lane = abs(aside - half_width * 0.5); // each side has one lane with two tracks
	float track = smoothstep(0.18, 0.75, abs(lane - 0.75));
	return max(track * 0.62, smoothstep(half_width - 1.1, half_width + 0.15, aside) * 1.3);
}

void fragment() {
	float far = smoothstep(12.0, 60.0, -VERTEX.z);
	float deep = min(cover(UV.x), cover(UV.y));
	float uneven = texture(clouds, at.xz / 7.0).r * 0.6 + texture(clouds, at.zx / 1.7).r * 0.4;
	float snowy = smoothstep(0.38, 0.72, deep + (uneven - 0.5) * 1.1);
	vec3 dirt = texture(slush, at.xz / 3.1).rgb;
	vec3 bare = texture(asphalt, at.xz / 4.0).rgb * 0.62;
	float wet = smoothstep(0.5, 0.2, uneven);
	float grey = smoothstep(0.05, 0.4, snowy) * (1.0 - smoothstep(0.75, 1.0, deep));
	vec3 white = snow_color(at.xz);
	ALBEDO = mix(bare * mix(1.0, 0.6, wet), mix(white, white * dirt * 1.55, grey * 0.8), snowy);
	vec2 rough = slopes(asphalt_bumps, at.xz / 4.0) * (1.0 - far) * 0.8;
	vec3 way = normalize(mix(vec3(rough.x, 1.0, -rough.y), snow_way(at.xz, far), snowy));
	NORMAL = normalize((VIEW_MATRIX * vec4(way, 0.0)).xyz);
	ROUGHNESS = mix(mix(0.85, 0.35, wet), 0.82, snowy);
	SPECULAR = 0.35;
}
