// ==========================================
// 赛博朋克路面积水与雨滴波纹着色器 (Cyberpunk Wet Ground Shader)
// ==========================================
shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.12, 0.15, 0.2, 1.0);
uniform sampler2D base_texture : hint_default_white;
uniform float wetness : hint_range(0.0, 1.0) = 0.85;
uniform float roughness_dry : hint_range(0.0, 1.0) = 0.8;
uniform float roughness_wet : hint_range(0.0, 1.0) = 0.05;
uniform float ripple_speed : hint_range(0.0, 5.0) = 1.5;

float random(vec2 uv) {
    return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
    vec4 tex = texture(base_texture, UV * 10.0);
    vec3 col = base_color.rgb * tex.rgb;
    
    // Rain ripple normal perturbation
    vec2 p = UV * 30.0;
    float time = TIME * ripple_speed;
    float ripple = sin(length(fract(p) - vec2(0.5)) * 12.0 - time * 6.0);
    ripple *= smoothstep(0.5, 0.0, length(fract(p) - vec2(0.5)));
    
    vec3 normal_offset = vec3(ripple * 0.15 * wetness, 1.0, ripple * 0.15 * wetness);

    ALBEDO = col * (1.0 - wetness * 0.3);
    ROUGHNESS = mix(roughness_dry, roughness_wet, wetness);
    METALLIC = wetness * 0.4;
    SPECULAR = wetness * 0.9;
    NORMAL = normalize(normal_offset);
}
