// ==========================================
// 高度逼真 清澈透明水面与微波波光着色器 (Realistic Transparent Water Shader)
// ==========================================
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled;

uniform vec4 water_color : source_color = vec4(0.12, 0.55, 0.85, 0.55);
uniform vec4 shallow_color : source_color = vec4(0.2, 0.75, 0.95, 0.45);
uniform float wave_speed : hint_range(0.1, 3.0) = 0.8;
uniform float wave_frequency : hint_range(1.0, 30.0) = 12.0;

void vertex() {
    float wave = sin(VERTEX.x * wave_frequency + TIME * wave_speed) * cos(VERTEX.z * wave_frequency + TIME * wave_speed * 1.2);
    VERTEX.y += wave * 0.015;
}

void fragment() {
    // Smooth Water Ripples
    float w1 = sin((UV.x + UV.y) * 25.0 + TIME * wave_speed);
    float w2 = cos((UV.x - UV.y) * 20.0 - TIME * wave_speed * 0.8);
    float ripples = (w1 + w2) * 0.5 + 0.5;
    
    // Fresnel Specular Edge Reflection
    float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
    
    vec3 base_col = mix(shallow_color.rgb, water_color.rgb, ripples * 0.4 + 0.3);
    base_col += vec3(fresnel * 0.35);
    
    ALBEDO = base_col;
    ALPHA = clamp(water_color.a + fresnel * 0.3, 0.35, 0.75);
    METALLIC = 0.1;
    ROUGHNESS = 0.08;
    SPECULAR = 0.95;
}
