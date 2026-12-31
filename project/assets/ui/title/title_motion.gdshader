shader_type canvas_item;

uniform sampler2D source_texture : source_color, repeat_disable, filter_linear;
uniform sampler2D motion_mask : hint_default_black, repeat_disable, filter_linear;
uniform float motion_strength : hint_range(0.0, 2.0) = 1.0;
uniform float flow_speed : hint_range(0.25, 2.0) = 1.0;
uniform float time_override = -1.0;


void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 zones = texture(motion_mask, uv);
	float foreground = clamp(zones.r, 0.0, 1.0);
	float memory = clamp(zones.g, 0.0, 1.0);
	float wind = clamp(zones.b, 0.0, 1.0);
	float face = clamp(zones.a, 0.0, 1.0);

	float t = (time_override >= 0.0 ? time_override : TIME) * flow_speed;

	// Foreground pair: a 5.4 s breath and a slower shared lean, anchored at the hands.
	float breath = sin(t * TAU / 5.4);
	float lean = sin(t * TAU / 9.8 + 0.65);
	vec2 anchor = vec2(0.505, 0.61);
	vec2 radial = uv - anchor;
	vec2 foreground_offset = radial * vec2(0.0042, 0.0052) * breath;
	foreground_offset += vec2(0.0009 * lean, 0.00045 * cos(t * TAU / 8.1));
	float upper_body = 1.0 - smoothstep(0.27, anchor.y, uv.y);
	foreground_offset.y -= 0.00155 * breath * upper_body;
	foreground_offset *= foreground;

	// Memory pair: slower, wider drift with opposite phases on the two sides.
	float side = smoothstep(0.42, 0.62, uv.x);
	float memory_time = t * 0.68 + side * 1.15;
	vec2 memory_offset = vec2(
		0.0019 * sin(memory_time),
		0.00125 * cos(memory_time * 0.84)
	);
	vec2 memory_detail = vec2(
		0.00055 * sin(t * 1.42 + uv.y * 10.0),
		0.00035 * sin(t * 1.06 + uv.x * 9.0)
	);
	memory_offset += memory_detail * (1.0 - 0.78 * face);
	memory_offset *= memory;

	// Hair, ribbon and cloth: a travelling lateral wave, strongest along the wind mask.
	vec2 flow_direction = normalize(vec2(-0.84, 0.54));
	vec2 flow_normal = vec2(-flow_direction.y, flow_direction.x);
	float strand_phase = dot(uv, flow_direction) * 18.0 + uv.y * 7.5;
	float primary_wave = sin(strand_phase - t * 2.15);
	float secondary_wave = sin(strand_phase * 1.73 + uv.x * 8.0 - t * 3.0);
	vec2 wind_offset = flow_normal * (0.00155 * primary_wave + 0.00052 * secondary_wave);
	wind_offset += flow_direction * 0.00038 * cos(strand_phase - t * 2.15);
	wind_offset *= wind * (0.72 + 0.28 * memory) * (1.0 - 0.82 * face);

	vec2 uv_offset = (foreground_offset + memory_offset + wind_offset) * motion_strength;
	vec2 displaced_uv = clamp(uv + uv_offset, vec2(0.0005), vec2(0.9995));
	vec3 color = texture(source_texture, displaced_uv).rgb;

	// A restrained light stream crosses hair and cloth without flattening dark ink.
	float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
	float warm_wave = 0.5 + 0.5 * sin(t * 1.18 - uv.y * 23.0 + uv.x * 11.0);
	float cool_wave = 0.5 + 0.5 * sin(t * 0.91 + uv.x * 17.0 + uv.y * 8.0);
	float warm_glint = pow(warm_wave, 9.0);
	float cool_glint = pow(cool_wave, 11.0);
	float detail_mask = smoothstep(0.10, 0.66, luma);
	float face_attenuation = 1.0 - 0.80 * face;
	float warm_weight = (foreground * 0.07 + memory * 0.10 + wind * 0.12) * detail_mask * face_attenuation;
	float cool_weight = (memory * 0.11 + wind * 0.06) * detail_mask * face_attenuation;
	color += vec3(0.21, 0.16, 0.11) * warm_glint * warm_weight * motion_strength;
	color += vec3(0.11, 0.14, 0.19) * cool_glint * cool_weight * motion_strength;

	COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), 1.0);
}
