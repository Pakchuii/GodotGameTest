// ==========================================
// 战术无人机/探测小车 深度重建视线遮罩着色器 (World Vision Mask Shader)
// ==========================================
shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled;

uniform sampler2D depth_texture : hint_depth_texture;
uniform sampler2D visual_mask : repeat_disable;
uniform vec2 offset = vec2(0.0, 0.0);
uniform float normal_bias = 0.05;
instance uniform float max_height = 32.0;

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
    float depth = texture(depth_texture, SCREEN_UV).x;
    vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
    vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
    view.xyz /= view.w;
    float linear_depth = -view.z;
    vec4 world = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
    vec3 world_position = world.xyz / world.w;
    vec3 world_normal = normalize(cross(dFdy(world_position), dFdx(world_position)));
    world_position += world_normal * normal_bias;
    
    if (world_position.y > max_height) {
        discard;
    }
    
    vec2 uv = (world_position.xz - offset + 12.0) / 24.0;
    ALBEDO = vec3(0.0);
    ALPHA = min(1.0 - texture(visual_mask, uv).r, 0.95);
}
