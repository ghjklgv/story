shader_type spatial;
render_mode cull_disabled;
uniform vec4 leaf_dark : source_color = vec4(0.18,0.28,0.12,1.0);
uniform vec4 leaf_light : source_color = vec4(0.44,0.53,0.25,1.0);
uniform float phase = 0.0;
uniform bool hanging = false;
varying vec3 world_position;
float hash(vec3 p) { return fract(sin(dot(p,vec3(17.1,63.7,23.9)))*43758.54); }
void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	VERTEX.x += sin(phase*0.8+p.x+p.z+VERTEX.y)*0.06;
	world_position = p;
}
void fragment() {
	if (hanging) {
		float leaf = sin(fract(UV.y*8.0)*3.14159);
		if (abs(UV.x-0.5) > 0.07+leaf*0.4) discard;
	}
	float patch = hash(floor(world_position*13.0));
	ALBEDO = mix(leaf_dark.rgb,leaf_light.rgb,patch);
	ROUGHNESS = 1.0;
}
