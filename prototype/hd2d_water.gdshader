shader_type spatial;
// v0.5 水面：低粗糙度讓 SSR 與天空反射出現；漣漪以像素格量化；
// 朝彩繪夕陽方向的反射會形成一條閃爍的金色光路。
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float phase = 0.0;
uniform vec3 deep : source_color = vec3(0.045, 0.115, 0.135);
uniform vec3 shallow : source_color = vec3(0.150, 0.270, 0.255);
uniform vec3 glint_color : source_color = vec3(1.00, 0.70, 0.38);
uniform vec3 sun_dir = vec3(0.62, 0.20, -0.78);
uniform float pixel_density = 7.0;
varying vec3 world_position;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}
float waves(vec2 p) {
	return noise2(p * vec2(0.55, 1.4) + vec2(phase * 0.22, phase * 0.08)) * 0.6
		+ noise2(p * vec2(1.3, 2.6) - vec2(phase * 0.16, -phase * 0.21)) * 0.4;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (floor(world_position.xz * pixel_density) + 0.5) / pixel_density;
	float w = waves(p);
	float e = 1.0 / pixel_density;
	float wx = waves(p + vec2(e, 0.0)) - w;
	float wz = waves(p + vec2(0.0, e)) - w;
	vec3 n = normalize(vec3(-wx * 1.6, 1.0, -wz * 1.6));

	float near_bank = smoothstep(-22.0, -6.0, p.y);
	vec3 color = mix(deep, shallow, near_bank * 0.55 + w * 0.22);
	color = floor(color * 40.0 + 0.5) / 40.0;
	ALBEDO = color;

	// 世界座標的反射方向，計算朝向夕陽的閃光路徑
	vec3 view_dir = normalize(world_position - CAMERA_POSITION_WORLD);
	vec3 r = reflect(view_dir, n);
	float toward = max(dot(normalize(r), normalize(sun_dir)), 0.0);
	float sparkle = step(0.62, hash2(floor(p * 1.0) + floor(phase * 2.0 + hash2(floor(p)) * 6.0)));
	float path = pow(toward, 220.0) * 0.8 + pow(toward, 1400.0) * 3.0 * sparkle;
	// 較寬的暖色水面倒影
	float warm = pow(toward, 24.0) * 0.05;
	EMISSION = glint_color * (path * sparkle + warm) + color * 0.10;

	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.05;
	METALLIC = 0.0;
	SPECULAR = 0.55;
}
