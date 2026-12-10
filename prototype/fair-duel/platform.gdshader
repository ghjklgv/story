shader_type spatial;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 world_point;
varying vec3 surface_axis;
void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	surface_axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 n = abs(surface_axis);
	vec2 uv = n.y > 0.55 ? world_point.xz : (n.x > n.z ? world_point.zy : world_point.xy);
	vec3 grain = texture(timber, uv / vec2(2.4, 1.45)).rgb;
	float value = dot(grain, vec3(.30,.56,.14));
	ALBEDO = mix(grain,vec3(value*1.09,value*1.04,value*.92),.54)*.83;
	ROUGHNESS = .95;
}
