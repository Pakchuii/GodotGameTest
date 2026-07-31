// ==========================================
// 狙击全息镜头曲面折射与紫罗兰发光着色器 (Holographic Scope Lens Shader)
// ==========================================
shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float lens_distortion : hint_range(0.0, 0.2) = 0.06;
uniform vec4 coating_color : source_color = vec4(0.6, 0.2, 1.0, 0.35);

void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 center_uv = uv - vec2(0.5);
    float dist = length(center_uv);
    
    // Convex Lens Distortion Refraction
    vec2 distorted_uv = uv + center_uv * dist * lens_distortion;
    vec4 scene = texture(SCREEN_TEXTURE, distorted_uv);
    
    // Iridescent Optical Coating Glow (Violet Edge Fresnel)
    float edge_glow = smoothstep(0.25, 0.5, dist);
    vec3 final_color = mix(scene.rgb, coating_color.rgb, edge_glow * coating_color.a);
    
    COLOR = vec4(final_color, scene.a);
}
