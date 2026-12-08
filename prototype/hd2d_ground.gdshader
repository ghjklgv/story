shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec4 stone_color : source_color = vec4(0.52, 0.46, 0.33, 1.0);
uniform sampler2D stone_texture : source_color, repeat_enable, filter_linear_mipmap;
// v0.5：世界座標像素吸附 + 色階量化 + 暖色偏移與局部對比，讓石板讀起來像像素畫。
uniform float texel_density = 40.0;
uniform float color_levels = 32.0;
uniform vec3 warm_tint : source_color = vec3(1.30, 1.16, 0.94);
varying vec3 world_position;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
vec3 quantize_luma(vec3 c, float levels) {
	// 只量化亮度、保留色相，避免暗部逐通道量化產生的紅紫偏色。
	float l = max(dot(c, vec3(0.299, 0.587, 0.114)), 0.0001);
	return c * ((floor(l * levels + 0.5) / levels) / l);
}
void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 raw = world_position.xz;
	vec2 p = texel_density > 0.0 ? (floor(raw*texel_density)+0.5)/texel_density : raw;
	vec2 uv = p*0.26;
	vec2 gx = dFdx(raw*0.26);
	vec2 gy = dFdy(raw*0.26);
	vec3 color = textureGrad(stone_texture,uv,gx,gy).rgb;
	// 局部對比：石縫更深、石面更亮，模擬像素畫的明確分面。
	float luma = dot(color,vec3(0.333));
	color = mix(vec3(luma), color, 0.25);
	color = mix(color*0.80, color*1.18, smoothstep(0.18,0.55,luma));
	float patch = sin(p.x*0.36+sin(p.y*0.29))*sin(p.y*0.41);
	float wear = smoothstep(0.2,0.9,patch)*0.16;
	color = mix(color,vec3(0.12,0.115,0.085),wear)*(0.88+patch*0.06);
	// 主要動線（逐漸磨亮、偏暖的塵土）
	float path = exp(-pow((p.y+1.2-p.x*0.18)/3.2,2.0));
	color = mix(color, color*vec3(1.12,1.02,0.86)+vec3(0.03,0.02,0.0), path*0.45);
	color *= warm_tint;
	if (color_levels > 0.0) color = quantize_luma(color,color_levels);
	ALBEDO = color;
	float height = luma;
	float hx = dot(textureGrad(stone_texture,uv+vec2(1.0/(texel_density*4.0),0.0),gx,gy).rgb,vec3(0.333));
	float hy = dot(textureGrad(stone_texture,uv+vec2(0.0,1.0/(texel_density*4.0)),gx,gy).rgb,vec3(0.333));
	NORMAL_MAP = vec3(0.5+(height-hx)*0.9,0.5+(height-hy)*0.9,1.0);
	ROUGHNESS = 0.92;
}
