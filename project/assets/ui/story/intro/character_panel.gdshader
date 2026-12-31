shader_type canvas_item;

uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float zoom : hint_range(1.0, 1.20) = 1.03;
uniform float focus_x : hint_range(0.0, 1.0) = 0.565;
uniform float focus_y : hint_range(0.0, 1.0) = 0.495;

void fragment() {
	float vertical = UV.y;
	float left_edge = 0.512 + vertical * 0.036;
	float right_edge = 0.889 + vertical * 0.068;
	float panel_mask = smoothstep(left_edge - 0.0015, left_edge + 0.0015, UV.x);
	panel_mask *= 1.0 - smoothstep(right_edge - 0.0015, right_edge + 0.0015, UV.x);

	float local_x = clamp((UV.x - left_edge) / max(right_edge - left_edge, 0.001), 0.0, 1.0);
	float local_y = vertical;
	float source_u = focus_x + (local_x - 0.5) * ((right_edge - left_edge) / zoom);
	float source_v = focus_y + (local_y - 0.5) / zoom;
	vec2 source_uv = clamp(vec2(source_u, source_v), vec2(0.001), vec2(0.999));
	vec4 sampled = texture(TEXTURE, source_uv);

	float luminance = dot(sampled.rgb, vec3(0.299, 0.587, 0.114));
	vec3 color = mix(vec3(luminance), sampled.rgb, 0.94);
	color *= vec3(0.94, 0.95, 0.925);

	vec2 focus_point = vec2(0.50, 0.275);
	float focus_distance = distance(
		vec2(local_x, local_y),
		focus_point
	);
	float character_focus = 1.0 - smoothstep(0.04, 0.58, focus_distance);
	color *= mix(0.81, 1.08, character_focus * 0.82);

	float side_fade = smoothstep(0.0, 0.085, local_x) * (1.0 - smoothstep(0.925, 1.0, local_x));
	float vertical_fade = 0.84 + 0.16 * smoothstep(0.0, 0.14, local_y);
	color *= mix(0.52, 1.0, side_fade) * vertical_fade;

	COLOR = vec4(color, panel_mask * sampled.a * clamp(reveal, 0.0, 1.0));
}
