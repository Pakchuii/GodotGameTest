extends CharacterBody3D

const CharacterAssetUtils = preload("res://character/character_asset_utils.gd")

@export var max_health = 30
var health = max_health

var is_downed = false
var downed_timer = 0.0
var last_hit_limb = ""

@export var attack_cooldown: float = 3.0
var attack_timer: float = 0.0
var stagger_timer: float = 0.0
var arms_disabled_timer = 0.0
var legs_slowed_timer = 0.0

# Threat target variables
var threat_target: Node3D = null
var threat_timer: float = 0.0

func _get_active_target() -> Node3D:
	var player = get_tree().current_scene.get_node_or_null("Player")
	if is_instance_valid(threat_target):
		var is_alive = true
		if "health" in threat_target and threat_target.health <= 0:
			is_alive = false
		elif "is_dead" in threat_target and threat_target.is_dead:
			is_alive = false
			
		if is_alive and threat_timer > 0.0:
			return threat_target
			
	if is_instance_valid(player):
		if "health" in player and player.health > 0:
			return player
	return null

# Rooftop stay states
var roof_stay_timer: float = 15.0
var is_descending: bool = false

@onready var model_node = $AnimationLibrary_Godot_Standard
@onready var mesh_instance: MeshInstance3D = CharacterAssetUtils.find_primary_mesh_instance(model_node)
@onready var animation_player: AnimationPlayer = CharacterAssetUtils.find_animation_player(model_node)
@onready var skeleton: Skeleton3D = CharacterAssetUtils.find_skeleton(model_node)
@onready var health_bar = $HealthBar3D
@onready var health_bar_pivot = $HealthBar3D/Pivot

var is_hovered = false
var outline_material: StandardMaterial3D
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var projectile_scene = preload("res://enemy/projectile.tscn")
var active_weapon_instance: Node3D = null
var weapon_attachment: BoneAttachment3D = null
var mesh_instances: Array[MeshInstance3D] = []

func _ready():
	mesh_instances = CharacterAssetUtils.find_mesh_instances(model_node)
	# Outline
	outline_material = StandardMaterial3D.new()
	outline_material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	outline_material.albedo_color = Color(1.0, 0.8, 0.0)
	outline_material.cull_mode = BaseMaterial3D.CULL_FRONT
	outline_material.grow = true
	outline_material.grow_amount = 0.03

	health_bar.visible = false
	CharacterAssetUtils.set_material_overlay(mesh_instances, null)

	# Add to "Enemy" group
	add_to_group("Enemy")

	# Force all action animations to LOOP_NONE (do not loop)
	var action_anims = ["Pistol_Shoot", "Hit_Chest", "Death01"]
	CharacterAssetUtils.configure_common_loops(animation_player)
	CharacterAssetUtils.set_loop_none(animation_player, action_anims)

	_setup_limbs()
	_attach_sniper_rifle()

func _attach_sniper_rifle():
	var skel = skeleton
	if not skel:
		return
	weapon_attachment = BoneAttachment3D.new()
	
	var r_hand_bone = "RightHand"
	for i in range(skel.get_bone_count()):
		var b_name = skel.get_bone_name(i)
		if "righthand" in b_name.to_lower() or "hand_r" in b_name.to_lower() or "hand.r" in b_name.to_lower():
			r_hand_bone = b_name
			break
			
	weapon_attachment.bone_name = r_hand_bone
	skel.add_child(weapon_attachment)
	
	var w_node = Node3D.new()
	active_weapon_instance = w_node
	weapon_attachment.add_child(w_node)
	
	var path = "res://kenney_blaster-kit_2.1/Models/GLB format/blaster-g.glb"
	if ResourceLoader.exists(path):
		var glb = load(path).instantiate()
		glb.scale = Vector3(1.2, 1.2, 1.2)
		glb.rotation_degrees = Vector3(90, 0, 0)
		glb.position = Vector3(0, -0.05, 0.08)
		w_node.add_child(glb)

func _setup_limbs():
	var limbs = [
		{"name": "arms", "size": Vector3(0.5, 0.9, 0.5), "pos": Vector3(0, 1.15, 0)},
		{"name": "legs", "size": Vector3(0.5, 0.6, 0.5), "pos": Vector3(0, 0.3, 0)}
	]
	for limb_info in limbs:
		var name = limb_info.name
		var size = limb_info.size
		var pos = limb_info.pos
		
		var limb_node = StaticBody3D.new()
		limb_node.name = name
		limb_node.global_position = global_position + pos
		limb_node.set_script(preload("res://enemy/limb_weakspot.gd"))
		limb_node.limb_name = name
		
		var collision_shape = CollisionShape3D.new()
		var box_shape = BoxShape3D.new()
		box_shape.size = size
		collision_shape.shape = box_shape
		collision_shape.position = Vector3.ZERO
		limb_node.add_child(collision_shape)
		add_child(limb_node)
		add_collision_exception_with(limb_node)

func _process(delta):
	if is_downed:
		if downed_timer > 0.0:
			downed_timer -= delta
			if downed_timer <= 0.0:
				is_downed = false
				health = max_health
				if health_bar_pivot:
					health_bar_pivot.scale.x = 1.0
		return

var is_being_pulled: bool = false

func _physics_process(delta):
	if is_being_pulled:
		return

	if is_downed:
		velocity.x = 0
		velocity.z = 0
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		if not CharacterAssetUtils.is_current_animation(animation_player, "Hit_Chest"):
			_play_anim("Hit_Chest", 0.1)
		return

	if health <= 0:
		_update_animation()
		return

	var main_scene = get_tree().current_scene
	if main_scene and "enemies_paused" in main_scene and main_scene.enemies_paused:
		velocity.x = 0
		velocity.z = 0
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_update_animation()
		return

	if stagger_timer > 0.0:
		stagger_timer -= delta
		velocity.x = 0
		velocity.z = 0
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_update_animation()
		return

	if threat_timer > 0.0:
		threat_timer -= delta

	if not is_descending and roof_stay_timer > 0.0:
		roof_stay_timer -= delta
		if roof_stay_timer <= 0.0:
			is_descending = true

	if not is_on_floor():
		velocity.y -= gravity * delta

	# Track active target
	var target = _get_active_target()
	if target:
		var dist = global_position.distance_to(target.global_position)
		var target_pos = Vector3(target.global_position.x, global_position.y, target.global_position.z)
		if global_position.distance_to(target_pos) > 0.1:
			look_at(target_pos, Vector3.UP)
		
		# If distance is too far (> 35.0m), also trigger roof descent immediately
		if dist > 35.0:
			is_descending = true

		if is_descending:
			# Move towards target to find them, maintaining sniper distance (12m - 20m)
			var dir = (target.global_position - global_position).normalized()
			dir.y = 0.0
			dir = dir.normalized()
			var current_speed = 2.0 * (0.5 if legs_slowed_timer > 0.0 else 1.0)
			
			if dist > 20.0:
				velocity.x = dir.x * current_speed
				velocity.z = dir.z * current_speed
			elif dist < 12.0:
				velocity.x = -dir.x * current_speed
				velocity.z = -dir.z * current_speed
			else:
				velocity.x = 0.0
				velocity.z = 0.0
		else:
			# Keep stationary on roof
			velocity.x = 0.0
			velocity.z = 0.0

		# Try sniper shoot
		_try_shoot(target, delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	move_and_slide()
	_update_animation()

	if attack_timer > 0.0:
		attack_timer -= delta

func _try_shoot(target, delta):
	if arms_disabled_timer > 0.0:
		return
		
	if attack_timer <= 0.0:
		attack_timer = attack_cooldown
		
		# Play shooting animation
		_play_anim("Pistol_Shoot", 0.05)
			
		# Shoot fast sniper projectile
		var bullet = projectile_scene.instantiate()
		var muzzle_pos = global_position + Vector3(0, 1.2, 0) - global_transform.basis.z * 0.6
		bullet.global_position = muzzle_pos
		
		var target_pos = target.global_position + Vector3(0, 1.0, 0)
		bullet.direction = (target_pos - muzzle_pos).normalized()
		bullet.speed = 45.0 # Very fast sniper shot
		bullet.damage = 25.0 # High sniper damage
		
		get_tree().current_scene.add_child(bullet)
		bullet.look_at(target_pos, Vector3.UP)
		
		# Recoil effect tween
		var recoil_tween = create_tween()
		recoil_tween.tween_property(self, "position", position + global_transform.basis.z * 0.2, 0.05)
		recoil_tween.chain().tween_property(self, "position", position, 0.1)

func _play_anim(anim_name: String, blend_time: float = 0.25, speed: float = 1.0):
	CharacterAssetUtils.play_animation(animation_player, anim_name, blend_time, speed)

func _update_animation():
	if not animation_player:
		return
		
	if CharacterAssetUtils.is_playing_any(animation_player, ["Pistol_Shoot", "Hit_Chest", "Death01"]):
		return
		
	if health <= 0:
		_play_anim("Death01", 0.1)
		return
		
	if stagger_timer > 0.0:
		_play_anim("Hit_Chest", 0.1)
		return
		
	_play_anim("Idle", 0.3)

func take_damage(amount, source: String = "body", attacker: Node3D = null):
	if is_downed:
		return
	if attacker and is_instance_valid(attacker):
		threat_target = attacker
		threat_timer = 5.0
		# Sniper immediately descends if engaged/hit!
		is_descending = true
	if source == "head":
		last_hit_limb = "head"
		
	health -= amount
	
	if health_bar_pivot:
		var hp_percent = clampf(float(health) / float(max_health), 0.0, 1.0)
		var scale_tween = create_tween()
		scale_tween.tween_property(health_bar_pivot, "scale:x", hp_percent, 0.1)

	if mesh_instance and mesh_instance.material_override:
		var flash_tween = create_tween()
		if mesh_instance.material_override is StandardMaterial3D:
			mesh_instance.material_override.albedo_color = Color(1.0, 1.0, 1.0)
			flash_tween.tween_property(mesh_instance.material_override, "albedo_color", Color(0.1, 0.6, 1.0), 0.1)
	
	var shake_tween = create_tween()
	shake_tween.tween_property(self, "scale", Vector3(1.2, 1.2, 1.2), 0.05)
	shake_tween.chain().tween_property(self, "scale", Vector3(1.0, 1.0, 1.0), 0.05)

	if health <= 0:
		if last_hit_limb == "legs" and not is_downed:
			is_downed = true
			downed_timer = 2.5
			health = 0
			
			var current_scene = get_tree().current_scene
			if current_scene:
				var player = current_scene.get_node_or_null("Player")
				if player and player.has_method("show_status_indicator"):
					player.show_status_indicator("ENEMY DOWNED! PRESS F TO EXECUTE (击倒敌军-按F处决)", Color(1.0, 0.8, 0.2))
			
			_play_anim("Hit_Chest", 0.1)
		else:
			if last_hit_limb == "head":
				var current_scene = get_tree().current_scene
				if current_scene:
					var player = current_scene.get_node_or_null("Player")
					if player and player.has_method("reward_headshot"):
						player.reward_headshot()
			die()

func die():
	var main_scene = get_tree().current_scene
	if main_scene and main_scene.has_method("add_score"):
		main_scene.add_score(15)
		
	var dissolve_shader = load("res://shader/dissolve_death.gdshader")
	if mesh_instance and dissolve_shader:
		var mat = ShaderMaterial.new()
		mat.shader = dissolve_shader
		mat.set_shader_parameter("burn_color", Color(0.1, 0.6, 1.0, 1.0))
		mat.set_shader_parameter("dissolve_progress", 0.0)
		mesh_instance.material_override = mat
		
		var tween = create_tween()
		tween.tween_method(func(v): mat.set_shader_parameter("dissolve_progress", v), 0.0, 1.05, 0.6)
		tween.tween_callback(queue_free)
	else:
		queue_free()

func execute_kill():
	die()

func shove(push_dir: Vector3, force: float):
	var shake_tween = create_tween()
	shake_tween.tween_property(self, "scale", Vector3(1.15, 1.15, 1.15), 0.05)
	shake_tween.chain().tween_property(self, "scale", Vector3(1.0, 1.0, 1.0), 0.05)

func take_limb_damage(limb: String, amount: float, attacker: Node3D = null):
	last_hit_limb = limb
	if limb == "arms":
		arms_disabled_timer = 4.0
	elif limb == "legs":
		legs_slowed_timer = 4.0
	take_damage(amount, limb, attacker)

func set_hovered(hovered: bool):
	is_hovered = hovered
	if not is_downed:
		CharacterAssetUtils.set_material_overlay(mesh_instances, outline_material if is_hovered else null)
	if health_bar:
		health_bar.visible = is_hovered or is_downed

# === 智能避障与绕墙移动算法 (Smart Obstacle Avoidance & Wall Sliding) ===
var avoid_wall_dir: Vector3 = Vector3.ZERO
var avoid_wall_timer: float = 0.0

func get_smart_navigation_velocity(target_pos: Vector3, move_speed: float, delta: float) -> Vector3:
	var my_pos = global_position
	var to_target = (target_pos - my_pos)
	to_target.y = 0.0
	
	if to_target.length() < 0.1:
		return Vector3.ZERO
		
	var desired_dir = to_target.normalized()
	
	if avoid_wall_timer > 0.0:
		avoid_wall_timer -= delta
		desired_dir = (desired_dir + avoid_wall_dir * 1.5).normalized()
	
	if is_on_wall():
		var wall_normal = get_wall_normal()
		var slide_dir = desired_dir.slide(wall_normal).normalized()
		if slide_dir.length() > 0.1:
			desired_dir = (slide_dir + wall_normal * 0.25).normalized()
		else:
			desired_dir = wall_normal.cross(Vector3.UP).normalized()
			
		avoid_wall_dir = desired_dir
		avoid_wall_timer = 0.5

	var space_state = get_world_3d().direct_space_state
	if space_state:
		var eye_pos = my_pos + Vector3(0, 1.0, 0)
		
		var query_center = PhysicsRayQueryParameters3D.create(eye_pos, eye_pos + desired_dir * 1.6)
		query_center.exclude = [self.get_rid()]
		query_center.collision_mask = 1
		var res_center = space_state.intersect_ray(query_center)
		
		if res_center:
			var left_dir = desired_dir.rotated(Vector3.UP, deg_to_rad(45))
			var right_dir = desired_dir.rotated(Vector3.UP, deg_to_rad(-45))
			
			var query_left = PhysicsRayQueryParameters3D.create(eye_pos, eye_pos + left_dir * 1.8)
			query_left.exclude = [self.get_rid()]
			query_left.collision_mask = 1
			var res_left = space_state.intersect_ray(query_left)
			
			var query_right = PhysicsRayQueryParameters3D.create(eye_pos, eye_pos + right_dir * 1.8)
			query_right.exclude = [self.get_rid()]
			query_right.collision_mask = 1
			var res_right = space_state.intersect_ray(query_right)
			
			if not res_left:
				desired_dir = left_dir
				avoid_wall_dir = left_dir
				avoid_wall_timer = 0.5
			elif not res_right:
				desired_dir = right_dir
				avoid_wall_dir = right_dir
				avoid_wall_timer = 0.5
			else:
				var hit_norm = res_center.get("normal", Vector3.UP)
				desired_dir = desired_dir.slide(hit_norm).normalized()
				avoid_wall_dir = desired_dir
				avoid_wall_timer = 0.5
				
			var hit_pos = res_center.get("position", Vector3.ZERO)
			if hit_pos != Vector3.ZERO and (hit_pos.y - my_pos.y) < 1.1 and is_on_floor():
				velocity.y = 4.2

	return desired_dir * move_speed
