// ==========================================
// 枪口/爆炸/上砸 空气热浪折射扭曲着色器 (Air Heat Distortion Shader)
// ==========================================
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float distortion_strength : hint_range(0.0, 0.2) = 0.05;
uniform float wave_speed : hint_range(0.0, 20.0) = 10.0;

void fragment() {
    vec2 screen_uv = SCREEN_UV;
    
    // Wave distortion noise displacement
    vec2 wave = vec2(
        sin(UV.y * 20.0 + TIME * wave_speed),
        cos(UV.x * 20.0 + TIME * wave_speed)
    ) * distortion_strength * (1.0 - length(UV - vec2(0.5)) * 2.0);

    vec3 distorted_scene = texture(SCREEN_TEXTURE, screen_uv + wave).rgb;
    
    ALBEDO = distorted_scene;
}
