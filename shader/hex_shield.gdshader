// ==========================================
// 赛博朋克全息蜂窝能量护盾着色器 (Holographic Hex Shield Shader)
// ==========================================
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled;

uniform vec4 shield_color : source_color = vec4(0.1, 0.85, 1.0, 0.8);
uniform vec4 edge_color : source_color = vec4(0.4, 0.95, 1.0, 1.0);
uniform float fresnel_power : hint_range(0.5, 8.0) = 2.5;
uniform float hex_scale : hint_range(1.0, 50.0) = 18.0;
uniform float pulse_speed : hint_range(0.0, 10.0) = 3.0;

// Procedural Hexagon Grid Generator
float hex_grid(vec2 p) {
    vec2 q = vec2(p.x * 2.0 / sqrt(3.0), p.y);
    vec2 i = floor(q);
    vec2 f = fract(q);
    float v = step(0.02, min(f.x, min(f.y, 1.0 - f.x - f.y)));
    return 1.0 - v;
}

void fragment() {
    // Fresnel Rim Glow Calculation
    float NdotV = dot(NORMAL, VIEW);
    float fresnel = pow(1.0 - clamp(abs(NdotV), 0.0, 1.0), fresnel_power);
    
    // Animated Hex Grid UV
    vec2 hex_uv = UV * hex_scale + vec2(0.0, TIME * 0.15);
    float grid = hex_grid(hex_uv * 10.0);

    // Dynamic Energy Pulse
    float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed + UV.y * 10.0);

    vec3 final_color = mix(shield_color.rgb, edge_color.rgb, fresnel * 0.8 + grid * 0.4);
    float final_alpha = clamp((fresnel * 0.85 + grid * 0.35 + pulse * 0.1), 0.05, 0.95);

    ALBEDO = final_color * 1.5;
    ALPHA = final_alpha * shield_color.a;
}
