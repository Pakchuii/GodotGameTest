extends RigidBody3D

@export var weapon_type: int = 0
@export var ammo: int = 30
@export var reserve_ammo: int = 90
@export var weapon_name: String = "RIFLE"

@onready var mesh_instance = $MeshInstance3D

var is_hovered = false
var outline_material: StandardMaterial3D
var pickup_cooldown = 1.2 # Cooldown in seconds before it can be auto-picked up

func _physics_process(delta):
	if pickup_cooldown > 0.0:
		pickup_cooldown -= delta

func _ready():
	# Load actual weapon GLB models if available
	var glb_path = ""
	match weapon_type:
		0: glb_path = "res://kenney_blaster-kit_2.1/Models/GLB format/blaster-d.glb" # RIFLE
		1: glb_path = "res://kenney_blaster-kit_2.1/Models/GLB format/blaster-a.glb" # PISTOL
		3: glb_path = "res://kenney_blaster-kit_2.1/Models/GLB format/blaster-g.glb" # SNIPER
		4: glb_path = "res://kenney_blaster-kit_2.1/Models/GLB format/blaster-j.glb" # SHOTGUN
		
	if glb_path != "" and ResourceLoader.exists(glb_path):
		var glb_scene = load(glb_path)
		if glb_scene:
			var instance = glb_scene.instantiate()
			# Scale weapon models to be clearly visible on the floor
			instance.scale = Vector3(1.5, 1.5, 1.5)
			# Center the weapon model on its parent node
			instance.position = Vector3(0, 0, 0)
			add_child(instance)
			if mesh_instance:
				mesh_instance.visible = false # hide default box
	else:
		# Configure fallback base material color based on weapon type
		var new_mat = StandardMaterial3D.new()
		new_mat.roughness = 0.6
		
		match weapon_type:
			0: # RIFLE
				new_mat.albedo_color = Color(0.7, 0.4, 0.1) # Orange-brown
			1: # PISTOL
				new_mat.albedo_color = Color(0.5, 0.5, 0.5) # Gray
			2: # KNIFE
				new_mat.albedo_color = Color(0.3, 0.3, 0.3) # Dark gray
			3: # SNIPER
				new_mat.albedo_color = Color(0.1, 0.5, 0.8) # Blue
			4: # SHOTGUN
				new_mat.albedo_color = Color(0.8, 0.1, 0.1) # Red
			5: # GREATSWORD
				new_mat.albedo_color = Color(1.0, 0.8, 0.0) # Yellow-gold
			6: # GAUNTLET
				new_mat.albedo_color = Color(0.7, 0.2, 1.0) # Bright purple
				
		if mesh_instance:
			mesh_instance.material_override = new_mat

	# Set outline material
	outline_material = StandardMaterial3D.new()
	outline_material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	outline_material.albedo_color = Color(1.0, 0.85, 0.0) # Gold glow
	outline_material.cull_mode = BaseMaterial3D.CULL_FRONT
	outline_material.grow = true
	outline_material.grow_amount = 0.04

	add_to_group("Interactable")

func _set_overlay_recursive(node: Node, mat: Material):
	if node is MeshInstance3D:
		node.material_overlay = mat
	for child in node.get_children():
		_set_overlay_recursive(child, mat)

func set_hovered(hovered: bool):
	is_hovered = hovered
	var mat = outline_material if is_hovered else null
	if mesh_instance and mesh_instance.visible:
		mesh_instance.material_overlay = mat
	
	# Apply overlay to GLB child meshes
	for child in get_children():
		if child.name != "CollisionShape3D" and child.name != "MeshInstance3D":
			_set_overlay_recursive(child, mat)

func interact(player):
	if player and player.has_method("pick_up_weapon"):
		player.pick_up_weapon(weapon_type, ammo, reserve_ammo, weapon_name)
		queue_free()
