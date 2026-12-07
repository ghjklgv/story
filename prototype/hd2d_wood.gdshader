shader_type spatial;
render_mode cull_disabled;
uniform vec4 wood_color : source_color = vec4(0.45,0.31,0.20,1.0);
uniform sampler2D wood_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform float texel_density = 44.0;
uniform float color_levels = 32.0;
varying vec3 world_position;
vec3 quantize_luma(vec3 c, float levels) {
	// 只量化亮度、保留色相，避免暗部逐通道量化產生的紅紫偏色。
	float l = max(dot(c, vec3(0.299, 0.587, 0.114)), 0.0001);
	return c * ((floor(l * levels + 0.5) / levels) / l);
}
void vertex() { world_position = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec3 raw = world_position;
	vec3 p = texel_density > 0.0 ? (floor(raw*texel_density)+0.5)/texel_density : raw;
	float grain = sin(p.y*30.0+p.z*7.0+sin(p.x*5.0)*0.8);
	float knot = sin(p.x*19.0+p.z*11.0+p.y*1.7);
	vec2 uv = vec2(p.x+p.z,p.y)*0.4;
	vec2 ruv = vec2(raw.x+raw.z,raw.y)*0.4;
	vec3 texture_color = textureGrad(wood_texture,uv,dFdx(ruv),dFdy(ruv)).rgb;
	texture_color = mix(vec3(dot(texture_color,vec3(0.333))), texture_color, 0.8);
	// 降低木紋對比，避免量化後出現黑橘相間的硬條紋
	texture_color = mix(vec3(0.42,0.34,0.26), texture_color, 0.45);
	vec3 color = texture_color*wood_color.rgb*2.0*(0.90+grain*0.035+knot*0.02);
	if (color_levels > 0.0) color = quantize_luma(color,color_levels);
	ALBEDO = color;
	ROUGHNESS = 0.9;
}
