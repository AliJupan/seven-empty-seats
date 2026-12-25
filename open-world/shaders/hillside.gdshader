shader_type spatial;
// Broken rock where it is steep, and snow on every ledge.
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

vec2 bump(sampler2D from, vec2 spot) {
	return texture(from, spot).xy * 2.0 - 1.0;
}

void fragment() {
	vec3 up = normalize(way);
	vec3 much = pow(abs(up), vec3(5.0));
	much /= much.x + much.y + much.z;
	vec3 p = at / 4.5;
	vec3 color = texture(rock, p.zy).rgb * much.x + texture(rock, p.xz).rgb * much.y + texture(rock, p.xy).rgb * much.z;
	vec2 bx = bump(rock_bumps, p.zy);
	vec2 by = bump(rock_bumps, p.xz);
	vec2 bz = bump(rock_bumps, p.xy);
	vec3 rough_way = up + (vec3(0.0, bx.y, bx.x) * much.x + vec3(by.x, 0.0, by.y) * much.y + vec3(bz.x, bz.y, 0.0) * much.z) * 1.3;
	float cloud = texture(clouds, at.zy * 0.19).r * much.x + texture(clouds, at.xz * 0.19).r * much.y + texture(clouds, at.xy * 0.19).r * much.z;
	float lies = smoothstep(0.5, 0.68, up.y * 0.75 + normalize(rough_way).y * 0.25 + (cloud - 0.5) * 0.45);
	lies = max(lies, smoothstep(0.55, 0.15, at.y + (cloud - 0.5) * 0.5)); // blown against its foot
	vec2 soft = bump(snow_bumps, at.xz / 2.6);
	vec3 snow_way = up + vec3(soft.x, 0.0, soft.y) * 0.45;
	color *= mix(vec3(0.17, 0.17, 0.18), vec3(0.3, 0.28, 0.27), texture(clouds, at.zy * 0.07).r * much.x + texture(clouds, at.xz * 0.07).r * much.y + texture(clouds, at.xy * 0.07).r * much.z) / 0.6;
	ALBEDO = mix(color, vec3(0.8, 0.85, 0.93), lies);
	ROUGHNESS = mix(0.95, 0.82, lies);
	SPECULAR = 0.25;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(mix(rough_way, snow_way, lies)), 0.0)).xyz);
}
