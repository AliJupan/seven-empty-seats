shader_type spatial;
// Snow lies where it is flat, and rock shows where it is steep.
#include "snow.gdshaderinc"

varying vec3 at;
varying vec3 up;

void vertex() {
	at = VERTEX;
	up = NORMAL;
}

void fragment() {
	float grain = texture(clouds, at.xz / 160.0).r * 0.6 + texture(clouds, vec2(at.x + at.z, at.y * 2.0) / 55.0).r * 0.4;
	float snowy = smoothstep(0.6, 0.74, normalize(up).y + (grain - 0.5) * 0.5 + at.y * 0.0004);
	vec3 stone = mix(vec3(0.17, 0.18, 0.21), vec3(0.36, 0.36, 0.38), texture(clouds, vec2(at.x - at.z, at.y * 3.0) / 90.0).r);
	ALBEDO = mix(stone, vec3(0.8, 0.85, 0.93), snowy);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
