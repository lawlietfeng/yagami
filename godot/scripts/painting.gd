extends RefCounted

# 将手绘衣料细分成网格，接缝、冠顶和鞋底的权重在材质里分别约束。
static func panel(parent: Node, art: Texture2D, surface: Shader,
		columns: int, rows: int) -> MeshInstance2D:
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var stride := columns + 1
	for j in range(rows + 1):
		for i in range(columns + 1):
			var p := Vector2(float(i) / columns, float(j) / rows)
			xy.append(p * art.get_size())
			uv.append(p)
			if j < rows and i < columns:
				var k := j * stride + i
				idx.append_array(PackedInt32Array([k, k+1, k+stride, k+1, k+stride+1, k+stride]))
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = xy
	buffers[Mesh.ARRAY_TEX_UV] = uv
	buffers[Mesh.ARRAY_INDEX] = idx
	var base := ArrayMesh.new()
	base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, buffers, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var node := MeshInstance2D.new()
	node.mesh = base
	node.texture = art
	node.material = ShaderMaterial.new()
	node.material.shader = surface
	parent.add_child(node)
	return node

static func part(parent: Node, art: Texture2D, pivot: Vector2, factor: float) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture = art
	node.centered = false
	node.offset = -pivot
	node.scale = Vector2.ONE * factor
	parent.add_child(node)
	return node

static func shadow(parent: Node, place: Vector2, radius: Vector2, strength: float) -> Sprite2D:
	var s := part(parent, preload("res://assets/stage/soft.png"), Vector2(64, 64), 1.0)
	s.scale = radius / 64.0
	s.modulate = Color(0.056, 0.021, 0.092, strength)
	s.position = place
	s.z_index = -3
	return s
