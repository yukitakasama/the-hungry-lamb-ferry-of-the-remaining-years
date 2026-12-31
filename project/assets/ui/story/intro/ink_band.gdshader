shader_type canvas_item;

uniform float band_reveal : hint_range(0.0, 1.0) = 1.0;
uniform float band_opacity : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 point) {
	point = fract(point * vec2(123.34, 456.21));
	point += dot(point, point + 45.32);
	return fract(point.x * point.y);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	local = local * local * (3.0 - 2.0 * local);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

float fbm(vec2 point) {
	float value = 0.0;
	float amplitude = 0.55;
	mat2 rotation = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int index = 0; index < 4; index++) {
		value += value_noise(point) * amplitude;
		point = rotation * point * 2.03 + vec2(13.7, 7.9);
		amplitude *= 0.49;
	}
	return value;
}

void fragment() {
	vec2 pixel = UV * vec2(1920.0, 1080.0);
	float progress = clamp(band_reveal, 0.0, 1.0);
	float reveal_x = progress * 1.16 - 0.08;
	float reveal_noise = (fbm(vec2(UV.y * 28.0, 4.1)) - 0.5) * 0.055;
	reveal_noise += sin(UV.y * 94.0) * 0.0025;
	float reveal_mask = 1.0 - smoothstep(
		reveal_x + reveal_noise - 0.018,
		reveal_x + reveal_noise + 0.014,
		UV.x
	);

	float top_noise = fbm(vec2(UV.x * 17.0, 2.3));
	float bottom_noise = fbm(vec2(UV.x * 19.0, 9.7));
	float top_edge = 0.354 + (top_noise - 0.5) * 0.032 + sin(UV.x * 72.0) * 0.0018;
	float bottom_edge = 0.596 + (bottom_noise - 0.5) * 0.040 + sin(UV.x * 61.0) * 0.0022;
	float inside_band = smoothstep(top_edge - 0.008, top_edge + 0.006, UV.y);
	inside_band *= 1.0 - smoothstep(bottom_edge - 0.006, bottom_edge + 0.010, UV.y);

	float field = sin(pixel.x * 0.0088 + pixel.y * 0.019 + sin(pixel.x * 0.0027) * 1.7);
	field += 0.58 * sin(pixel.x * 0.0185 - pixel.y * 0.031);
	field += 0.32 * sin(pixel.x * 0.034 + pixel.y * 0.052);
	float contour_distance = abs(fract(field * 0.48 + fbm(pixel * 0.0015) * 0.42) - 0.5);
	float contour = 1.0 - smoothstep(0.018, 0.056, contour_distance);

	float wash = fbm(pixel * 0.0036 + vec2(4.2, 8.6));
	float broad_dark = smoothstep(0.42, 0.76, fbm(pixel * 0.0021 + vec2(18.0, 3.0)));
	vec3 band_color = mix(vec3(0.105, 0.128, 0.119), vec3(0.158, 0.182, 0.167), wash);
	band_color = mix(band_color, vec3(0.075, 0.092, 0.089), broad_dark * 0.40);
	band_color = mix(band_color, vec3(0.245, 0.272, 0.258), contour * 0.42);

	float dry_fiber = smoothstep(
		0.30,
		0.72,
		value_noise(vec2(pixel.x * 0.060, UV.y * 430.0))
	);
	float edge_distance = min(UV.y - top_edge, bottom_edge - UV.y);
	float dry_edge = smoothstep(0.0, 0.022, edge_distance);
	float dry_mask = mix(0.62 + dry_fiber * 0.38, 1.0, dry_edge);

	float alpha = inside_band * reveal_mask * dry_mask * clamp(band_opacity, 0.0, 1.0);
	COLOR = vec4(band_color, alpha);
}
