// ==========================================
// 经典二次元 / Toon 赛博卡通着色器 (Anime Toon Shader)
// ==========================================
shader_type spatial;

uniform sampler2D base_tex : source_color;
uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float shadow_threshold : hint_range(0.0, 1.0) = 0.45;
uniform float shadow_softness : hint_range(0.0, 0.5) = 0.05;

void fragment() {
	vec4 col = texture(base_tex, UV) * albedo_tint;
	ALBEDO = col.rgb;
	ALPHA = col.a;
}

void light() {
	float NdotL = dot(NORMAL, LIGHT);
	float shadow = smoothstep(shadow_threshold - shadow_softness, shadow_threshold + shadow_softness, NdotL);
	vec3 light_final = mix(vec3(0.35, 0.35, 0.45), LIGHT_COLOR, shadow);
	DIFFUSE_LIGHT += ALBEDO * light_final * ATTENUATION;
}
