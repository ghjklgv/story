shader_type spatial;
uniform sampler2D paving: source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D soil: source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D turf: source_color, repeat_enable, filter_linear_mipmap;
varying vec2 ground;
void vertex(){ ground=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
	vec2 p=ground;
	vec3 grass=texture(turf,p/2.9).rgb*vec3(.65,.81,.73);
	vec3 dirt=texture(soil,p/3.6).rgb;
	vec3 stone=texture(paving,p/3.5).rgb;
	float verge=(grass.g-.26)*1.4+.16*sin(2.3*p.y+.9*p.x);
	float street=abs(p.x-(2.2+1.8*sin(p.y*.28+.45)));
	float spur=abs(p.y+4.6+.15*p.x);
	float paving_mask=1.-smoothstep(.85,1.34,min(street,spur)+verge);
	float clearing=length((p-vec2(-1.3,-.1))*vec2(.67,1.0));
	float green=smoothstep(1.65,3.00,clearing+verge)*smoothstep(1.18,2.0,min(street,spur)+verge);
	vec3 base=mix(mix(dirt,stone,paving_mask),grass,green);
	ALBEDO=mix(vec3(dot(base,vec3(.29,.56,.15))),base,.75)*vec3(.87,.88,.80);
	ROUGHNESS=.94;
}
