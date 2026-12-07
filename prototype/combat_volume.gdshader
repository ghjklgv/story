shader_type canvas_item;
render_mode unshaded;

// Local UV is separate from atlas UV, so neighbouring poses never bleed in.
uniform vec4 atlas_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float anim_time = 0.0;
uniform float enabled_amount : hint_range(0.0, 1.0) = 1.0;
uniform float idle_amount = 1.0;
uniform float lean : hint_range(-1.0, 1.0) = 0.0;
uniform float light_sweep : hint_range(-1.0, 1.0) = 0.0;
varying vec2 local_uv;
varying vec4 ink_modulate;

void vertex() {
	local_uv = (UV - atlas_rect.xy) / atlas_rect.zw;
	ink_modulate = COLOR;
	float x = local_uv.x - 0.5;
	float y = local_uv.y;
	float upper = 1.0 - smoothstep(0.2, 0.97, y);
	float chest = exp(-pow((y - 0.37) * 8.0, 2.0));
	float breath = sin(anim_time * 2.05);
	// Feet stay fixed. Expansion is small and local rather than scaling the card.
	VERTEX.x += enabled_amount * (x * chest * breath * 2.0 * idle_amount + upper * (lean * 11.0 + sin(anim_time * 1.35) * 0.9 * idle_amount));
	VERTEX.y -= enabled_amount * chest * breath * 0.85 * idle_amount;
	float hem = smoothstep(0.42, 0.7, y) * (1.0 - smoothstep(0.9, 0.99, y));
	float edge = smoothstep(0.13, 0.36, abs(x));
	VERTEX.x += enabled_amount * hem * edge * sin(anim_time * 2.2 + y * 9.0) * 2.8;
	// Hair follows the torso with a delayed, small motion.
	VERTEX.x += enabled_amount * (1.0 - smoothstep(0.08, 0.3, y)) * edge * sin(anim_time * 1.6 - 0.7) * 1.6;
}

void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	vec3 original = ink.rgb;
	vec2 p = local_uv;
	float torso = exp(-pow((p.y - 0.43) * 3.0, 2.0));
	float curved_x = clamp((p.x - 0.5) * 1.7, -0.82, 0.82);
	vec3 normal = normalize(vec3(curved_x * torso, (0.45 - p.y) * 0.22, 1.0));
	vec3 key = normalize(vec3(-0.7 + light_sweep * 0.75, -0.35, 0.9));
	float diffuse = max(dot(normal, key), 0.0);
	vec3 warm_light = vec3(1.08, 1.015, 0.91);
	vec3 lit = original * mix(vec3(0.84, 0.88, 0.94), warm_light, diffuse);
	// Narrow alpha-edge rim, restrained enough to preserve painted materials.
	vec2 step_uv = TEXTURE_PIXEL_SIZE * 1.5;
	vec2 bounded = clamp(UV + vec2(step_uv.x, 0.0), atlas_rect.xy + step_uv, atlas_rect.xy + atlas_rect.zw - step_uv);
	float rim = clamp(ink.a - texture(TEXTURE, bounded).a, 0.0, 1.0);
	lit += rim * vec3(0.17, 0.21, 0.25) * 0.65;
	COLOR = vec4(mix(original, lit, enabled_amount), ink.a) * ink_modulate;
}
