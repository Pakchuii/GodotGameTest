extends Node

# Enemy Vision Cone, Line-of-Sight, Accoustic Sound Detection & RPG Patrol/Search Engine
var enemy: CharacterBody3D = null
var detection_progress: float = 0.0 # 0.0 to 1.0
var max_vision_distance: float = 18.0
var vision_angle_deg: float = 60.0 # 60 degree vision cone

var is_alerted: bool = false
var has_been_alerted_once: bool = false
var out_of_sight_timer: float = 0.0
var search_timer: float = 0.0
var last_known_player_pos: Vector3 = Vector3.ZERO
var alert_indicator_3d: Label3D = null

# RPG Patrol FSM Variables
enum PatrolState { IDLE, WALK, INVESTIGATE, COMBAT }
var current_patrol_state: PatrolState = PatrolState.IDLE
var spawn_origin_pos: Vector3 = Vector3.ZERO
var patrol_target_pos: Vector3 = Vector3.ZERO
var patrol_pause_timer: float = 2.0
var patrol_speed: float = 1.6

func setup(enemy_node: CharacterBody3D):
	enemy = enemy_node
	add_to_group("ai_behaviors")
	if enemy:
		enemy.add_to_group("Enemy")
		enemy.add_to_group("enemies")
		spawn_origin_pos = enemy.global_position
		patrol_target_pos = spawn_origin_pos
	_create_3d_alert_indicator()

func process_patrol(delta: float) -> Vector3:
	if not enemy or is_alerted:
		return Vector3.ZERO

	match current_patrol_state:
		PatrolState.IDLE:
			patrol_pause_timer -= delta
			if patrol_pause_timer <= 0.0:
				var rand_offset = Vector3(randf_range(-12.0, 12.0), 0.0, randf_range(-12.0, 12.0))
				patrol_target_pos = spawn_origin_pos + rand_offset
				current_patrol_state = PatrolState.WALK
			return Vector3.ZERO

		PatrolState.WALK:
			var to_target = patrol_target_pos - enemy.global_position
			to_target.y = 0.0
			var dist = to_target.length()

			if dist < 0.8:
				current_patrol_state = PatrolState.IDLE
				patrol_pause_timer = randf_range(3.0, 5.0)
				return Vector3.ZERO
			else:
				if enemy.has_method("get_smart_navigation_velocity"):
					return enemy.get_smart_navigation_velocity(patrol_target_pos, patrol_speed, delta)
				var dir = to_target.normalized()
				var look_target = Vector3(patrol_target_pos.x, enemy.global_position.y, patrol_target_pos.z)
				if enemy.global_position.distance_to(look_target) > 0.1:
					enemy.look_at(look_target, Vector3.UP)
				return dir * patrol_speed

		PatrolState.INVESTIGATE:
			# Search 8m radius around last known player position
			var to_target = last_known_player_pos - enemy.global_position
			to_target.y = 0.0
			var dist = to_target.length()

			if dist > 1.2:
				if enemy.has_method("get_smart_navigation_velocity"):
					return enemy.get_smart_navigation_velocity(last_known_player_pos, patrol_speed * 1.2, delta)
				var dir = to_target.normalized()
				var look_target = Vector3(last_known_player_pos.x, enemy.global_position.y, last_known_player_pos.z)
				if enemy.global_position.distance_to(look_target) > 0.1:
					enemy.look_at(look_target, Vector3.UP)
				return dir * (patrol_speed * 1.2)
			else:
				# Stand guard and search area
				return Vector3.ZERO

	return Vector3.ZERO

func _create_3d_alert_indicator():
	if not enemy:
		return
	alert_indicator_3d = Label3D.new()
	alert_indicator_3d.name = "StealthAlertIndicator"
	alert_indicator_3d.text = "🟢 隐蔽"
	alert_indicator_3d.billboard = StandardMaterial3D.BILLBOARD_ENABLED
	alert_indicator_3d.no_depth_test = true
	alert_indicator_3d.font_size = 48
	alert_indicator_3d.position = Vector3(0, 2.2, 0)
	alert_indicator_3d.visible = false
	enemy.add_child(alert_indicator_3d)

func process_detection(delta: float, player: CharacterBody3D) -> float:
	if not enemy or not player or not is_instance_valid(player):
		return 0.0

	var to_player = player.global_position - enemy.global_position
	var dist = to_player.length()

	# Check Line of Sight
	var is_in_los = false
	var space_state = enemy.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(enemy.global_position + Vector3(0, 1.5, 0), player.global_position + Vector3(0, 1.2, 0))
	query.exclude = [enemy.get_rid()]
	query.collision_mask = 1 | 2 # Environment & Player

	var result = space_state.intersect_ray(query)
	if result:
		var col = result.get("collider")
		if (col == player) or (col and (col.name == "Player" or col.is_in_group("player") or col.get_parent() == player)):
			is_in_los = true

	if is_in_los:
		last_known_player_pos = player.global_position
		out_of_sight_timer = 0.0
		search_timer = 0.0

	# 1. SEARCH & DE-ESCALATION WHEN LOS IS LOST DURING COMBAT
	if not is_in_los or dist > max_vision_distance:
		out_of_sight_timer += delta
		if is_alerted:
			current_patrol_state = PatrolState.INVESTIGATE
			search_timer += delta
			if search_timer >= 5.0:
				# De-escalate! Stop chasing and drop to 50% CAUTION
				is_alerted = false
				has_been_alerted_once = true
				current_patrol_state = PatrolState.IDLE
				if player.has_method("show_status_indicator"):
					player.show_status_indicator("🟡 敌军放弃追踪，停在最后消失点附近 50% 戒备！", Color(1.0, 0.75, 0.1))

		if not is_alerted and has_been_alerted_once:
			# Cool down to 50% (0.5), NEVER below 0.5 once alerted!
			detection_progress = maxf(0.5, detection_progress - delta * 0.2)
			_update_3d_indicator()
			return detection_progress

	# 2. ACCOUSTIC SOUND & NOISE PROPAGATION (蹲下/卧倒完全静音)
	var horiz_vel = Vector2(player.velocity.x, player.velocity.z).length()
	var is_crouch = player.get("is_crouching") if "is_crouching" in player else false
	var is_prone_val = player.get("is_prone") if "is_prone" in player else false
	
	if horiz_vel > 0.5:
		if not is_crouch and not is_prone_val:
			var is_sprint = Input.is_key_pressed(KEY_SHIFT)
			if is_sprint and dist <= 22.0:
				detection_progress = minf(1.0, detection_progress + delta * 3.5)
				last_known_player_pos = player.global_position
			elif dist <= 12.0:
				detection_progress = minf(1.0, detection_progress + delta * 1.5)

	# 3. VISION CONE CHECK (视野锥形判定 - 正面 60° 视角)
	var forward = -enemy.global_transform.basis.z.normalized()
	var dir_to_player = to_player.normalized()
	var angle_deg = rad_to_deg(forward.angle_to(dir_to_player))

	# 处于敌人正面视线角内 (Angle <= 30°)
	if is_in_los and angle_deg <= vision_angle_deg * 0.5:
		if dist < 4.0:
			# 正面贴脸视域 (<4.0m) —— 哪怕蹲下或卧倒，站在敌人眼前会迅速被发现！
			detection_progress = minf(1.0, detection_progress + delta * 5.0)
		else:
			# 正面中远距离 (4m ~ 18m) —— 姿态降低可有效延缓暴露时间
			var base_speed = 3.2
			if is_prone_val:
				base_speed = 1.0  # 卧倒: 约 3~4 秒被发现
			elif is_crouch:
				base_speed = 1.8  # 蹲下: 约 2~3 秒被发现
				
			var proximity_mult = clampf(1.0 - ((dist - 4.0) / (max_vision_distance - 4.0)), 0.3, 1.2)
			detection_progress = minf(1.0, detection_progress + delta * base_speed * proximity_mult)

	if detection_progress >= 1.0 and not is_alerted:
		is_alerted = true
		has_been_alerted_once = true
		current_patrol_state = PatrolState.COMBAT
		if player.has_method("show_status_indicator"):
			player.show_status_indicator("🔴 敌军发现入侵者！进入战斗姿态！", Color(1.0, 0.15, 0.15))
			player.play_sound("metalClick", 1.2, 1.4, 2.0)

	_update_3d_indicator()
	return detection_progress

func _update_3d_indicator():
	if not alert_indicator_3d:
		return
		
	if detection_progress <= 0.0:
		alert_indicator_3d.visible = false
	elif current_patrol_state == PatrolState.INVESTIGATE:
		alert_indicator_3d.visible = true
		alert_indicator_3d.text = "🔍 搜索最后位置..."
		alert_indicator_3d.modulate = Color(1.0, 0.6, 0.1)
	elif detection_progress < 1.0:
		alert_indicator_3d.visible = true
		var pct = int(detection_progress * 100.0)
		alert_indicator_3d.text = "👁️ 警觉 " + str(pct) + "%"
		alert_indicator_3d.modulate = Color(1.0, 0.75, 0.1)
	else:
		alert_indicator_3d.visible = true
		alert_indicator_3d.text = "❗ 暴露 DETECTED"
		alert_indicator_3d.modulate = Color(1.0, 0.15, 0.15)
