shader_type spatial;
#include "snow.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float far = smoothstep(12.0, 60.0, -VERTEX.z);
	vec3 way = snow_way(at.xz, far);
	NORMAL = normalize((VIEW_MATRIX * vec4(way, 0.0)).xyz);
	ALBEDO = snow_color(at.xz);
	float shine = glitter(at.xz, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, smoothstep(2.0, 14.0, -VERTEX.z));
	ROUGHNESS = mix(0.82, 0.12, shine);
	SPECULAR = mix(0.3, 1.0, shine);
}
