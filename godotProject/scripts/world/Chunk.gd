## 区块类 - 管理32*32*255的体素数据
class_name Chunk
extends Node3D

## 区块尺寸
const SIZE_X: int = 16
const SIZE_Y: int = 256
const SIZE_Z: int = 16

## 区块坐标
var chunk_x: int = 0
var chunk_z: int = 0

## 方块数据存储
var blocks: Dictionary = {}

## 区块是否已生成
var is_generated: bool = false

## 噪声生成器引用
var noise_generator: NoiseGenerator

## Mesh实例（多个LOD级别）
var mesh_instances: Array[MeshInstance3D] = []
var array_mesh: ArrayMesh

## LOD距离阈值（与加载半径匹配）
const LOD_DISTANCES: Array[int] = [2, 4, 6, 8]  # 4个LOD级别

## 当前LOD级别

const RegionConfig = preload("res://scripts/world/RegionConfig.gd")
const Biome = preload("res://scripts/world/Biome.gd")
var current_lod: int = 0

## 是否需要重建mesh
var needs_rebuild: bool = false

## 区块世界位置（用于距离计算）
var world_position: Vector3

## 需要更新的沙子方块列表
var sand_blocks_to_update: Array[Vector3i] = []

## 碰撞体是否已构建
var collision_built: bool = false

## 预生成的mesh数据缓存（用于多线程）
var mesh_data_ready: bool = false
var exposed_blocks_cache: Array[Vector3i] = []
var cached_vertices: PackedVector3Array = PackedVector3Array()
var cached_normals: PackedVector3Array = PackedVector3Array()
var cached_colors: PackedColorArray = PackedColorArray()
var cached_indices: PackedInt32Array = PackedInt32Array()
var cached_uvs: PackedVector2Array = PackedVector2Array()

## 预定义的材质（避免每次重建时创建新材质）
static var _default_material: Material = null
static var _lod_material: Material = null

## 初始化材质
static func _init_materials():
	if _default_material == null:
		# 创建自定义着色器材质（Minecraft风格）使用纹理图集
		var shader = load("res://block_texture_shader.gdshader")
		print("Chunk: 加载着色器 ", shader)
		_default_material = ShaderMaterial.new()
		_default_material.shader = shader
		# 设置纹理图集（需要存在 block_atlas.png 资源）
		var texture = load("res://assets/block_atlas.png")
		print("Chunk: 加载纹理图集 ", texture)
		if texture:
			_default_material.set_shader_parameter("block_texture_atlas", texture)
			_lod_material = ShaderMaterial.new()
			_lod_material.shader = shader
			_lod_material.set_shader_parameter("block_texture_atlas", texture)
		else:
			_lod_material = ShaderMaterial.new()
			_lod_material.shader = shader
			# 如果没有纹理，使用默认白色（避免错误）
			var white_texture = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
			_default_material.set_shader_parameter("block_texture_atlas", white_texture)
			_lod_material.set_shader_parameter("block_texture_atlas", white_texture)

## 初始化区块
func setup(cx: int, cz: int, noise: NoiseGenerator):
	chunk_x = cx
	chunk_z = cz
	noise_generator = noise

	# 计算并设置区块世界位置
	world_position = Vector3(cx * SIZE_X, 0, cz * SIZE_Z)
	position = world_position  # 关键：设置节点位置！

	# 创建主mesh（不透明方块）
	array_mesh = ArrayMesh.new()
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = array_mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mesh_instance)
	mesh_instances.append(mesh_instance)

	# 创建碰撞体节点
	_collision_node = StaticBody3D.new()
	_collision_node.collision_layer = 1
	_collision_node.collision_mask = 1
	add_child(_collision_node)

	visible = true

var _collision_node: StaticBody3D

## 生成区块地形（同步，用于初始化）
func generate():
	if is_generated:
		return
	
	if not noise_generator:
		return
		
	_generate_terrain_data()
	_decorate_biome()
	needs_rebuild = true  # 确保mesh会被构建
	_build_mesh()

## 异步生成区块地形（协程）
func generate_async():
	if is_generated:
		return
	
	if not noise_generator:
		return
	
	_generate_terrain_data()
	await get_tree().process_frame
	_decorate_biome()
	await get_tree().process_frame
	needs_rebuild = true
	_build_mesh()

## 只生成地形数据（用于多线程）
func generate_data_only():
	if is_generated:
		return
	
	if not noise_generator:
		return
		
	_generate_terrain_data()
	# 在后台线程构建mesh数据（不涉及场景树操作）
	_build_mesh_data()

## 预构建mesh数据（后台线程调用）
func _build_mesh_data():
	# 收集所有暴露的方块
	exposed_blocks_cache.clear()
	for key in blocks.keys():
		var block_id = blocks[key]
		if block_id == BlockType.AIR:
			continue
		
		var pos = Vector3i(key.x, key.y, key.z)
		if _is_block_exposed(pos.x, pos.y, pos.z):
			exposed_blocks_cache.append(pos)
	
	# 构建顶点数据
	cached_vertices.clear()
	cached_normals.clear()
	cached_colors.clear()
	cached_indices.clear()
	cached_uvs.clear()
	
	var face_count = 0
	for pos in exposed_blocks_cache:
		var block_id = blocks.get(Vector3i(pos.x, pos.y, pos.z), BlockType.AIR)
		var color = BlockType.get_color(block_id)
		
		if not has_block(pos.x + 1, pos.y, pos.z):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.RIGHT)
			_add_face(cached_vertices, cached_normals, cached_colors, cached_indices, cached_uvs, Vector3(pos.x + 1, pos.y, pos.z), Vector3.RIGHT, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x - 1, pos.y, pos.z):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.LEFT)
			_add_face(cached_vertices, cached_normals, cached_colors, cached_indices, cached_uvs, Vector3(pos.x, pos.y, pos.z), Vector3.LEFT, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x, pos.y + 1, pos.z):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.UP)
			_add_face(cached_vertices, cached_normals, cached_colors, cached_indices, cached_uvs, Vector3(pos.x, pos.y + 1, pos.z), Vector3.UP, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x, pos.y - 1, pos.z):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.DOWN)
			_add_face(cached_vertices, cached_normals, cached_colors, cached_indices, cached_uvs, Vector3(pos.x, pos.y, pos.z), Vector3.DOWN, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x, pos.y, pos.z + 1):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.BACK)
			_add_face(cached_vertices, cached_normals, cached_colors, cached_indices, cached_uvs, Vector3(pos.x, pos.y, pos.z + 1), Vector3.BACK, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x, pos.y, pos.z - 1):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.FORWARD)
			_add_face(cached_vertices, cached_normals, cached_colors, cached_indices, cached_uvs, Vector3(pos.x, pos.y, pos.z), Vector3.FORWARD, color, uv_rect, face_count)
			face_count += 1
	
	mesh_data_ready = true

## 完成生成（主线程调用，应用预生成的数据）
func finish_generation():
	if not is_generated:
		return
	
	# 应用预生成的mesh数据
	if mesh_data_ready:
		_apply_mesh_data()
	else:
		# 如果没有预生成数据，在这里生成
		needs_rebuild = true
		_build_mesh()

## 应用预生成的mesh数据（主线程快速操作）
func _apply_mesh_data():
	array_mesh.clear_surfaces()
	
	if cached_vertices.size() == 0:
		for mi in mesh_instances:
			mi.visible = false
		return
	
	for mi in mesh_instances:
		mi.visible = true
	
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = cached_vertices
	arrays[Mesh.ARRAY_NORMAL] = cached_normals
	arrays[Mesh.ARRAY_COLOR] = cached_colors
	arrays[Mesh.ARRAY_TEX_UV] = cached_uvs
	arrays[Mesh.ARRAY_INDEX] = cached_indices
	
	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	
	_init_materials()
	mesh_instances[0].material_override = _default_material
	
	# 使用mesh创建trimesh碰撞体（更可靠）
	_build_collision()
	
	# 清理缓存
	cached_vertices.clear()
	cached_normals.clear()
	cached_colors.clear()
	cached_uvs.clear()
	cached_indices.clear()

## 内部地形数据生成
func _generate_terrain_data():
	var world_offset_x = chunk_x * SIZE_X
	var world_offset_z = chunk_z * SIZE_Z
	
	# 全局海平面（暂定64）
	var sea_level: int = 48
	
	for x in range(SIZE_X):
		for z in range(SIZE_Z):
			var world_x = world_offset_x + x
			var world_z = world_offset_z + z
			
			# 获取温度/湿度并确定生物群系
			var temperature = noise_generator.get_temperature(world_x, world_z)
			var humidity = noise_generator.get_humidity(world_x, world_z)
			var biome = Biome.get_biome_from_temperature_humidity(temperature, humidity)

			# 根据噪声值选择地形类型（山地、丘陵、平原、海洋）
			var terrain_noise = noise_generator.get_noise_2d(float(world_x), float(world_z))
			var terrain_type = NoiseGenerator.TerrainType.PLAIN
			if terrain_noise > 0.3:
				terrain_type = NoiseGenerator.TerrainType.MOUNTAIN  # 高地
			elif terrain_noise > 0.1:
				terrain_type = NoiseGenerator.TerrainType.HILL  # 丘陵
			elif terrain_noise < -0.3:
				terrain_type = NoiseGenerator.TerrainType.OCEAN  # 海洋

			# 根据选定的地形类型获取基础高度
			var base_height = noise_generator.get_terrain_height(world_x, world_z, sea_level, 16, terrain_type)
			# 根据生物群系调整高度
			var surface_height = Biome.adjust_height_by_biome(base_height, biome)
			surface_height = clampi(surface_height, 1, SIZE_Y - 1)
			
			# 获取生物群系的表面和地下方块
			var surface_block = Biome.get_surface_block(biome)
			var subsoil_block = Biome.get_subsoil_block(biome)
			
			# 生成方块
			for y in range(surface_height + 1):
				var block_type = BlockType.STONE  # 默认石头
				if y == 0:
					block_type = BlockType.BEDROCK  # 基岩层
				elif y == surface_height:
					block_type = surface_block  # 表面方块
				elif y >= surface_height - 3:
					block_type = subsoil_block  # 地表下3层为地下方块
				else:
					# 使用噪声生成器决定是否生成沙子/砂砾（可选）
					block_type = noise_generator.get_block_type(world_x, y, world_z, surface_height)
				
				if block_type != BlockType.AIR:
					blocks[Vector3i(x, y, z)] = block_type
			
			# 在海平面以下生成水方块（但不在表面高度以上）
			for y in range(sea_level + 1):
				if y > surface_height and y > 0:  # 仅在空气区域且非基岩层生成水
					var key = Vector3i(x, y, z)
					if not blocks.has(key):  # 如果该位置没有被其他方块占据
						blocks[key] = BlockType.WATER
	
	is_generated = true

## 生物群系装饰（植被生成）
func _decorate_biome():
	var world_offset_x = chunk_x * SIZE_X
	var world_offset_z = chunk_z * SIZE_Z
	
	# 遍历地表
	for x in range(SIZE_X):
		for z in range(SIZE_Z):
			var world_x = world_offset_x + x
			var world_z = world_offset_z + z
			
			# 获取温度/湿度并确定生物群系
			var temperature = noise_generator.get_temperature(world_x, world_z)
			var humidity = noise_generator.get_humidity(world_x, world_z)
			var biome = Biome.get_biome_from_temperature_humidity(temperature, humidity)
			var props = Biome.get_biome_properties()
			if not props.has(biome):
				continue
			var prop = props[biome]
			
			# 计算地表高度（与_generate_terrain_data相同）
			var sea_level: int = 48
			# 根据噪声值选择地形类型
			var terrain_noise = noise_generator.get_noise_2d(float(world_x), float(world_z))
			var terrain_type = NoiseGenerator.TerrainType.PLAIN
			if terrain_noise > 0.3:
				terrain_type = NoiseGenerator.TerrainType.MOUNTAIN
			elif terrain_noise > 0.1:
				terrain_type = NoiseGenerator.TerrainType.HILL
			elif terrain_noise < -0.3:
				terrain_type = NoiseGenerator.TerrainType.OCEAN
			var base_height = noise_generator.get_terrain_height(world_x, world_z, sea_level, 16, terrain_type)
			var surface_height = Biome.adjust_height_by_biome(base_height, biome)
			surface_height = clampi(surface_height, 1, SIZE_Y - 1)
			
			# 获取地表方块ID
			var surface_block = get_block(x, surface_height, z)
			# 跳过空气和水面（不在水面生成植被）
			if surface_block == BlockType.AIR or surface_block == BlockType.WATER:
				continue
			
			# 树木生成
			if prop.tree_density > 0 and randf() < prop.tree_density:
				_generate_tree(x, surface_height + 1, z, prop)
			
			# 仙人掌生成
			if prop.cactus_density > 0 and randf() < prop.cactus_density:
				_generate_cactus(x, surface_height + 1, z, prop)

## 生成一棵树
func _generate_tree(base_x: int, base_y: int, base_z: int, prop: Biome.BiomeProperties):
	# 树干高度（3-5格）
	var trunk_height = randi_range(3, 5)
	# 放置原木方块
	for dy in range(trunk_height):
		var y = base_y + dy
		if y >= SIZE_Y:
			break
		# 确保位置是空气（或可替换）
		if get_block(base_x, y, base_z) == BlockType.AIR:
			set_block(base_x, y, base_z, BlockType.LOG)
	
	# 生成树叶
	var top_y = base_y + trunk_height - 1
	# 两层树叶（顶部和顶部上方一层）
	for layer in range(2):
		var leaf_y = top_y + layer
		if leaf_y >= SIZE_Y:
			continue
		# 3x3的树叶层
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				# 第二层跳过中心（让树干露出）
				if layer == 1 and dx == 0 and dz == 0:
					continue
				var leaf_x = base_x + dx
				var leaf_z = base_z + dz
				# 检查是否在区块范围内
				if leaf_x < 0 or leaf_x >= SIZE_X or leaf_z < 0 or leaf_z >= SIZE_Z:
					continue
				# 只在空气位置放置树叶
				if get_block(leaf_x, leaf_y, leaf_z) == BlockType.AIR:
					set_block(leaf_x, leaf_y, leaf_z, BlockType.LEAF)

## 生成仙人掌
func _generate_cactus(base_x: int, base_y: int, base_z: int, prop: Biome.BiomeProperties):
	# 仙人掌高度（1-3格）
	var cactus_height = randi_range(1, 3)
	for dy in range(cactus_height):
		var y = base_y + dy
		if y >= SIZE_Y:
			break
		if get_block(base_x, y, base_z) == BlockType.AIR:
			set_block(base_x, y, base_z, BlockType.CACTUS)

## 设置方块
func set_block(x: int, y: int, z: int, block_id: int):
	var key = Vector3i(x, y, z)
	
	if block_id == BlockType.AIR:
		# 如果是空气，从字典中删除
		blocks.erase(key)
	else:
		blocks[key] = block_id
	
	needs_rebuild = true
	
	# 如果是重力方块（沙子或砂砾），添加到更新列表
	if BlockType.is_gravity_affected(block_id):
		if not key in sand_blocks_to_update:
			sand_blocks_to_update.append(key)

## 获取方块
func get_block(x: int, y: int, z: int) -> int:
	if x < 0 or x >= SIZE_X or y < 0 or y >= SIZE_Y or z < 0 or z >= SIZE_Z:
		return BlockType.AIR
	var key = Vector3i(x, y, z)
	return blocks.get(key, BlockType.AIR)

## 移除方块
func remove_block(x: int, y: int, z: int):
	var key = Vector3i(x, y, z)
	blocks.erase(key)
	needs_rebuild = true

## 检查方块是否存在
func has_block(x: int, y: int, z: int) -> bool:
	# 边界检查：超出范围视为空气（这样边缘方块会有完整的面）
	if x < 0 or x >= SIZE_X or y < 0 or y >= SIZE_Y or z < 0 or z >= SIZE_Z:
		return false
	return blocks.has(Vector3i(x, y, z))

## 检查本区块内的方块（用于跨区块查询，不递归）
func has_block_local(x: int, y: int, z: int) -> bool:
	if x < 0 or x >= SIZE_X or y < 0 or y >= SIZE_Y or z < 0 or z >= SIZE_Z:
		return false
	return blocks.has(Vector3i(x, y, z))

## 构建区块网格
func _build_mesh():
	if not needs_rebuild:
		return

	needs_rebuild = false
	# print("Chunk ", chunk_x, ",", chunk_z, " 重建网格")

	array_mesh.clear_surfaces()

	# 收集所有暴露的方块，并更新缓存供碰撞使用
	exposed_blocks_cache.clear()
	for key in blocks.keys():
		var block_id = blocks[key]
		if block_id == BlockType.AIR:
			continue
		
		var pos = Vector3i(key.x, key.y, key.z)
		if _is_block_exposed(pos.x, pos.y, pos.z):
			exposed_blocks_cache.append(pos)
	
	# print("Chunk ", chunk_x, ",", chunk_z, " 暴露方块数量: ", exposed_blocks_cache.size())
	# 如果没有暴露的方块，隐藏mesh
	if exposed_blocks_cache.size() == 0:
		for mi in mesh_instances:
			mi.visible = false
		return

	for mi in mesh_instances:
		mi.visible = true

	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()
	var uvs = PackedVector2Array()

	var face_count = 0

	# 构建mesh
	for pos in exposed_blocks_cache:
		var block_id = blocks.get(Vector3i(pos.x, pos.y, pos.z), BlockType.AIR)
		# 跳过空气方块
		if block_id == BlockType.AIR:
			continue

		# print("Chunk ", chunk_x, ",", chunk_z, " 方块 pos=", pos, " id=", block_id, " 上方有方块? ", has_block(pos.x, pos.y + 1, pos.z))
		var color = BlockType.get_color(block_id)

		# 添加暴露的面
		if not has_block(pos.x + 1, pos.y, pos.z):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.RIGHT)
			_add_face(vertices, normals, colors, indices, uvs, Vector3(pos.x + 1, pos.y, pos.z), Vector3.RIGHT, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x - 1, pos.y, pos.z):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.LEFT)
			_add_face(vertices, normals, colors, indices, uvs, Vector3(pos.x, pos.y, pos.z), Vector3.LEFT, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x, pos.y + 1, pos.z):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.UP)
			_add_face(vertices, normals, colors, indices, uvs, Vector3(pos.x, pos.y + 1, pos.z), Vector3.UP, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x, pos.y - 1, pos.z):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.DOWN)
			_add_face(vertices, normals, colors, indices, uvs, Vector3(pos.x, pos.y, pos.z), Vector3.DOWN, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x, pos.y, pos.z + 1):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.BACK)
			_add_face(vertices, normals, colors, indices, uvs, Vector3(pos.x, pos.y, pos.z + 1), Vector3.BACK, color, uv_rect, face_count)
			face_count += 1
		if not has_block(pos.x, pos.y, pos.z - 1):
			var uv_rect = BlockType.get_uv_rect(block_id, Vector3.FORWARD)
			_add_face(vertices, normals, colors, indices, uvs, Vector3(pos.x, pos.y, pos.z), Vector3.FORWARD, color, uv_rect, face_count)
			face_count += 1

	# 只添加一个 surface（不透明方块）
	if vertices.size() > 0:
		var arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	# 使用预定义的材质
	_init_materials()
	if current_lod >= 3:
		mesh_instances[0].material_override = _lod_material
	else:
		mesh_instances[0].material_override = _default_material

	_build_collision()

## 根据玩家距离更新可见性
func update_visibility(player_world_pos: Vector3):
	var distance = world_position.distance_to(player_world_pos) / SIZE_X

	# 计算LOD级别
	var new_lod = 0
	for i in range(LOD_DISTANCES.size()):
		if distance > LOD_DISTANCES[i]:
			new_lod = i + 1

	# 如果LOD改变，只更新材质（不重建mesh，避免卡顿）
	if new_lod != current_lod:
		current_lod = new_lod
		_init_materials()
		if current_lod >= 3:
			mesh_instances[0].material_override = _lod_material
		else:
			mesh_instances[0].material_override = _default_material

	# 根据距离设置mesh可见性（但保持碰撞体始终有效）
	var should_be_visible = distance <= LOD_DISTANCES.back() + 2
	
	# 只更新mesh可见性，不更新整个节点可见性（保持碰撞）
	for mi in mesh_instances:
		mi.visible = should_be_visible

## 构建碰撞体 - 只给玩家周围8格内的暴露方块创建碰撞
func _build_collision():
	if not _collision_node:
		return

	# 清除旧碰撞体
	var children = _collision_node.get_children()
	for child in children:
		child.free()
	
	# 检查是否有mesh
	if array_mesh.get_surface_count() == 0:
		collision_built = false
		return
	
	# 获取玩家位置
	var player_pos = Vector3.ZERO
	if GameManager.instance and GameManager.instance.player_node:
		player_pos = GameManager.instance.player_node.global_position
	
	# 计算玩家在区块内的局部位置
	var local_player_pos = player_pos - position
	
	# 只给玩家周围8格内的暴露方块创建碰撞
	var collision_radius = 8.0
	
	var collision_count = 0
	for pos in exposed_blocks_cache:
		var block_id = blocks.get(Vector3i(pos.x, pos.y, pos.z), BlockType.AIR)
		if block_id == BlockType.AIR:
			continue
		
		var block_center = Vector3(pos.x + 0.5, pos.y + 0.5, pos.z + 0.5)
		var dist_to_player = block_center.distance_to(local_player_pos)
		
		# 只有8格内的暴露方块才有碰撞
		if dist_to_player > collision_radius:
			continue
		
		var col = CollisionShape3D.new()
		var box = BoxShape3D.new()
		box.size = Vector3(1, 1, 1)
		col.shape = box
		col.position = block_center
		_collision_node.add_child(col)
		collision_count += 1
	
	collision_built = collision_count > 0

## 检查方块是否暴露

## 检查方块是否暴露
func _is_block_exposed(x: int, y: int, z: int) -> bool:
	if not has_block(x + 1, y, z): return true
	if not has_block(x - 1, y, z): return true
	if not has_block(x, y + 1, z): return true
	if not has_block(x, y - 1, z): return true
	if not has_block(x, y, z + 1): return true
	if not has_block(x, y, z - 1): return true
	return false

## 添加一个面到网格
func _add_face(verts, norms, cols, inds, uvs, pos: Vector3, normal: Vector3, color: Color, uv_rect: Array[Vector2], face_idx: int):
	var base = face_idx * 4

	# 定义四个角（从面外部看：左下->右下->右上->左上）
	var v0: Vector3  # 左下
	var v1: Vector3  # 右下
	var v2: Vector3  # 右上
	var v3: Vector3  # 左上

	if normal == Vector3.RIGHT:  # +X 面
		v0 = Vector3(pos.x, pos.y, pos.z)
		v1 = Vector3(pos.x, pos.y, pos.z + 1)
		v2 = Vector3(pos.x, pos.y + 1, pos.z + 1)
		v3 = Vector3(pos.x, pos.y + 1, pos.z)
	elif normal == Vector3.LEFT:  # -X 面
		v0 = Vector3(pos.x, pos.y, pos.z + 1)
		v1 = Vector3(pos.x, pos.y, pos.z)
		v2 = Vector3(pos.x, pos.y + 1, pos.z)
		v3 = Vector3(pos.x, pos.y + 1, pos.z + 1)
	elif normal == Vector3.UP:  # +Y 顶面
		v0 = Vector3(pos.x, pos.y, pos.z)
		v1 = Vector3(pos.x + 1, pos.y, pos.z)
		v2 = Vector3(pos.x + 1, pos.y, pos.z + 1)
		v3 = Vector3(pos.x, pos.y, pos.z + 1)
	elif normal == Vector3.DOWN:  # -Y 底面
		v0 = Vector3(pos.x, pos.y, pos.z + 1)
		v1 = Vector3(pos.x + 1, pos.y, pos.z + 1)
		v2 = Vector3(pos.x + 1, pos.y, pos.z)
		v3 = Vector3(pos.x, pos.y, pos.z)
	elif normal == Vector3.BACK:  # -Z 面
		v0 = Vector3(pos.x, pos.y, pos.z)
		v1 = Vector3(pos.x + 1, pos.y, pos.z)
		v2 = Vector3(pos.x + 1, pos.y + 1, pos.z)
		v3 = Vector3(pos.x, pos.y + 1, pos.z)
	else:  # FORWARD +Z 面
		v0 = Vector3(pos.x + 1, pos.y, pos.z)
		v1 = Vector3(pos.x, pos.y, pos.z)
		v2 = Vector3(pos.x, pos.y + 1, pos.z)
		v3 = Vector3(pos.x + 1, pos.y + 1, pos.z)

	verts.append_array([v0, v1, v2, v3])
	for i in range(4):
		norms.append(normal)
		cols.append(color)

	# UV坐标
	var min_uv = uv_rect[0]
	var max_uv = uv_rect[1]
	uvs.append_array([
		Vector2(min_uv.x, max_uv.y),  # v0: 左下
		Vector2(max_uv.x, max_uv.y),  # v1: 右下
		Vector2(max_uv.x, min_uv.y),  # v2: 右上
		Vector2(min_uv.x, min_uv.y)   # v3: 左上
	])

	# 所有面统一使用逆时针索引（从面的外侧看）
	inds.append_array([base, base + 2, base + 1, base, base + 3, base + 2])

## 将局部坐标转换为世界坐标
func local_to_world(x: int, y: int, z: int) -> Vector3i:
	return Vector3i(x + chunk_x * SIZE_X, y, z + chunk_z * SIZE_Z)

## 获取区块键
static func get_chunk_key(cx: int, cz: int) -> Vector2i:
	return Vector2i(cx, cz)
