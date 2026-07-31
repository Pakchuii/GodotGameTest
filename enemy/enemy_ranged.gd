extends CharacterBody3D

const CharacterAssetUtils = preload("res://character/character_asset_utils.gd")

@export var max_health = 35
var health = max_health

var is_downed = false
var downed_timer = 0.0
var last_hit_limb = ""

@export var speed: float = 2.5
@export var attack_cooldown: float = 1.5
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

# Smart Cover AI variables
enum CoverState { STATE_NORMAL, STATE_SEEK_COVER, STATE_IN_COVER, STATE_PEEK, STATE_PULLBACK }
var cover_state = CoverState.STATE_NORMAL
var cover_search_timer = 0.0
var cover_search_interval = 1.5
var current_cover: Node3D = null
var cover_hide_pos = Vector3.ZERO
var cover_peek_pos = Vector3.ZERO
var cover_state_timer = 0.0

@onready var model_node = $AnimationLibrary_Godot_Standard
@onready var mesh_instance: MeshInstance3D = CharacterAssetUtils.find_primary_mesh_instance(model_node)
@onready var animation_player: AnimationPlayer = CharacterAssetUtils.find_animation_player(model_node)
@onready var health_bar = $HealthBar3D
@onready var health_bar_pivot = $HealthBar3D/Pivot

var is_hovered = false
var outline_material: StandardMaterial3D
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var projectile_scene = preload("res://enemy/projectile.tscn")
var mesh_instances: Array[MeshInstance3D] = []



var ai_behavior = null
var is_stealth_alerted = false

func _ready():
	mesh_instances = CharacterAssetUtils.find_mesh_instances(model_node)
	_apply_enemy_sci_fi_material(Color(0.95, 0.08, 0.16))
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

	var ai_script = load("res://enemy/enemy_ai_behavior.gd")
	if ai_script:
		ai_behavior = Node.new()
		ai_behavior.name = "AIBehavior"
		ai_behavior.set_script(ai_script)
		add_child(ai_behavior)
		ai_behavior.setup(self)

func _apply_enemy_sci_fi_material(glow: Color):
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.095, 0.055, 0.065)
	mat.metallic = 0.35
	mat.roughness = 0.78
	mat.emission_enabled = true
	mat.emission = glow
	mat.emission_energy_multiplier = 0.65
	CharacterAssetUtils.set_material_override(mesh_instances, mat)

func _process(delta):
	if health_bar.visible:
		var camera = get_viewport().get_camera_3d()
		if camera:
			health_bar.global_transform.basis = camera.global_transform.basis
			
	if is_downed:
		downed_timer -= delta
		if downed_timer <= 0.0:
			die()
		# Flash outline yellow
		var flash_t = Time.get_ticks_msec() / 150.0
		if int(flash_t) % 2 == 0:
			CharacterAssetUtils.set_material_overlay(mesh_instances, outline_material)
		else:
			CharacterAssetUtils.set_material_overlay(mesh_instances, null)
	else:
		CharacterAssetUtils.set_material_overlay(mesh_instances, outline_material if is_hovered else null)


var is_being_pulled: bool = false

func _physics_process(delta):
	if is_being_pulled:
		return

	if arms_disabled_timer > 0.0:
		arms_disabled_timer -= delta
	if legs_slowed_timer > 0.0:
		legs_slowed_timer -= delta

	if is_downed:
		velocity.x = 0
		velocity.z = 0
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		if not CharacterAssetUtils.is_current_animation(animation_player, "Hit_Chest"):
			_play_anim("Hit_Chest", 0.1)
		return



	# Dead animation takes priority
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
		velocity.x = lerp(velocity.x, 0.0, delta * 8.0)
		velocity.z = lerp(velocity.z, 0.0, delta * 8.0)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_update_animation()
		return

	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Process Stealth AI Detection & Alertness
	var player_node = get_tree().current_scene.get_node_or_null("Player")
	if ai_behavior and player_node:
		var alert_val = ai_behavior.process_detection(delta, player_node)
		is_stealth_alerted = ai_behavior.is_alerted

	# Stealth Idle / RPG Patrol Walk: If not alerted and full health, execute RPG Patrol!
	if not is_stealth_alerted and health >= max_health:
		if ai_behavior and ai_behavior.has_method("process_patrol"):
			var patrol_vel = ai_behavior.process_patrol(delta)
			velocity.x = patrol_vel.x
			velocity.z = patrol_vel.z
		else:
			velocity.x = lerp(velocity.x, 0.0, delta * 5.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 5.0)
		move_and_slide()
		_update_animation()
		return
		velocity.y -= gravity * delta

	if threat_timer > 0.0:
		threat_timer -= delta

	# Track target
	var target = _get_active_target()
	if target:
		var dist = global_position.distance_to(target.global_position)
		if dist > 0.2:
			var target_pos = Vector3(target.global_position.x, global_position.y, target.global_position.z)
			if global_position.distance_to(target_pos) > 0.05:
				look_at(target_pos, Vector3.UP)
		
		var current_speed = speed * (0.5 if legs_slowed_timer > 0.0 else 1.0)
		var dir = (target.global_position - global_position).normalized()
		dir.y = 0
		dir = dir.normalized()

		# Cover Searching tick
		cover_search_timer += delta
		if cover_search_timer >= cover_search_interval:
			cover_search_timer = 0.0
			current_cover = _search_closest_cover()

		# Run Cover State Machine
		if current_cover and is_instance_valid(current_cover):
			# Calculate hide position behind cover
			var hide_dir = (current_cover.global_position - target.global_position).normalized()
			hide_dir.y = 0
			hide_dir = hide_dir.normalized()
			cover_hide_pos = current_cover.global_position + hide_dir * 1.8
			
			# Check for pullback override (target is too close!)
			if dist < 5.0:
				cover_state = CoverState.STATE_PULLBACK

			# State Machine
			match cover_state:
				CoverState.STATE_NORMAL:
					cover_state = CoverState.STATE_SEEK_COVER

				CoverState.STATE_SEEK_COVER:
					var to_hide = cover_hide_pos - global_position
					var dist_to_hide = to_hide.length()
					if dist_to_hide > 0.4:
						var smart_vel = get_smart_navigation_velocity(cover_hide_pos, current_speed, delta)
						velocity.x = smart_vel.x
						velocity.z = smart_vel.z
					else:
						velocity.x = 0
						velocity.z = 0
						cover_state = CoverState.STATE_IN_COVER
						cover_state_timer = randf_range(1.5, 3.0)

				CoverState.STATE_IN_COVER:
					velocity.x = 0
					velocity.z = 0
					cover_state_timer -= delta
					if cover_state_timer <= 0.0:
						# Peek to the side
						var side_dir = Vector3(-hide_dir.z, 0, hide_dir.x)
						var peek_offset = side_dir * (1.5 if randf() > 0.5 else -1.5)
						cover_peek_pos = cover_hide_pos + peek_offset
						cover_state = CoverState.STATE_PEEK
						cover_state_timer = 1.0 # Peek duration

				CoverState.STATE_PEEK:
					var to_peek = cover_peek_pos - global_position
					if to_peek.length() > 0.4:
						var smart_vel = get_smart_navigation_velocity(cover_peek_pos, current_speed, delta)
						velocity.x = smart_vel.x
						velocity.z = smart_vel.z
					else:
						velocity.x = 0
						velocity.z = 0
					_try_shoot(target, delta)
					
					cover_state_timer -= delta
					if cover_state_timer <= 0.0:
						cover_state = CoverState.STATE_SEEK_COVER

				CoverState.STATE_PULLBACK:
					# Run smoothly away from target around walls
					var retreat_pos = global_position - dir * 5.0
					var smart_vel = get_smart_navigation_velocity(retreat_pos, current_speed, delta)
					velocity.x = smart_vel.x
					velocity.z = smart_vel.z
					if dist > 8.0:
						cover_state = CoverState.STATE_NORMAL

		else:
			# Fallback when no covers are nearby: maintain normal range (8m to 11m)
			if dist > 11.0:
				var smart_vel = get_smart_navigation_velocity(target.global_position, current_speed, delta)
				velocity.x = smart_vel.x
				velocity.z = smart_vel.z
			elif dist < 8.0:
				var retreat_pos = global_position - dir * 5.0
				var smart_vel = get_smart_navigation_velocity(retreat_pos, current_speed, delta)
				velocity.x = smart_vel.x
				velocity.z = smart_vel.z
			else:
				velocity.x = 0
				velocity.z = 0
			_try_shoot(target, delta)
	else:
		velocity.x = 0
		velocity.z = 0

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
			
		# Shoot projectile
		var bullet = projectile_scene.instantiate()
		var muzzle_pos = global_position + Vector3(0, 1.2, 0) - global_transform.basis.z * 0.6
		bullet.global_position = muzzle_pos
		
		var target_pos = target.global_position + Vector3(0, 1.0, 0)
		bullet.direction = (target_pos - muzzle_pos).normalized()
		
		# Add projectile to the scene
		get_tree().current_scene.add_child(bullet)
		
		# Orient bullet
		bullet.look_at(target_pos, Vector3.UP)
		
		# Recoil effect tween
		var recoil_tween = create_tween()
		recoil_tween.tween_property(self, "position", position + global_transform.basis.z * 0.15, 0.05)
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
		
	if velocity.length() > 0.1:
		_play_anim("Jog_Fwd", 0.3)
	else:
		_play_anim("Pistol_Idle", 0.3)

func set_hovered(hovered: bool):
	is_hovered = hovered
	if not is_downed:
		CharacterAssetUtils.set_material_overlay(mesh_instances, outline_material if is_hovered else null)
	if health_bar:
		health_bar.visible = is_hovered or is_downed

func take_damage(amount, source: String = "body", attacker: Node3D = null):
	if is_downed:
		return
	is_stealth_alerted = true
	if ai_behavior:
		ai_behavior.is_alerted = true
	if attacker and is_instance_valid(attacker):
		threat_target = attacker
		threat_timer = 5.0
	if source == "head":
		last_hit_limb = "head"
		
	# Spawn Floating Damage Text
	var text_script = load("res://ui/floating_text.gd")
	if text_script:
		var float_node = Node3D.new()
		float_node.set_script(text_script)
		float_node.global_position = global_position + Vector3(0, 1.8, 0)
		get_tree().current_scene.add_child(float_node)
		float_node.setup(amount, 2 if source == "head" else 0)

	var rpg_mgr = get_node_or_null("/root/RpgManager")
	if rpg_mgr:
		rpg_mgr.add_style_points(15.0 if source == "head" else 8.0)

	health -= amount
	if health_bar_pivot:
		var hp_percent = clampf(float(health) / float(max_health), 0.0, 1.0)
		var scale_tween = create_tween()
		scale_tween.tween_property(health_bar_pivot, "scale:x", hp_percent, 0.1)

	if mesh_instance and mesh_instance.material_override:
		var flash_tween = create_tween()
		if mesh_instance.material_override is StandardMaterial3D:
			mesh_instance.material_override.albedo_color = Color(1.0, 1.0, 1.0)
			flash_tween.tween_property(mesh_instance.material_override, "albedo_color", Color(0.6, 0.1, 0.8), 0.1)
	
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
			
			if has_method("_play_anim"):
				call("_play_anim", "Hit_Chest", 0.1)
			elif animation_player:
				CharacterAssetUtils.play_animation(animation_player, "Hit_Chest")
		else:
			if last_hit_limb == "head":
				var current_scene = get_tree().current_scene
				if current_scene:
					var player = current_scene.get_node_or_null("Player")
					if player and player.has_method("reward_headshot"):
						player.reward_headshot()
			die()

func die():
	var rpg_mgr = get_node_or_null("/root/RpgManager")
	if rpg_mgr:
		rpg_mgr.notify_enemy_killed("ranged")
		rpg_mgr.add_xp(60)
		rpg_mgr.add_style_points(40.0)

	var main_scene = get_tree().current_scene
	if main_scene and main_scene.has_method("add_score"):
		main_scene.add_score(20)
		
	var dissolve_shader = load("res://shader/dissolve_death.gdshader")
	if mesh_instance and dissolve_shader:
		var mat = ShaderMaterial.new()
		mat.shader = dissolve_shader
		mat.set_shader_parameter("burn_color", Color(0.6, 0.1, 0.9, 1.0))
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
	velocity = push_dir * force
	stagger_timer = 0.8
	
	_play_anim("Hit_Chest", 0.05)
		
	var shake_tween = create_tween()
	shake_tween.tween_property(self, "scale", Vector3(1.15, 1.15, 1.15), 0.05)
	shake_tween.chain().tween_property(self, "scale", Vector3(1.0, 1.0, 1.0), 0.05)

func take_limb_damage(limb: String, amount: float, attacker: Node3D = null):
	last_hit_limb = limb
	if limb == "arms":
		arms_disabled_timer = 4.0
		if mesh_instance and mesh_instance.material_override:
			var flash_tween = create_tween()
			if mesh_instance.material_override is StandardMaterial3D:
				mesh_instance.material_override.albedo_color = Color(0.7, 0.2, 1.0)
				flash_tween.tween_property(mesh_instance.material_override, "albedo_color", Color(0.6, 0.1, 0.8), 0.2)
		var current_scene = get_tree().current_scene
		if current_scene:
			var player = current_scene.get_node_or_null("Player")
			if player and player.has_method("show_status_indicator"):
				player.show_status_indicator("ARM HIT! ENEMY DISARMED (击中手臂-武器缴械)", Color(0.7, 0.3, 1.0))
	elif limb == "legs":
		legs_slowed_timer = 4.0
		if mesh_instance and mesh_instance.material_override:
			var flash_tween = create_tween()
			if mesh_instance.material_override is StandardMaterial3D:
				mesh_instance.material_override.albedo_color = Color(0.1, 0.8, 0.5)
				flash_tween.tween_property(mesh_instance.material_override, "albedo_color", Color(0.6, 0.1, 0.8), 0.2)
		var current_scene = get_tree().current_scene
		if current_scene:
			var player = current_scene.get_node_or_null("Player")
			if player and player.has_method("show_status_indicator"):
				player.show_status_indicator("LEG HIT! ENEMY SLOWED (击中腿部-移动减速)", Color(0.2, 0.9, 0.6))
	take_damage(amount, limb, attacker)

func _setup_limbs():
	var limb_script = load("res://enemy/limb_weakspot.gd")
	if limb_script:
		var arms_node = StaticBody3D.new()
		arms_node.name = "Arms"
		arms_node.set_script(limb_script)
		arms_node.limb_name = "arms"
		arms_node.damage_multiplier = 1.0
		var arms_col = CollisionShape3D.new()
		var arms_shape = BoxShape3D.new()
		arms_shape.size = Vector3(0.9, 0.5, 0.9)
		arms_col.shape = arms_shape
		arms_col.position = Vector3(0, 1.15, 0)
		arms_node.add_child(arms_col)
		add_child(arms_node)
		add_collision_exception_with(arms_node)
		
		var legs_node = StaticBody3D.new()
		legs_node.name = "Legs"
		legs_node.set_script(limb_script)
		legs_node.limb_name = "legs"
		legs_node.damage_multiplier = 0.8
		var legs_col = CollisionShape3D.new()
		var legs_shape = BoxShape3D.new()
		legs_shape.size = Vector3(0.85, 0.6, 0.85)
		legs_col.shape = legs_shape
		legs_col.position = Vector3(0, 0.3, 0)
		legs_node.add_child(legs_col)
		add_child(legs_node)
		add_collision_exception_with(legs_node)

func _search_closest_cover():
	var covers = get_tree().get_nodes_in_group("Cover")
	var closest: Node3D = null
	var min_dist = 8.0
	for cover in covers:
		if is_instance_valid(cover) and cover is Node3D:
			var d = global_position.distance_to(cover.global_position)
			if d < min_dist:
				min_dist = d
				closest = cover
	return closest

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
