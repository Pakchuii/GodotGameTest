// ==========================================
// 赛博朋克受击与低血量 RGB 色散故障后处理着色器 (Cyberpunk Damage Glitch Shader)
// ==========================================
shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;
uniform float rgb_aberration : hint_range(0.0, 0.05) = 0.01;

float random(vec2 st) {
    return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    
    // Horizontal Glitch Slice Displacement
    float slice_y = floor(uv.y * 30.0);
    float noise = random(vec2(slice_y, TIME));
    if (noise < glitch_amount * 0.4) {
        uv.x += (random(vec2(TIME, slice_y)) - 0.5) * 0.08 * glitch_amount;
    }
    
    // Chromatic Aberration (RGB Color Splitting)
    float r = texture(SCREEN_TEXTURE, uv + vec2(rgb_aberration * glitch_amount, 0.0)).r;
    float g = texture(SCREEN_TEXTURE, uv).g;
    float b = texture(SCREEN_TEXTURE, uv - vec2(rgb_aberration * glitch_amount, 0.0)).b;
    
    vec4 scene_color = vec4(r, g, b, 1.0);
    
    // Vignette Red Flash Mix
    vec2 dist_from_center = uv - vec2(0.5);
    float vignette = length(dist_from_center) * 1.4;
    vec3 red_tint = mix(scene_color.rgb, vec3(1.0, 0.1, 0.1), vignette * glitch_amount * 0.7);

    COLOR = vec4(red_tint, clamp(glitch_amount, 0.0, 1.0));
}
