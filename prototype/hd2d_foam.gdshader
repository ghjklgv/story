shader_type spatial;
// 石岸碎浪：UV.x = 沿岸距離，UV.y = 離岸距離（0 = 岸壁）。
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float phase = 0.0;
uniform vec3 foam_color : source_color = vec3(1.0, 0.92, 0.80);

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 cell = floor(vec2(UV.x * 10.0, UV.y * 9.0));
	float n = hash2(cell + floor(phase * 1.5));
	float wave = sin(UV.x * 1.7 - phase * 1.3 + sin(UV.x * 0.6) * 2.0) * 0.5 + 0.5;
	float line = 1.0 - smoothstep(0.0, 0.35 + wave * 0.35, UV.y);
	float ring = smoothstep(0.08, 0.0, abs(UV.y - (0.45 + wave * 0.35))) * 0.6;
	float alpha = max(line * 0.75, ring) * step(0.35, n + line * 0.4);
	ALBEDO = foam_color * 1.15;
	ALPHA = alpha * 0.85;
}
