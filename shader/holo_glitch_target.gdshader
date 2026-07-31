// ==========================================
// 赛博朋克 全息扫描故障干扰着色器 (Cyberpunk Hologram Glitch Target Shader)
// ==========================================
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_always, cull_disabled;

uniform vec4 holo_color : source_color = vec4(0.2, 0.95, 1.0, 0.7);
uniform float scanline_frequency : hint_range(10.0, 100.0) = 45.0;
uniform float scanline_speed : hint_range(0.5, 10.0) = 3.5;
uniform float glitch_intensity : hint_range(0.0, 0.5) = 0.08;

float rand(vec2 co) {
    return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
    float g_noise = step(0.92, rand(vec2(trunc(TIME * 15.0), trunc(VERTEX.y * 8.0))));
    VERTEX.x += (rand(vec2(TIME, VERTEX.y)) - 0.5) * glitch_intensity * g_noise;
}

void fragment() {
    // Holographic Scanlines
    float scanline = sin(UV.y * scanline_frequency - TIME * scanline_speed) * 0.5 + 0.5;
    scanline = pow(scanline, 1.5);
    
    // Fresnel Rim Glow
    float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
    
    vec3 final_color = holo_color.rgb * (0.4 + scanline * 0.6 + fresnel * 1.5);
    float alpha = clamp((scanline * 0.5 + fresnel * 0.8) * holo_color.a, 0.1, 0.95);
    
    ALBEDO = final_color;
    ALPHA = alpha;
}
