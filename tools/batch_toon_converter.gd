# ==========================================
# 二次元/卡通渲染材质一键批量转换工具 Batch Toon Converter Tool
# ==========================================
# 用法：在 Godot 编辑器菜单中选择 文件 -> 运行脚本 (File -> Run)
# 将当前打开的 3D 场景中所有的 StandardMaterial3D 材质一键替换为自定义 Toon Shader
@tool
extends EditorScript

const TOON = preload("res://shader/toon.gdshader")

func _run() -> void:
	var root = get_scene()
	if not root:
		print("❌ 请先在编辑器中打开一个 3D 场景！")
		return
		
	var count_replaced = 0
	for node in get_all_children(root):
		if node is MeshInstance3D and node.mesh:
			var mesh: Mesh = node.mesh
			var count: int = mesh.get_surface_count()
			for i in range(count):
				var material = node.get_surface_override_material(i)
				if not material:
					material = mesh.surface_get_material(i)
					
				if material is StandardMaterial3D:
					var old_mat: StandardMaterial3D = material
					var new_mat: ShaderMaterial = ShaderMaterial.new()
					if ResourceLoader.exists("res://shader/toon.gdshader"):
						new_mat.shader = TOON
						new_mat.set_shader_parameter("base_tex", old_mat.albedo_texture)
						node.set_surface_override_material(i, new_mat)
						count_replaced += 1

	print("✅ 成功将 %d 个材质一键转换为 Toon 卡通渲染材质！" % count_replaced)

func get_all_children(in_node, children_acc = []):
	children_acc.push_back(in_node)
	for child in in_node.get_children():
		children_acc = get_all_children(child, children_acc)
	return children_acc
