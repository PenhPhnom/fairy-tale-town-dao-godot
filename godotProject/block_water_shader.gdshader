shader_type spatial;

// 透明水方块渲染模式
render_mode unshaded, depth_draw_alpha_prepass, cull_disabled, blend_mix;
uniform sampler2D block_texture_atlas;

// 模拟Minecraft风格光照：根据法线方向调整亮度
void fragment() {
	vec3 normal = normalize(NORMAL);
	float light = 1.0;
	// 顶部（Y+）更亮，底部（Y-）稍暗，侧面中等
	if (normal.y > 0.5) {
		light = 1.0; // 顶部
	} else if (normal.y < -0.5) {
		light = 0.6; // 底部
	} else {
		light = 0.8; // 侧面
	}
	vec4 tex_color = texture(block_texture_atlas, UV);
	
	// 丢弃完全透明的片段（避免显示空白）
	if (tex_color.a < 0.01) {
		discard;
	}
	
	// 基础颜色（可添加水特有的色调偏移）
	vec3 base_color = tex_color.rgb;
	// 可选：轻微蓝色调
	base_color.b = min(base_color.b + 0.1, 1.0);
	
	ALBEDO = base_color * light;
	ALPHA = tex_color.a;  // 使用纹理的Alpha通道实现半透明
}