shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float texture_scale = 0.5;
// v0.5 像素化：以世界座標將取樣點吸附到格點（每單位 texel_density 格），
// 再做色階量化，讓 3D 材質與像素角色同一套語言。0 = 關閉。
uniform float texel_density = 44.0;
uniform float color_levels = 32.0;
varying vec3 world_position;
varying vec3 world_normal;

vec3 snap(vec3 p) {
	return texel_density > 0.0 ? (floor(p * texel_density) + 0.5) / texel_density : p;
}

vec3 quantize_luma(vec3 c, float levels) {
	// 只量化亮度、保留色相，避免暗部逐通道量化產生的紅紫偏色。
	float l = max(dot(c, vec3(0.299, 0.587, 0.114)), 0.0001);
	return c * ((floor(l * levels + 0.5) / levels) / l);
}
void vertex() {
	world_position = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec3 weights = pow(abs(world_normal),vec3(8.0));
	weights /= max(0.001,weights.x+weights.y+weights.z);
	vec3 raw = world_position*texture_scale;
	vec3 p = snap(world_position)*texture_scale;
	vec3 color = textureGrad(albedo_texture,p.zy,dFdx(raw.zy),dFdy(raw.zy)).rgb*weights.x
		+ textureGrad(albedo_texture,p.xz,dFdx(raw.xz),dFdy(raw.xz)).rgb*weights.y
		+ textureGrad(albedo_texture,p.xy,dFdx(raw.xy),dFdy(raw.xy)).rgb*weights.z;
	color = color*tint.rgb;
	if (color_levels > 0.0) color = quantize_luma(color,color_levels);
	ALBEDO = color;
	ROUGHNESS = 0.88;
}
