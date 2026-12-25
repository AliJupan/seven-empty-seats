shader_type spatial;
render_mode cull_disabled;
// Branches of a fir: snow above, needles below. They sway a little.
uniform sampler2D branch : source_color, filter_linear_mipmap_anisotropic;

varying float hue;

void vertex() {
	vec3 stand = MODEL_MATRIX[3].xyz;
	hue = fract(stand.x * 0.37 + stand.z * 0.73);
	float loose = length(VERTEX.xz) * 0.09;
	VERTEX.x += sin(TIME * 1.1 + stand.x + VERTEX.y * 5.0) * loose * 0.12;
	VERTEX.y += sin(TIME * 1.7 + stand.z + VERTEX.x * 30.0) * loose * 0.06;
}

void fragment() {
	bool above = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).y > -0.12 && FRONT_FACING;
	vec4 color = texture(branch, vec2(UV.x, UV.y * 0.5 + (above ? 0.5 : 0.0)));
	ALBEDO = color.rgb * mix(0.82, 1.12, hue);
	if (!above) {
		ALBEDO *= 0.75;
	}
	ALPHA = clamp(color.a * 1.5, 0.0, 1.0);
	// Branches right in front of the camera would hide everything.
	float near = length(VERTEX);
	float grain = fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584))));
	if (near < mix(1.8, 4.2, grain) && !IN_SHADOW_PASS) {
		discard;
	}
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
