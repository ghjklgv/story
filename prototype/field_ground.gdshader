shader_type spatial;
render_mode cull_back;
varying vec3 world;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz * vec2(0.95, 1.25);
	p.x += mod(floor(p.y), 2.0) * 0.5;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float stone = smoothstep(0.012, 0.045, edge);
	float variation = hash(cell);
	float grain = hash(floor(world.xz * 35.0));
	vec3 tile = mix(vec3(0.20, 0.22, 0.20), vec3(0.37, 0.37, 0.33), variation) + (grain - 0.5) * 0.025;
	vec3 seam = vec3(0.10, 0.14, 0.095);
	ALBEDO = mix(seam, tile, stone);
	ROUGHNESS = 0.94;
}
