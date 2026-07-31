// ==========================================
// 屏幕空间二次元/美漫 极细精细描边着色器 (Subtle Anime Edge Outline Shader)
// ==========================================
shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform vec4 outline_color : source_color = vec4(0.08, 0.08, 0.12, 0.6);
uniform float edge_threshold : hint_range(0.05, 0.8) = 0.28;
uniform float line_width : hint_range(0.2, 2.0) = 0.45;

float get_lum(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
    vec2 texel = vec2(line_width) / vec2(textureSize(SCREEN_TEXTURE, 0));
    vec2 uv = SCREEN_UV;
    
    vec4 center_color = texture(SCREEN_TEXTURE, uv);
    float l_center = get_lum(center_color.rgb);
    float l_left   = get_lum(texture(SCREEN_TEXTURE, uv + vec2(-texel.x, 0.0)).rgb);
    float l_right  = get_lum(texture(SCREEN_TEXTURE, uv + vec2(texel.x, 0.0)).rgb);
    float l_up     = get_lum(texture(SCREEN_TEXTURE, uv + vec2(0.0, -texel.y)).rgb);
    float l_down   = get_lum(texture(SCREEN_TEXTURE, uv + vec2(0.0, texel.y)).rgb);
    
    float diff = abs(l_center - l_left) + abs(l_center - l_right) + abs(l_center - l_up) + abs(l_center - l_down);
    
    if (diff > edge_threshold) {
        COLOR = mix(center_color, outline_color, outline_color.a * smoothstep(edge_threshold, edge_threshold + 0.15, diff));
    } else {
        COLOR = center_color;
    }
}
