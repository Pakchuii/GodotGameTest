extends Node

# Player Visuals & 3D Weapon Model Attachment Manager
var player: CharacterBody3D = null
var skeleton: Skeleton3D = null
var animation_player: AnimationPlayer = null
var mesh_instances: Array = []
var weapon_attachment: BoneAttachment3D = null
var active_weapon_instance: Node3D = null

func setup(player_node: CharacterBody3D):
	player = player_node
	skeleton = player.find_child("*Skeleton*", true, false) as Skeleton3D
	animation_player = player.find_child("*AnimationPlayer*", true, false) as AnimationPlayer
	
	var model_node = player.find_child("CharacterModel", true, false)
	if model_node:
		mesh_instances = CharacterAssetUtils.find_mesh_instances(model_node)
		_apply_tactical_armor_material()

func _apply_tactical_armor_material():
	var armor_mat := StandardMaterial3D.new()
	armor_mat.albedo_color = Color(0.08, 0.095, 0.115)
	armor_mat.metallic = 0.42
	armor_mat.roughness = 0.72
	armor_mat.emission_enabled = true
	armor_mat.emission = Color(0.02, 0.18, 0.32)
	armor_mat.emission_energy_multiplier = 0.45
	CharacterAssetUtils.set_material_override(mesh_instances, armor_mat)

func update_weapon_mesh(active_weapon_type: int):
	if not skeleton:
		return
		
	# Find right hand bone
	var hand_idx = -1
	for bone_name in ["mixamorig:RightHand", "RightHand", "Right_Hand", "Hand.R", "hand.r", "Right_hand"]:
		var idx = skeleton.find_bone(bone_name)
		if idx != -1:
			hand_idx = idx
			break
			
	if hand_idx == -1:
		for i in range(skeleton.get_bone_count()):
			var b_name = skeleton.get_bone_name(i).to_lower()
			if "righthand" in b_name or "hand_r" in b_name or "hand.r" in b_name:
				hand_idx = i
				break
			
	if hand_idx == -1:
		return
		
	# Setup bone attachment
	if weapon_attachment == null or not is_instance_valid(weapon_attachment):
		weapon_attachment = BoneAttachment3D.new()
		weapon_attachment.name = "WeaponBoneAttachment"
		skeleton.add_child(weapon_attachment)
		
	weapon_attachment.bone_name = skeleton.get_bone_name(hand_idx)
	weapon_attachment.bone_idx = hand_idx
		
	for child in weapon_attachment.get_children():
		child.queue_free()
		
	active_weapon_instance = null
	
	if active_weapon_type == -1:
		return
		
	var model_path = ""
	match active_weapon_type:
		0: # RIFLE
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-d.glb"
		1: # PISTOL
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-a.glb"
		2: # SNIPER
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-g.glb"
		3: # SHOTGUN
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-j.glb"
		4, 5: # GREATSWORD / KNIFE
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-e.glb"
			
	if ResourceLoader.exists(model_path):
		var scene = load(model_path)
		if scene:
			active_weapon_instance = scene.instantiate()
			weapon_attachment.add_child(active_weapon_instance)
			active_weapon_instance.position = Vector3(0.0, -0.04, 0.04)
			active_weapon_instance.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			active_weapon_instance.scale = Vector3(1.6, 1.6, 1.6)

func update_model_visibility(is_first_person: bool, is_aiming_sniper: bool):
	var show_mesh = not is_first_person and not is_aiming_sniper
	CharacterAssetUtils.set_meshes_visible(mesh_instances, show_mesh)

func play_anim(anim_name: String, blend_time: float = 0.25, speed: float = 1.0):
	if animation_player:
		CharacterAssetUtils.play_animation(animation_player, anim_name, blend_time, speed)
