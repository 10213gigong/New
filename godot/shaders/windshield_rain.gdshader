shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform float rain_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glass_tint : source_color = vec4(0.08, 0.20, 0.29, 0.46);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 grid = uv * vec2(34.0, 18.0);
	vec2 cell = floor(grid);
	vec2 local_uv = fract(grid);
	float seed = hash21(cell);
	vec2 drop_center = vec2(
		fract(seed * 7.13 + TIME * 0.035),
		fract(seed * 19.7 - TIME * 0.18)
	);
	float distance_to_drop = length((local_uv - drop_center) * vec2(1.0, 1.8));
	float droplet = 1.0 - smoothstep(0.025, 0.085, distance_to_drop);
	float streak = (1.0 - smoothstep(0.0, 0.035, abs(local_uv.x - drop_center.x))) *
		(1.0 - smoothstep(0.25, 0.9, local_uv.y)) * 0.18;
	float wipe_arc = abs(uv.y - (0.48 + 0.28 * sin(TIME * 2.2 + uv.x * 0.9)));
	float cleared = 1.0 - smoothstep(0.018, 0.065, wipe_arc);
	float water_detail = max(droplet, streak) * (1.0 - cleared * 0.78) * rain_amount;
	ALBEDO = mix(glass_tint.rgb, vec3(0.68, 0.84, 0.97), water_detail * 0.65);
	ROUGHNESS = mix(0.16, 0.32, water_detail);
	METALLIC = 0.12;
	ALPHA = clamp(glass_tint.a + rain_amount * 0.10 + water_detail * 0.18, 0.0, 0.78);
}
