shader_type spatial;
// 斜陽光束：上亮下淡、左右柔邊，緩慢呼吸；加法混色、不寫深度。
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 beam_color : source_color = vec3(1.0, 0.80, 0.52);
uniform float strength = 0.20;
uniform float phase = 0.0;
instance uniform float seed = 0.0;
void fragment() {
	float across = 1.0 - smoothstep(0.15, 0.5, abs(UV.x - 0.5));
	float along = smoothstep(1.0, 0.25, UV.y) * smoothstep(0.0, 0.18, UV.y);
	float breathe = 0.75 + 0.25 * sin(phase * 0.35 + seed * 2.0);
	// 避免正對鏡頭時變成一條硬線
	float facing = abs(dot(NORMAL, vec3(0.0, 0.0, 1.0)));
	ALBEDO = beam_color * across * along * breathe * strength * smoothstep(0.1, 0.5, facing);
}
