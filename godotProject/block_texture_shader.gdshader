shader_type spatial;

render_mode unshaded, depth_draw_opaque, cull_disabled;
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

	ALBEDO = tex_color.rgb * light;
	// ALPHA = tex_color.a;  // 强制完全不透明，避免因纹理Alpha值导致的显示异常
}

