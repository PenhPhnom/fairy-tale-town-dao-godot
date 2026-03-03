## 区块类 - 管理32*32*255的体素数据
class_name Chunk
extends Node3D

## 区块尺寸
const SIZE_X: int = 32
const SIZE_Y: int = 255
const SIZE_Z: int = 32

## 区块坐标
var chunk_x: int = 0
var chunk_z: int = 0

## 方块数据存储
var blocks: Dictionary = {}

## 区块是否已生成
var is_generated: bool = false

## 噪声生成器引用
var noise_generator: NoiseGenerator

## Mesh实例
var mesh_instance: MeshInstance3D
var array_mesh: ArrayMesh

## 是否需要重建mesh
var needs_rebuild: bool = false

## 需要更新的沙子方块列表
var sand_blocks_to_update: Array[Vector3i] = []

## 初始化区块
func setup(cx: int, cz: int, noise: NoiseGenerator):
	chunk_x = cx
	chunk_z = cz
	noise_generator = noise
	
	array_mesh = ArrayMesh.new()
	mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = array_mesh
	add_child(mesh_instance)
	
	# 创建碰撞体节点
	_collision_node = StaticBody3D.new()
	add_child(_collision_node)

var _collision_node: StaticBody3D

## 生成区块地形
func generate():
	if is_generated:
		return
	
	if not noise_generator:
		return
		
	var world_offset_x = chunk_x * SIZE_X
	var world_offset_z = chunk_z * SIZE_Z
	
	for x in range(SIZE_X):
		for z in range(SIZE_Z):
			var world_x = world_offset_x + x
			var world_z = world_offset_z + z
			
			var surface_height = noise_generator.get_terrain_height(world_x, world_z)
			surface_height = clampi(surface_height, 1, SIZE_Y - 1)
			
			for y in range(surface_height + 1):
				var block_type = noise_generator.get_block_type(world_x, y, world_z, surface_height)
				if block_type != BlockType.AIR:
					set_block(x, y, z, block_type)
	
	is_generated = true
	needs_rebuild = true
	_build_mesh()

## 设置方块
func set_block(x: int, y: int, z: int, block_id: int):
	var key = Vector3i(x, y, z)
	blocks[key] = block_id
	needs_rebuild = true
	
	if block_id == BlockType.SAND:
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
	return blocks.has(Vector3i(x, y, z))

## 构建区块网格
func _build_mesh():
	if not needs_rebuild:
		return
	
	needs_rebuild = false
	
	array_mesh.clear_surfaces()
	
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()
	
	var face_count = 0
	
	for key in blocks.keys():
		var block_id = blocks[key]
		if block_id == BlockType.AIR:
			continue
		
		var x = key.x
		var y = key.y
		var z = key.z
		
		var block_data = BlockType.get_block_data(block_id)
		var color = block_data.color
		
		# 只添加暴露的面
		if not has_block(x + 1, y, z):
			_add_face(vertices, normals, colors, indices, Vector3(x + 1, y, z), Vector3.RIGHT, color, face_count)
			face_count += 1
		
		if not has_block(x - 1, y, z):
			_add_face(vertices, normals, colors, indices, Vector3(x, y, z), Vector3.LEFT, color, face_count)
			face_count += 1
		
		if not has_block(x, y + 1, z):
			_add_face(vertices, normals, colors, indices, Vector3(x, y + 1, z), Vector3.UP, color, face_count)
			face_count += 1
		
		if not has_block(x, y - 1, z):
			_add_face(vertices, normals, colors, indices, Vector3(x, y, z), Vector3.DOWN, color, face_count)
			face_count += 1
		
		if not has_block(x, y, z + 1):
			_add_face(vertices, normals, colors, indices, Vector3(x, y, z + 1), Vector3.BACK, color, face_count)
			face_count += 1
		
		if not has_block(x, y, z - 1):
			_add_face(vertices, normals, colors, indices, Vector3(x, y, z), Vector3.FORWARD, color, face_count)
			face_count += 1
	
	if vertices.size() == 0:
		return
	
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	
	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED  # 双面渲染
	mesh_instance.material_override = material
	
	# 创建碰撞体 - 为每个方块创建Box碰撞体
	if _collision_node:
		for key in blocks.keys():
			var block_id = blocks[key]
			if block_id == BlockType.AIR:
				continue
			
			var x = key.x
			var y = key.y
			var z = key.z
			
			# 只为暴露的方块创建碰撞体
			if _is_block_exposed(x, y, z):
				var col = CollisionShape3D.new()
				var box = BoxShape3D.new()
				box.size = Vector3(1, 1, 1)
				col.shape = box
				col.position = Vector3(x + 0.5, y + 0.5, z + 0.5)
				_collision_node.add_child(col)
	
	print("Chunk %d,%d: %d blocks, %d faces" % [chunk_x, chunk_z, blocks.size(), face_count])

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
func _add_face(verts, norms, cols, inds, pos: Vector3, normal: Vector3, color: Color, face_idx: int):
	var base = face_idx * 4
	var v0: Vector3
	var v1: Vector3
	var v2: Vector3
	var v3: Vector3
	
	if normal == Vector3.RIGHT:
		v0 = Vector3(pos.x, pos.y, pos.z)
		v1 = Vector3(pos.x, pos.y, pos.z + 1)
		v2 = Vector3(pos.x, pos.y + 1, pos.z + 1)
		v3 = Vector3(pos.x, pos.y + 1, pos.z)
	elif normal == Vector3.LEFT:
		v0 = Vector3(pos.x, pos.y, pos.z + 1)
		v1 = Vector3(pos.x, pos.y, pos.z)
		v2 = Vector3(pos.x, pos.y + 1, pos.z)
		v3 = Vector3(pos.x, pos.y + 1, pos.z + 1)
	elif normal == Vector3.UP:
		v0 = Vector3(pos.x, pos.y, pos.z)
		v1 = Vector3(pos.x + 1, pos.y, pos.z)
		v2 = Vector3(pos.x + 1, pos.y, pos.z + 1)
		v3 = Vector3(pos.x, pos.y, pos.z + 1)
	elif normal == Vector3.DOWN:
		v0 = Vector3(pos.x, pos.y, pos.z + 1)
		v1 = Vector3(pos.x + 1, pos.y, pos.z + 1)
		v2 = Vector3(pos.x + 1, pos.y, pos.z)
		v3 = Vector3(pos.x, pos.y, pos.z)
	elif normal == Vector3.BACK:
		v0 = Vector3(pos.x, pos.y, pos.z)
		v1 = Vector3(pos.x + 1, pos.y, pos.z)
		v2 = Vector3(pos.x + 1, pos.y + 1, pos.z)
		v3 = Vector3(pos.x, pos.y + 1, pos.z)
	else:
		v0 = Vector3(pos.x + 1, pos.y, pos.z)
		v1 = Vector3(pos.x, pos.y, pos.z)
		v2 = Vector3(pos.x, pos.y + 1, pos.z)
		v3 = Vector3(pos.x + 1, pos.y + 1, pos.z)
	
	verts.append_array([v0, v1, v2, v3])
	for i in range(4):
		norms.append(normal)
		cols.append(color)
	inds.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

## 将局部坐标转换为世界坐标
func local_to_world(x: int, y: int, z: int) -> Vector3i:
	return Vector3i(x + chunk_x * SIZE_X, y, z + chunk_z * SIZE_Z)

## 获取区块键
static func get_chunk_key(cx: int, cz: int) -> Vector2i:
	return Vector2i(cx, cz)
