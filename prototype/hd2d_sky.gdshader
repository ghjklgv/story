shader_type sky;
// 只供環境光與水面反射使用的夕暮天空；畫面上看到的遠景是 hd2d_backdrop。
uniform vec3 zenith : source_color = vec3(0.40, 0.48, 0.66);
uniform vec3 horizon : source_color = vec3(1.00, 0.74, 0.48);
uniform vec3 ground : source_color = vec3(0.24, 0.22, 0.24);

void sky() {
	float h = EYEDIR.y;
	vec3 col = mix(horizon, zenith, smoothstep(0.0, 0.55, h));
	col = mix(col, ground, smoothstep(0.0, -0.25, h));
	float d = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	col += vec3(1.0, 0.66, 0.35) * pow(d, 6.0) * 0.5;
	COLOR = col;
}
