class_name CharacterAssetUtils
extends RefCounted

const ANIMATION_FALLBACKS := {
	"A_TPose": ["TPose", "T-Pose"],
	"Idle": ["Idle_A", "Idle_B"],
	"Pistol_Idle": ["Ranged_2H_Aiming", "Ranged_1H_Aiming", "Idle", "Idle_A"],
	"Pistol_Aim_Neutral": ["Ranged_2H_Aiming", "Ranged_1H_Aiming", "Idle"],
	"Pistol_Aim_Up": ["Ranged_2H_Aiming", "Ranged_1H_Aiming", "Idle"],
	"Pistol_Aim_Down": ["Ranged_2H_Aiming", "Ranged_1H_Aiming", "Idle"],
	"Pistol_Shoot": ["Ranged_2H_Shoot", "Ranged_1H_Shoot", "Idle"],
	"Pistol_Reload": ["Ranged_2H_Reload", "Ranged_1H_Reload", "Idle"],
	"Jog_Fwd": ["Run", "Running_A", "Walking_A", "Walk"],
	"Sprint": ["Run", "Running_B", "Running_A"],
	"Walk": ["Walk", "Walking_A"],
	"Walk_Formal": ["Walk", "Walking_C", "Walking_A"],
	"Crouch_Fwd": ["Walk", "Sneaking", "Crouching"],
	"Crouch_Idle": ["Idle", "Crouching", "Idle_A"],
	"Jump_Start": ["Run", "Jump_Start"],
	"Jump": ["Run", "Jump_Idle", "Jump_Full_Short"],
	"Jump_Land": ["Idle", "Jump_Land"],
	"Roll": ["Run", "Dodge_Forward", "Dodge_Backward"],
	"Sword_Idle": ["Idle", "Melee_2H_Idle", "Melee_Unarmed_Idle"],
	"Sword_Attack": ["Idle", "Melee_2H_Attack_Slice", "Melee_1H_Attack_Slice_Horizontal"],
	"Push": ["Idle", "Melee_Unarmed_Attack_Punch_A"],
	"Punch_Jab": ["Idle", "Melee_Unarmed_Attack_Punch_A"],
	"Punch_Cross": ["Idle", "Melee_Unarmed_Attack_Punch_A"],
	"Spell_Simple_Idle": ["Idle", "Ranged_Magic_Spellcasting", "Ranged_Magic_Spellcasting_Long", "Ranged_Magic_Raise", "Idle_A"],
	"Spell_Simple_Enter": ["Idle", "Ranged_Magic_Raise"],
	"Spell_Simple_Exit": ["Idle", "Idle_A"],
	"Spell_Simple_Shoot": ["Idle", "Ranged_Magic_Shoot"],
	"Death01": ["Idle", "Death_A", "Death_B"],
	"Hit_Chest": ["Idle", "Hit_A", "Hit_B"],
	"Hit_Head": ["Idle", "Hit_B", "Hit_A"],
	"Fixing_Kneeling": ["Idle", "Crouching", "Interact"],
	"Sitting_Enter": ["Idle", "Idle_A"],
	"Sitting_Exit": ["Idle", "Idle_A"],
	"Sitting_Idle": ["Idle", "Idle_B", "Idle_A"],
	"Swim_Fwd": ["Walk", "Swimming_Front", "Walking_A"],
	"Swim_Idle": ["Idle_A"],
}

const BACKWARD_ANIMATION_FALLBACKS := {
	"Jog_Fwd": ["Walk", "Walking_Backwards", "Walking_C", "Walking_A"],
	"Sprint": ["Walk", "Walking_Backwards", "Walking_C", "Walking_A"],
	"Walk": ["Walk", "Walking_Backwards", "Walking_C", "Walking_A"],
	"Walk_Formal": ["Walk", "Walking_Backwards", "Walking_C", "Walking_A"],
}

const COMMON_LOOP_ANIMS := [
	"Idle",
	"TPose",
	"Run",
	"Walk",
	"Idle_A",
	"Idle_B",
	"Pistol_Idle",
	"Pistol_Aim_Neutral",
	"Ranged_1H_Aiming",
	"Ranged_1H_Shooting",
	"Ranged_2H_Aiming",
	"Ranged_2H_Shooting",
	"Ranged_Bow_Aiming_Idle",
	"Ranged_Bow_Idle",
	"Spell_Simple_Idle",
	"Ranged_Magic_Raise",
	"Ranged_Magic_Spellcasting",
	"Ranged_Magic_Spellcasting_Long",
	"Jog_Fwd",
	"Sprint",
	"Walk",
	"Walk_Formal",
	"Running_A",
	"Running_B",
	"Running_HoldingBow",
	"Running_HoldingRifle",
	"Running_Strafe_Left",
	"Running_Strafe_Right",
	"Walking_A",
	"Walking_B",
	"Walking_C",
	"Walking_Backwards",
	"Crouch_Fwd",
	"Crouch_Idle",
	"Crouching",
	"Sneaking",
	"Crawling",
	"Jump",
	"Jump_Idle",
	"Sword_Idle",
	"Melee_2H_Idle",
	"Melee_Unarmed_Idle",
	"Swim_Fwd",
	"Swim_Idle",
]


static func find_animation_player(root: Node) -> AnimationPlayer:
	if root == null:
		return null
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := find_animation_player(child)
		if found:
			return found
	return null


static func find_skeleton(root: Node) -> Skeleton3D:
	if root == null:
		return null
	if root is Skeleton3D:
		return root
	for child in root.get_children():
		var found := find_skeleton(child)
		if found:
			return found
	return null


static func find_mesh_instances(root: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	_collect_mesh_instances(root, result)
	return result


static func find_primary_mesh_instance(root: Node) -> MeshInstance3D:
	var meshes := find_mesh_instances(root)
	if meshes.is_empty():
		return null
	return meshes[0]


static func _collect_mesh_instances(root: Node, result: Array[MeshInstance3D]) -> void:
	if root == null:
		return
	if root is MeshInstance3D:
		result.append(root)
	for child in root.get_children():
		_collect_mesh_instances(child, result)


static func set_material_override(meshes: Array[MeshInstance3D], material: Material) -> void:
	for mesh in meshes:
		if is_instance_valid(mesh):
			mesh.material_override = material


static func set_material_overlay(meshes: Array[MeshInstance3D], material: Material) -> void:
	for mesh in meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = material


static func set_meshes_visible(meshes: Array[MeshInstance3D], visible: bool) -> void:
	for mesh in meshes:
		if is_instance_valid(mesh):
			mesh.visible = visible


static func resolve_animation(animation_player: AnimationPlayer, anim_name: String) -> String:
	if animation_player == null:
		return ""
	if animation_player.has_animation(anim_name):
		return anim_name
	if anim_name.ends_with("_Loop"):
		var trimmed := anim_name.trim_suffix("_Loop")
		if animation_player.has_animation(trimmed):
			return trimmed
	else:
		var looped := anim_name + "_Loop"
		if animation_player.has_animation(looped):
			return looped
	if ANIMATION_FALLBACKS.has(anim_name):
		for fallback in ANIMATION_FALLBACKS[anim_name]:
			if animation_player.has_animation(fallback):
				return fallback
	return ""


static func get_animation_duration(animation_player: AnimationPlayer, anim_name: String) -> float:
	var resolved := resolve_animation(animation_player, anim_name)
	if resolved.is_empty():
		return 0.0
	var anim := animation_player.get_animation(resolved)
	if anim == null:
		return 0.0
	return anim.length


static func play_animation(animation_player: AnimationPlayer, anim_name: String, blend_time: float = 0.25, speed: float = 1.0) -> String:
	if speed < 0.0 and BACKWARD_ANIMATION_FALLBACKS.has(anim_name):
		for fallback in BACKWARD_ANIMATION_FALLBACKS[anim_name]:
			if animation_player and animation_player.has_animation(fallback):
				anim_name = fallback
				speed = absf(speed)
				break
	if speed < 0.0:
		speed = absf(speed)
	var resolved := resolve_animation(animation_player, anim_name)
	if resolved.is_empty():
		return ""
	if animation_player.current_animation != resolved or not animation_player.is_playing():
		animation_player.play(resolved, blend_time, speed)
	elif animation_player.speed_scale != speed:
		animation_player.speed_scale = speed
	return resolved


static func is_current_animation(animation_player: AnimationPlayer, anim_name: String) -> bool:
	if animation_player == null:
		return false
	var resolved := resolve_animation(animation_player, anim_name)
	return animation_player.current_animation == anim_name or (not resolved.is_empty() and animation_player.current_animation == resolved)


static func is_playing_any(animation_player: AnimationPlayer, anim_names: Array) -> bool:
	if animation_player == null or not animation_player.is_playing():
		return false
	for anim_name in anim_names:
		if is_current_animation(animation_player, str(anim_name)):
			return true
	return false


static func set_loop_none(animation_player: AnimationPlayer, anim_names: Array) -> void:
	if animation_player == null:
		return
	for anim_name in anim_names:
		var resolved := resolve_animation(animation_player, str(anim_name))
		if not resolved.is_empty():
			var anim := animation_player.get_animation(resolved)
			if anim:
				anim.loop_mode = Animation.LOOP_NONE


static func configure_common_loops(animation_player: AnimationPlayer) -> void:
	if animation_player == null:
		return
	for anim_name in COMMON_LOOP_ANIMS:
		var resolved := resolve_animation(animation_player, str(anim_name))
		if not resolved.is_empty():
			var anim := animation_player.get_animation(resolved)
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR
