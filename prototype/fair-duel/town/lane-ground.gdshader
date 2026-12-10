shader_type spatial;

uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap;
uniform bool is_road = false;
uniform vec4 blockout : source_color;

varying vec2 ground_xz;

void vertex() {
	ground_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = ground_xz;
	float centre = mix(50.0, 42.0, smoothstep(10.0, 35.0, p.y));
	float district = (1.0 - smoothstep(9.0, 14.0, abs(p.x - centre)))
		* (1.0 - smoothstep(47.0, 52.0, p.y));
	vec3 turf = texture(grass, p / 3.0).rgb;
	vec3 dirt = texture(earth, p / 3.6).rgb;
	vec3 stone = texture(paving, p / 3.2).rgb;
	float court = 1.0 - smoothstep(2.2, 5.0, distance(p, vec2(49.0, 4.2)));
	vec3 surface = is_road ? mix(dirt, stone, court) : mix(turf, dirt, 0.20);
	ALBEDO = mix(blockout.rgb, surface * 0.80, district);
	ROUGHNESS = 0.95;
}
