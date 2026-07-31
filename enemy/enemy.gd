extends CharacterBody3D

const CharacterAssetUtils = preload("res://character/character_asset_utils.gd")

@export var max_health = 40
var health = max_health

var is_downed = false
var downed_timer = 0.0
var last_hit_limb = ""

@onready var model_node = $AnimationLibrary_Godot_Standard
@onready var mesh_instance: MeshInstance3D = CharacterAssetUtils.find_primary_mesh_instance(model_node)
@onready var animation_player: AnimationPlayer = CharacterAssetUtils.find_animation_player(model_node)
@onready var health_bar = $HealthBar3D
@onready var health_bar_pivot = $HealthBar3D/Pivot

var is_hovered = false
var outline_material: StandardMaterial3D
var arms_disabled_timer = 0.0
var legs_slowed_timer = 0.0
var mesh_instances: Array[MeshInstance3D] = []

# Threat target variables
var threat_target: Node3D = null
var threat_timer: float = 0.0
var ai_behavior = null
var is_stealth_alerted: bool = false
var flashlight_stun_timer: float = 0.0
var flashlight_stun_cooldown: float = 0.0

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



func _ready():
	mesh_instances = CharacterAssetUtils.find_mesh_instances(model_node)
	_apply_enemy_sci_fi_material(Color(0.9, 0.12, 0.08))
	# Outline overlay material (yellow, grow cull_front)
	outline_material = StandardMaterial3D.new()
	outline_material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	outline_material.albedo_color = Color(1.0, 0.8, 0.0) # Yellow outline
	outline_material.cull_mode = BaseMaterial3D.CULL_FRONT
	outline_material.grow = true
	outline_material.grow_amount = 0.03

	# Start health bar and outline hidden
	health_bar.visible = false
	CharacterAssetUtils.set_material_overlay(mesh_instances, null)

	# Add to "Enemy" group
	add_to_group("Enemy")
	
	# Play standard Idle animation
	if animation_player:
		CharacterAssetUtils.configure_common_loops(animation_player)
		CharacterAssetUtils.play_animation(animation_player, "Idle")

	_setup_limbs()

func _apply_enemy_sci_fi_material(glow: Color):
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.11, 0.055, 0.05)
	mat.metallic = 0.35
	mat.roughness = 0.78
	mat.emission_enabled = true
	mat.emission = glow
	mat.emission_energy_multiplier = 0.55
	CharacterAssetUtils.set_material_override(mesh_instances, mat)

func _process(delta):
	# Update billboard rotation for the health bar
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


func set_hovered(hovered: bool):
	is_hovered = hovered
	if not is_downed:
		CharacterAssetUtils.set_material_overlay(mesh_instances, outline_material if is_hovered else null)
	if health_bar:
		health_bar.visible = is_hovered or is_downed

func take_damage(amount, source: String = "body", attacker: Node3D = null):
	if is_downed:
		return
	if attacker and is_instance_valid(attacker):
		threat_target = attacker
		threat_timer = 5.0
	if source == "head":
		last_hit_limb = "head"
		
	health -= amount
	
	# Update visual health bar scale smoothly
	if health_bar_pivot:
		var hp_percent = clampf(float(health) / float(max_health), 0.0, 1.0)
		var scale_tween = create_tween()
		scale_tween.tween_property(health_bar_pivot, "scale:x", hp_percent, 0.1)

	# Visual feedback: flash white briefly on base material
	if mesh_instance and mesh_instance.material_override:
		var mat = mesh_instance.material_override
		if mat is StandardMaterial3D:
			var flash_tween = create_tween()
			mat.albedo_color = Color(1.0, 1.0, 1.0)
			flash_tween.tween_property(mat, "albedo_color", Color(1.0, 0.2, 0.2), 0.1)
		elif mat is ShaderMaterial:
			var flash_tween = create_tween()
			mat.set_shader_parameter("albedo_tint", Color(3.0, 3.0, 3.0, 1.0))
			flash_tween.tween_method(func(v): mat.set_shader_parameter("albedo_tint", Color(v, v, v, 1.0)), 3.0, 1.0, 0.1)
	
	# Shake/scale animation of enemy on hit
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
	var main_scene = get_tree().current_scene
	if main_scene and main_scene.has_method("add_score"):
		main_scene.add_score(10)
		
	var dissolve_shader = load("res://shader/dissolve_death.gdshader")
	if mesh_instance and dissolve_shader:
		var mat = ShaderMaterial.new()
		mat.shader = dissolve_shader
		mat.set_shader_parameter("burn_color", Color(0.1, 0.95, 1.0, 1.0))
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

func _physics_process(delta):
	if arms_disabled_timer > 0.0:
		arms_disabled_timer -= delta
	if legs_slowed_timer > 0.0:
		legs_slowed_timer -= delta
	if threat_timer > 0.0:
		threat_timer -= delta
	if flashlight_stun_timer > 0.0:
		flashlight_stun_timer -= delta
	if flashlight_stun_cooldown > 0.0:
		flashlight_stun_cooldown -= delta
	
	# === 手电筒反应系统 ===
	_check_flashlight_reaction(delta)

func take_limb_damage(limb: String, amount: float, attacker: Node3D = null):
	last_hit_limb = limb
	if limb == "arms":
		arms_disabled_timer = 4.0
		if mesh_instance and mesh_instance.material_override and mesh_instance.material_override is StandardMaterial3D:
			var flash_tween = create_tween()
			mesh_instance.material_override.albedo_color = Color(0.7, 0.2, 1.0)
			flash_tween.tween_property(mesh_instance.material_override, "albedo_color", Color(1.0, 0.2, 0.2), 0.2)
		var current_scene = get_tree().current_scene
		if current_scene:
			var player = current_scene.get_node_or_null("Player")
			if player and player.has_method("show_status_indicator"):
				player.show_status_indicator("ARM HIT! ENEMY DISARMED (击中手臂-武器缴械)", Color(0.7, 0.3, 1.0))
	elif limb == "legs":
		legs_slowed_timer = 4.0
		if mesh_instance and mesh_instance.material_override and mesh_instance.material_override is StandardMaterial3D:
			var flash_tween = create_tween()
			mesh_instance.material_override.albedo_color = Color(0.1, 0.8, 0.5)
			flash_tween.tween_property(mesh_instance.material_override, "albedo_color", Color(1.0, 0.2, 0.2), 0.2)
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
	
	# 如果处于避障偏转状态中，结合避障向量
	if avoid_wall_timer > 0.0:
		avoid_wall_timer -= delta
		desired_dir = (desired_dir + avoid_wall_dir * 1.5).normalized()
	
	# 1. 检测是否碰到墙壁 (is_on_wall)
	if is_on_wall():
		var wall_normal = get_wall_normal()
		var slide_dir = desired_dir.slide(wall_normal).normalized()
		if slide_dir.length() > 0.1:
			desired_dir = (slide_dir + wall_normal * 0.25).normalized()
		else:
			# 垂直卡墙，向两侧切向避开
			desired_dir = wall_normal.cross(Vector3.UP).normalized()
			
		avoid_wall_dir = desired_dir
		avoid_wall_timer = 0.5

	# 2. 前瞻多射线碰撞检测避障 (Raycast Context Steering)
	var space_state = get_world_3d().direct_space_state
	if space_state:
		var eye_pos = my_pos + Vector3(0, 1.0, 0)
		
		# 正前方 1.6m 探测
		var query_center = PhysicsRayQueryParameters3D.create(eye_pos, eye_pos + desired_dir * 1.6)
		query_center.exclude = [self.get_rid()]
		query_center.collision_mask = 1 # 环境与墙壁
		var res_center = space_state.intersect_ray(query_center)
		
		if res_center:
			# 检查左右 45 度侧方空间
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
				
			# 矮掩体自动小跳跨越
			var hit_pos = res_center.get("position", Vector3.ZERO)
			if hit_pos != Vector3.ZERO and (hit_pos.y - my_pos.y) < 1.1 and is_on_floor():
				velocity.y = 4.2

	return desired_dir * move_speed

# === 手电筒光线警觉与眩晕系统 ===
# 1. 发现异常光线（敌视野内有手电光束/光源/或近距离漫反射光）→ 警觉
# 2. 贴脸爆照 (<6m) → 强光致盲眩晕 2s
func _check_flashlight_reaction(_delta):
	if is_downed:
		return
	var player = get_tree().current_scene.get_node_or_null("Player")
	if not is_instance_valid(player):
		return
	if not "is_flashlight_on" in player or not player.is_flashlight_on:
		return
	
	var dist = global_position.distance_to(player.global_position)
	if dist > 25.0:
		return

	var cam = get_viewport().get_camera_3d()
	if not cam:
		return
		
	var to_enemy = (global_position + Vector3(0, 1.0, 0) - cam.global_position).normalized()
	var cam_forward = -cam.global_transform.basis.z
	var dot_player_to_enemy = cam_forward.dot(to_enemy) # 玩家手电照向敌人的程度
	
	# 检查敌人视野方向 (敌人正面朝向)
	var enemy_forward = -global_transform.basis.z
	var to_player = (player.global_position - global_position).normalized()
	var dot_enemy_vision = enemy_forward.dot(to_player) # 敌人面向玩家的程度 ( > -0.3 视为视野可及)

	# --- 1. 贴脸强光眩晕判别 ---
	if dist < 6.0 and dot_player_to_enemy > 0.75 and flashlight_stun_cooldown <= 0.0:
		flashlight_stun_timer = 2.0
		flashlight_stun_cooldown = 8.0
		if mesh_instance and mesh_instance.material_override and mesh_instance.material_override is StandardMaterial3D:
			var orig_color = mesh_instance.material_override.albedo_color
			var stun_tw = create_tween()
			mesh_instance.material_override.albedo_color = Color(1.0, 1.0, 1.0)
			stun_tw.tween_property(mesh_instance.material_override, "albedo_color", orig_color, 1.5)
		if player.has_method("show_status_indicator"):
			player.show_status_indicator("⚡ 闪光致盲! 敌人被手电筒贴脸眩晕 2秒", Color(1.0, 1.0, 0.5))
		# 眩晕同时拉满警觉
		_trigger_light_alert(player)
		return

	# --- 2. 异常光线警觉判别 ---
	# 条件A: 敌人正面视野(向前100°视域)面对玩家与手电光源方向 -> 发现光亮警觉
	# 条件B: 玩家手电光束正面直接照在敌人头上/前胸 (dot_player_to_enemy > 0.5)
	# 只要敌人背对玩家且手电未直射敌人正面，玩家在背后摸近不会被手电机制强制触发警觉！
	var sees_abnormal_light = (dot_enemy_vision > 0.1) or (dot_player_to_enemy > 0.5)
	
	if sees_abnormal_light:
		_trigger_light_alert(player)

func _trigger_light_alert(player_node: Node3D):
	is_stealth_alerted = true
	threat_target = player_node
	threat_timer = 10.0
	if ai_behavior:
		if "is_alerted" in ai_behavior:
			ai_behavior.is_alerted = true
		if "detection_progress" in ai_behavior:
			ai_behavior.detection_progress = 1.0

func is_flashlight_stunned() -> bool:
	return flashlight_stun_timer > 0.0
