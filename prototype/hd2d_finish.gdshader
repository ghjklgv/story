shader_type canvas_item;
render_mode unshaded;
// v0.5 畫面收尾：移軸柔焦帶（相容渲染也有）、暖金高光／冷紫陰影分級、暗角。
uniform bool finish_enabled = true;
uniform float focus_center = 0.56;
uniform float focus_half_width = 0.16;
uniform float tilt_strength = 1.0;

vec3 blur9(sampler2D tex, vec2 uv, vec2 d) {
	vec3 c = texture(tex, uv).rgb * 0.20;
	c += (texture(tex, uv + vec2(d.x, 0.0)).rgb + texture(tex, uv - vec2(d.x, 0.0)).rgb) * 0.12;
	c += (texture(tex, uv + vec2(0.0, d.y)).rgb + texture(tex, uv - vec2(0.0, d.y)).rgb) * 0.12;
	c += (texture(tex, uv + d).rgb + texture(tex, uv - d).rgb + texture(tex, uv + vec2(d.x, -d.y)).rgb + texture(tex, uv + vec2(-d.x, d.y)).rgb) * 0.08;
	return c;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (finish_enabled) {
		// 移軸：上下兩條柔焦帶，上方（遠景）比下方（前景）更糊。
		float off = UV.y - focus_center;
		float edge = smoothstep(focus_half_width, focus_half_width + 0.30, abs(off));
		edge *= off < 0.0 ? 1.0 : 0.8;
		edge *= tilt_strength;
		vec2 d = TEXTURE_PIXEL_SIZE * (1.0 + edge * 3.5);
		vec3 blur = blur9(TEXTURE, UV, d);
		vec3 blur2 = blur9(TEXTURE, UV, d * 2.2);
		col.rgb = mix(col.rgb, mix(blur, blur2, edge), edge * 0.85);
		// 輕微泛光（相容模式沒有原生 glow 時仍有光暈）
		vec3 bloom = max(blur2 - vec3(0.72), vec3(0.0)) * 0.30;
		// 分級：陰影偏冷紫、高光偏暖金，提高飽和
		float luma = dot(col.rgb, vec3(0.2126, 0.7152, 0.0722));
		col.rgb = mix(vec3(luma), col.rgb, 1.05);
		col.rgb += vec3(0.010, -0.004, 0.028) * (1.0 - smoothstep(0.0, 0.45, luma));
		col.rgb += vec3(0.030, 0.012, -0.022) * smoothstep(0.35, 0.95, luma);
		col.rgb = (col.rgb - 0.5) * 1.05 + 0.5;
		col.rgb += bloom;
		float vignette = 1.0 - smoothstep(0.30, 0.78, length((UV - vec2(0.5, 0.52)) * vec2(0.92, 1.0))) * 0.42;
		col.rgb *= mix(vec3(0.86, 0.80, 0.92), vec3(1.0), vignette) * vignette;
	}
	COLOR = vec4(col.rgb, 1.0);
}
