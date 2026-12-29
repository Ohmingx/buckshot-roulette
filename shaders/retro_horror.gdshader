shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

uniform vec2 virtual_resolution = vec2(480.0, 270.0);
uniform float dither_spread : hint_range(0.0, 0.25) = 0.055;
uniform float color_steps : hint_range(2.0, 32.0) = 11.0;
uniform float grain_strength : hint_range(0.0, 0.2) = 0.028;
uniform float aberration_strength : hint_range(0.0, 0.015) = 0.0018;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.48;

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

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 snapped_uv = (floor(SCREEN_UV * virtual_resolution) + vec2(0.5)) / virtual_resolution;
	ivec2 px = ivec2(floor(SCREEN_UV * virtual_resolution));

	vec2 dir = snapped_uv - vec2(0.5);
	float dist = length(dir);
	vec2 ca_offset = dir * dist * aberration_strength;

	float r = texture(screen_texture, clamp(snapped_uv + ca_offset, vec2(0.0), vec2(1.0))).r;
	float g = texture(screen_texture, snapped_uv).g;
	float b = texture(screen_texture, clamp(snapped_uv - ca_offset, vec2(0.0), vec2(1.0))).b;
	vec3 col = vec3(r, g, b);

	// Preserve warm-key vs cool-shadow split while grading into industrial olive-amber.
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 shadow_tint = vec3(0.06, 0.11, 0.10);
	vec3 mid_tint = vec3(0.42, 0.45, 0.28);
	vec3 high_tint = vec3(0.98, 0.80, 0.46);
	vec3 graded = mix(shadow_tint, mid_tint, smoothstep(0.02, 0.45, luma));
	graded = mix(graded, high_tint, smoothstep(0.45, 0.95, luma));
	col = mix(col, graded * max(luma * 1.32, 0.07), 0.44);

	// 4x4 Bayer ordered dithering + palette step crushing.
	float dither = bayer_4x4(px) * dither_spread;
	col = floor(clamp(col + vec3(dither), 0.0, 1.0) * color_steps + 0.5) / color_steps;

	// Subtle animated film grain.
	float noise = (hash12(snapped_uv * virtual_resolution + vec2(fract(TIME * 17.3) * 100.0)) - 0.5) * grain_strength;
	col += vec3(noise);

	// Vignette framing.
	float vig = 1.0 - smoothstep(0.32, 0.92, dist) * vignette_strength;
	col *= vig;

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
