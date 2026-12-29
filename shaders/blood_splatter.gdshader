shader_type canvas_item;

uniform sampler2D splatter_tex : filter_nearest, repeat_disable;

uniform vec2 virtual_resolution = vec2(320.0, 180.0);
uniform float squirt_progress : hint_range(0.0, 1.0) = 0.0;
uniform float drip_progress : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_flash : hint_range(0.0, 1.0) = 0.0;
uniform float master_alpha : hint_range(0.0, 1.0) = 1.0;

float bayer_4x4(ivec2 pos) {
	int x = pos.x & 3;
	int y = pos.y & 3;
	int idx = y * 4 + x;
	const float m[16] = float[16](
		0.0 / 16.0,  8.0 / 16.0,  2.0 / 16.0, 10.0 / 16.0,
		12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0,  6.0 / 16.0,
		3.0 / 16.0, 11.0 / 16.0,  1.0 / 16.0,  9.0 / 16.0,
		15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0,  5.0 / 16.0
	);
	return m[idx] - 0.5;
}

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	ivec2 px = ivec2(floor(UV * virtual_resolution));
	vec2 q_uv = (vec2(px) + vec2(0.5)) / virtual_resolution;

	vec4 base_sample = texture(splatter_tex, q_uv);
	// Radial expansion wave from impact center encoded in .g channel.
	float arrival_gate = step(base_sample.g, squirt_progress * 1.18 - 0.04);
	float base_density = base_sample.r * arrival_gate;

	// Column-varied downward gravity drip stretch fed by drip seeds (.b) and thick lobes (.r).
	float col_seed = hash11(floor(float(px.x) * 0.5));
	float col_drip_len = mix(0.04, 0.24, col_seed * col_seed) * drip_progress;
	float drip_density = 0.0;
	for (int s = 1; s <= 4; s++) {
		float frac = float(s) / 4.0;
		vec2 sample_uv = clamp(q_uv - vec2(0.0, col_drip_len * frac), vec2(0.0), vec2(1.0));
		vec4 above = texture(splatter_tex, sample_uv);
		float above_gate = step(above.g, squirt_progress * 1.18 - 0.04);
		float source_wt = max(above.b, smoothstep(0.62, 0.95, above.r) * 0.72) * above_gate;
		drip_density = max(drip_density, source_wt * (1.0 - frac * 0.38));
	}

	float combined = max(base_density, drip_density * 0.92);
	float bayer = bayer_4x4(px);

	// Bayer-dithered hard PSX alpha cutout along outer splatter mist & drip edges.
	float blood_mask = step(0.24, combined + bayer * 0.19) * step(0.001, squirt_progress);

	// Palette: bright-ish wet core (#8f1116) -> deep crimson (#6e0a0e) -> clotted edge (#2a0406).
	vec3 col_core = vec3(0.561, 0.067, 0.086);
	vec3 col_mid = vec3(0.431, 0.039, 0.055);
	vec3 col_edge = vec3(0.165, 0.016, 0.024);

	float settle = drip_progress * 0.32;
	float core_mix = smoothstep(0.22, 0.85, combined - settle * 0.25 + bayer * 0.10);
	vec3 blood_col = mix(col_edge, col_mid, smoothstep(0.08, 0.55, core_mix));
	blood_col = mix(blood_col, col_core, smoothstep(0.58, 0.98, core_mix));
	// Darken slowly as liquid settles.
	blood_col *= mix(1.0, 0.74, drip_progress);

	float blood_alpha = blood_mask * clamp(mix(0.76, 0.95, core_mix), 0.0, 0.95) * master_alpha;

	// Optional deep-red vignette flash on fatal Player hit.
	float vig_dist = length(q_uv - vec2(0.5));
	float vig = smoothstep(0.24, 0.82, vig_dist) * vignette_flash * 0.62;
	float vig_alpha = step(0.06, vig + bayer * 0.06) * vig;

	vec3 final_col = mix(vec3(0.18, 0.015, 0.02), blood_col, blood_mask);
	float final_alpha = clamp(max(blood_alpha, vig_alpha), 0.0, 0.96);

	COLOR = vec4(final_col, final_alpha);
}
