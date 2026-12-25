shader_type spatial;
render_mode cull_disabled;
// A scanned thing. Snow lies on what points up, and iron rusts.
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D surface : filter_linear_mipmap_anisotropic; // shade, roughness, metal
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float color_left = 1.0; // 0 is grey
uniform float snow = 0.0;
uniform float rust = 0.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 color = texture(photo, UV).rgb;
	color = mix(vec3(dot(color, vec3(0.3, 0.59, 0.11))), color, color_left) * tint;
	vec3 kind = texture(surface, UV).rgb;
	float cloud = texture(clouds, at.xz * 0.45 + at.yy * vec2(0.3, 0.2)).r;
	// Rusty veins tell which rocks have iron.
	float vein = smoothstep(0.1, 0.03, abs(cloud - 0.5)) * rust;
	color = mix(color, vec3(0.115, 0.042, 0.02), vein * 0.88);
	vec3 way = texture(bumps, UV).rgb;
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float lies = smoothstep(0.45, 0.62, up.y + (cloud - 0.5) * 0.35) * snow * (1.0 - vein * 0.8);
	ALBEDO = mix(color, vec3(0.82, 0.87, 0.94), lies);
	AO = mix(kind.r, 1.0, lies);
	ROUGHNESS = mix(kind.g, 0.82, lies);
	METALLIC = kind.b * (1.0 - lies);
	NORMAL_MAP = way;
	NORMAL_MAP_DEPTH = 1.0 - lies * 0.8;
}
