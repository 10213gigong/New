shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 line_color : source_color = vec4(0.58, 0.86, 1.0, 1.0);

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float radius = length(centered);
	float angle = atan(centered.y, centered.x);
	float streak_pattern = pow(max(sin(angle * 42.0 + radius * 16.0), 0.0), 26.0);
	float edge_mask = smoothstep(0.24, 0.78, radius);
	float center_fade = 1.0 - smoothstep(0.0, 0.32, radius);
	float alpha = streak_pattern * edge_mask * (1.0 - center_fade) * intensity * 0.26;
	COLOR = vec4(line_color.rgb, alpha);
}
