extends StaticBody3D

var is_ammo_box = true
var weapon_name = "AMMO BOX (补给箱)"
var is_hovered = false

var mesh_instance: MeshInstance3D = null
var outline_material: StandardMaterial3D = null

func _ready():
	add_to_group("Interactable")
	
	# Create a box mesh dynamically
	mesh_instance = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(1.2, 0.8, 0.8)
	mesh_instance.mesh = box_mesh
	add_child(mesh_instance)
	
	# Collision shape
	var col = CollisionShape3D.new()
	var col_shape = BoxShape3D.new()
	col_shape.size = Vector3(1.2, 0.8, 0.8)
	col.shape = col_shape
	add_child(col)
	
	# Cyberpunk emissive neon-green material
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.8, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.6, 0.25)
	mat.emission_energy_multiplier = 1.6
	mesh_instance.material_override = mat

	# Hover outline
	outline_material = StandardMaterial3D.new()
	outline_material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	outline_material.albedo_color = Color(1.0, 0.9, 0.15)
	outline_material.cull_mode = BaseMaterial3D.CULL_FRONT
	outline_material.grow = true
	outline_material.grow_amount = 0.04

func set_hovered(hovered: bool):
	is_hovered = hovered
	if mesh_instance:
		mesh_instance.material_overlay = outline_material if is_hovered else null
