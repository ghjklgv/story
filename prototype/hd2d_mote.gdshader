shader_type spatial;
// 浮塵／螢火：面向攝影機的 4×4 像素光點，以加法混色並交給泛光。
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float energy = 2.0;
varying float seed;

void vertex() {
	seed = float(INSTANCE_ID) * 1.7 + MODEL_MATRIX[3].x;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = (floor(UV * 4.0) + 0.5) / 4.0 - 0.5;
	float core = step(length(p), 0.2);
	float halo = step(length(p), 0.42) * 0.35;
	float flicker = 0.75 + 0.25 * sin(TIME * 3.0 + seed);
	ALBEDO = tint.rgb * energy * max(core, halo) * COLOR.a * flicker;
}
