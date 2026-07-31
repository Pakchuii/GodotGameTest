// ==========================================
// 电影级 暗角与色差光影增强着色器 (Cinematic Vignette & Lighting Enhancement Shader)
// ==========================================
shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.35;
uniform float vignette_opacity : hint_range(0.0, 1.0) = 0.65;
uniform float chromatic_aberration : hint_range(0.0, 0.01) = 0.0018;

void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 shift = (uv - vec2(0.5)) * chromatic_aberration;
    
    // RGB Chromatic Aberration Optics
    float r = texture(SCREEN_TEXTURE, uv - shift).r;
    float g = texture(SCREEN_TEXTURE, uv).g;
    float b = texture(SCREEN_TEXTURE, uv + shift).b;
    vec3 scene = vec3(r, g, b);
    
    // Vignette Shadow Edge Falloff
    vec2 center_uv = uv - vec2(0.5);
    float dist = length(center_uv);
    float vignette = smoothstep(0.4, 0.85, dist * (1.0 + vignette_intensity));
    
    // Darken shadows around view edges for cinematic contrast
    scene = mix(scene, scene * (1.0 - vignette * vignette_opacity), vignette);
    
    COLOR = vec4(scene, 1.0);
}
