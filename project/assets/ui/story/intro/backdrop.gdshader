shader_type canvas_item;

uniform vec3 base_color : source_color = vec3(0.040, 0.050, 0.068);
uniform vec3 edge_color : source_color = vec3(0.055, 0.066, 0.083);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.58;

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	local = local * local * (3.0 - 2.0 * local);
	float a = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(cell + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(cell + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(cell + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float vignette = smoothstep(1.35, 0.18, length(centered * vec2(0.82, 1.0)));
	float grain = value_noise(UV * vec2(180.0, 110.0));
	vec3 color = mix(base_color, edge_color, vignette);
	color *= 0.94 + grain * 0.08;
	color *= mix(1.0, 0.78, (1.0 - vignette) * vignette_strength);
	COLOR = vec4(color, 1.0);
}
