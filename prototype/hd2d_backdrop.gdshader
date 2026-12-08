shader_type spatial;
// 彩繪遠景環幕：不受光、不吃霧，以虛擬解析度量化成像素畫，再交給景深柔化。
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform float arc_from = -3.40;
uniform float arc_to = 0.26;
uniform float sun_azimuth = -0.9;
uniform vec2 virtual_resolution = vec2(1100.0, 130.0);
uniform vec3 zenith : source_color = vec3(0.42, 0.50, 0.68);
uniform vec3 upper : source_color = vec3(0.78, 0.62, 0.66);
uniform vec3 horizon : source_color = vec3(1.00, 0.76, 0.48);
uniform vec3 sun_core : source_color = vec3(1.00, 0.93, 0.74);
uniform vec3 far_ridge : source_color = vec3(0.70, 0.55, 0.62);
uniform vec3 mid_ridge : source_color = vec3(0.45, 0.42, 0.52);
uniform vec3 near_bank : source_color = vec3(0.20, 0.24, 0.25);
uniform vec3 water_far : source_color = vec3(0.55, 0.47, 0.44);

float hash(float n) { return fract(sin(n) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}
float ridge(float x, float scale, float seed) {
	float h = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		h += (1.0 - abs(noise(x * scale + seed) * 2.0 - 1.0)) * a;
		scale *= 2.1;
		a *= 0.48;
	}
	return h;
}

void fragment() {
	// 像素格：讓遠景與角色、材質同一套像素語言。
	vec2 uv = (floor(UV * virtual_resolution) + 0.5) / virtual_resolution;
	float azimuth = mix(arc_from, arc_to, uv.x);
	float v = uv.y;
	float x = uv.x * 60.0;

	// 天空
	vec3 sky = mix(horizon, upper, smoothstep(0.16, 0.62, v));
	sky = mix(sky, zenith, smoothstep(0.55, 1.0, v));
	float da = azimuth - sun_azimuth;
	vec2 sun_offset = vec2(da * 3.2, (v - 0.36) * 2.4);
	float sun_d = length(sun_offset);
	sky += vec3(1.0, 0.62, 0.30) * exp(-sun_d * 1.6) * 0.55;
	sky += vec3(1.0, 0.80, 0.52) * exp(-sun_d * 5.0) * 0.55;
	sky = mix(sky, sun_core * 1.6, smoothstep(0.075, 0.055, sun_d));

	// 雲帶：水平拉長、下緣被夕陽染暖
	float cloud = noise2(vec2(x * 0.22, v * 14.0)) * 0.6 + noise2(vec2(x * 0.55, v * 30.0)) * 0.4;
	float band = smoothstep(0.44, 0.56, v) * (1.0 - smoothstep(0.80, 0.96, v));
	float cloud_mask = smoothstep(0.58, 0.72, cloud) * band;
	vec3 cloud_col = mix(vec3(0.98, 0.70, 0.52), vec3(0.62, 0.52, 0.62), smoothstep(0.50, 0.90, v));
	cloud_col += vec3(0.35, 0.20, 0.05) * exp(-sun_d * 1.2);
	sky = mix(sky, cloud_col, cloud_mask * 0.75);
	vec3 color = sky;

	// 遠山（最淡，幾乎融進天色）
	float h_far = 0.20 + ridge(x * 0.6, 0.18, 3.0) * 0.34;
	float haze_far = exp(-sun_d * 1.8) * 0.45;
	color = mix(color, mix(far_ridge, horizon, 0.35 + haze_far), step(v, h_far));
	// 中景山（較深、帶一點冷紫）
	float h_mid = 0.13 + ridge(x * 0.6, 0.32, 11.0) * 0.20;
	vec3 mid_col = mix(mid_ridge, horizon, 0.18 + exp(-sun_d * 2.0) * 0.35);
	mid_col *= 0.92 + 0.08 * step(0.5, hash2(floor(vec2(x * 6.0, v * 80.0))));
	color = mix(color, mid_col, step(v, h_mid));
	// 對岸：樹冠剪影與燈火村落
	float trees = 0.085 + noise(x * 3.2) * 0.035 + noise(x * 9.0) * 0.012;
	float village = smoothstep(0.30, 0.0, abs(da - 0.35)) ;
	trees += village * (0.02 + step(0.55, noise(x * 5.0)) * 0.025);
	vec3 bank_col = mix(near_bank, mid_ridge, 0.25 + exp(-sun_d * 2.5) * 0.3);
	color = mix(color, bank_col, step(v, trees));
	float window = step(0.86, hash2(floor(vec2(x * 7.0, v * 120.0)))) * village * step(0.075, v) * step(v, trees - 0.008);
	color = mix(color, vec3(1.0, 0.72, 0.35) * 1.8, window);
	// 水面與水霧
	float waterline = 0.068;
	float glitter = step(0.80, hash2(floor(vec2(x * 4.0 + TIME * 0.0, v * 140.0)))) * exp(-abs(da) * 4.0);
	vec3 water = mix(water_far, horizon * 0.9, exp(-abs(da) * 3.0) * 0.6) + vec3(1.0, 0.75, 0.4) * glitter * 0.6;
	color = mix(color, water, step(v, waterline));
	float mist = exp(-abs(v - 0.075) * 30.0) * 0.55;
	color = mix(color, mix(horizon, vec3(0.95, 0.80, 0.70), 0.4), mist);

	// 色階量化
	color = floor(color * 28.0 + 0.5) / 28.0;
	ALBEDO = color;
}
