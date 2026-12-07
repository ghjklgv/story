shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D leaf_texture : source_color, filter_nearest_mipmap, repeat_disable;
uniform float phase = 0.0;
uniform vec4 tint : source_color = vec4(0.86,0.90,0.70,1.0);
// v0.5：卡片以 96×96 虛擬像素取樣；blossom > 0 時在亮部長出粉白花簇。
uniform float pixel_grid = 160.0;
uniform float blossom = 0.0;
uniform float blossom_density = 0.70;
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec3 quantize_luma(vec3 c, float levels) {
	// 只量化亮度、保留色相，避免暗部逐通道量化產生的紅紫偏色。
	float l = max(dot(c, vec3(0.299, 0.587, 0.114)), 0.0001);
	return c * ((floor(l * levels + 0.5) / levels) / l);
}
void vertex() {
	VERTEX.x += sin(phase*0.7+VERTEX.y*0.8+MODEL_MATRIX[3].x)*0.035*UV.y;
}
void fragment() {
	vec2 uv = (floor(UV*pixel_grid)+0.5)/pixel_grid;
	vec4 leaf = texture(leaf_texture,uv);
	vec3 color = leaf.rgb*tint.rgb;
	if (blossom > 0.0) {
		vec2 cell = floor(UV*pixel_grid/4.0);
		float flower = step(blossom_density, hash2(cell)) * step(0.5, leaf.a);
		vec3 petal = mix(vec3(0.95,0.58,0.68), vec3(1.0,0.82,0.86), hash2(cell+7.0));
		color = mix(color, petal, flower*blossom);
	}
	color = quantize_luma(color,32.0);
	ALBEDO = color;
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	ROUGHNESS = 1.0;
	// 薄葉透光：背光時邊緣微亮
	BACKLIGHT = vec3(0.35,0.30,0.12);
}
