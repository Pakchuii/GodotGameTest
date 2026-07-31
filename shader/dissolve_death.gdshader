// ==========================================
// 敌军消融燃尽阵亡着色器 (Enemy Dissolve Burn Death Shader)
// ==========================================
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 burn_color : source_color = vec4(0.1, 0.95, 1.0, 1.0);
uniform float dissolve_progress : hint_range(0.0, 1.0) = 0.0;
uniform float edge_width : hint_range(0.01, 0.2) = 0.08;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
    float n = noise(UV * 15.0 + vec2(0.0, TIME * 0.5));
    float height_gradient = UV.y * 0.5 + n * 0.5;
    
    if (height_gradient < dissolve_progress) {
        discard;
    }
    
    vec3 base_col = albedo_tint.rgb;
    
    // Glowing Burn Edge
    if (height_gradient < dissolve_progress + edge_width) {
        float edge_factor = (height_gradient - dissolve_progress) / edge_width;
        base_col = mix(burn_color.rgb * 4.0, base_col, edge_factor);
    }

    ALBEDO = base_col;
}
