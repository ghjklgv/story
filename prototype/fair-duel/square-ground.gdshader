shader_type spatial;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 ground;
void vertex(){ ground = (MODEL_MATRIX * vec4(VERTEX,1.)).xz; }
void fragment(){
	vec2 p = ground;
	float lane = abs(p.x + .19*p.y + .42*sin(p.y*1.17));
	vec3 stone = texture(paving,p/4.2).rgb;
	vec3 earth = texture(soil,p/3.4).rgb;
	float margin = smoothstep(2.4,4.9,lane + earth.r*.8);
	margin = max(margin, 1.0-smoothstep(1.8,4.0,length((p-vec2(-.8,.25))*vec2(.78,1.0))));
	vec3 tone = mix(stone,earth,margin);
	float value = dot(tone,vec3(.27,.56,.17));
	ALBEDO = mix(vec3(value),tone,.42)*vec3(.68,.75,.83);
	ROUGHNESS = .88;
}
