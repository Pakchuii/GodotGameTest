extends Node

# Player Abilities, 3D Grapple Hook & Execution Systems
var player: CharacterBody3D = null

var is_grappling: bool = false
var grapple_target_pos: Vector3 = Vector3.ZERO
var grapple_rope_mesh: MeshInstance3D = null
var grapple_hook_claw: MeshInstance3D = null

var grapple_cooldown_timer: float = 0.0
const GRAPPLE_COOLDOWN = 3.5
const GRAPPLE_STAMINA_COST = 25.0

const MAX_GRAPPLE_DISTANCE = 22.0

func setup(player_node: CharacterBody3D):
	player = player_node

var is_grappling_enemy: bool = false
var is_enemy_grapple_locked: bool = false
var enemy_grapple_timer: float = 0.0
const ENEMY_GRAPPLE_WINDOW: float = 0.6
var grapple_target_enemy: Node3D = null

# Smooth Enemy Drag Motion variables
var is_pulling_enemy: bool = false
var pull_enemy_node: Node3D = null
var pull_enemy_timer: float = 0.0

var stealth_target_enemy: CharacterBody3D = null
var current_highlighted_enemy: CharacterBody3D = null
var highlight_pulse_timer: float = 0.0
var highlight_mat: StandardMaterial3D = null

func _process(delta: float):
	if grapple_cooldown_timer > 0.0:
		grapple_cooldown_timer -= delta
		
	# ALWAYS update grapple rope and claw position every render frame!
	_update_grapple_rope()

func update_abilities(delta: float):
	# Process 0.6s Reaction Window for Enemy Grapple Lock
	if is_enemy_grapple_locked:
		_process_enemy_grapple_lock(delta)
	elif is_pulling_enemy and is_instance_valid(pull_enemy_node):
		grapple_target_pos = pull_enemy_node.global_position + Vector3(0, 1.2, 0)

# Point-to-Segment 3D Crosshair Ray Distance Formula
func _dist_point_to_segment(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab = b - a
	var len_sq = ab.length_squared()
	if len_sq < 0.001:
		return p.distance_to(a)
	var t = clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	var proj = a + ab * t
	return p.distance_to(proj)

# Infallible Aim-Beam Crosshair Enemy Lock-on Detection System
func _find_enemy_at_hit(hit_pt: Vector3, col: Object) -> CharacterBody3D:
	# 1. Direct Ancestry Check on collision node
	if col:
		var curr = col
		while curr and curr != player.get_tree().root:
			if curr is CharacterBody3D and (curr.is_in_group("Enemy") or curr.is_in_group("enemies") or curr.is_in_group("enemy") or curr.has_method("take_damage")):
				return curr
			if curr.owner and curr.owner is CharacterBody3D and (curr.owner.is_in_group("Enemy") or curr.owner.has_method("take_damage")):
				return curr.owner
			curr = curr.get_parent()

	# 2. Crosshair Aiming Beam Distance Check (from camera through crosshair to hit_pt / max distance)
	var cam = player.camera if ("camera" in player and player.camera) else player.get_viewport().get_camera_3d()
	var ray_start = cam.global_position if cam else player.global_position + Vector3(0, 1.5, 0)
	var ray_end = hit_pt if hit_pt != Vector3.ZERO else (ray_start + (-cam.global_transform.basis.z if cam else -player.global_transform.basis.z) * 30.0)
	
	var candidates: Array = []
	for grp in ["Enemy", "enemies", "enemy"]:
		candidates.append_array(player.get_tree().get_nodes_in_group(grp))

	var closest_enemy: CharacterBody3D = null
	var min_beam_dist: float = 3.8 # Within 3.8m beam radius of aiming crosshair!
	var closest_player_dist: float = 999.0

	for e in candidates:
		if is_instance_valid(e) and e is CharacterBody3D:
			var e_center = e.global_position + Vector3(0, 1.0, 0)
			var p_dist = player.global_position.distance_to(e.global_position)
			if p_dist <= 28.0:
				var beam_dist = _dist_point_to_segment(e_center, ray_start, ray_end)
				if beam_dist <= min_beam_dist and p_dist < closest_player_dist:
					min_beam_dist = beam_dist
					closest_player_dist = p_dist
					closest_enemy = e

	if closest_enemy:
		return closest_enemy

	return null

func fire_grapple():
	if not player or not player.ray_cast:
		return
		
	if grapple_cooldown_timer > 0.0:
		player.show_status_indicator("⚠️ 战术钩爪充能中 (剩余 %.1fs)" % grapple_cooldown_timer, Color(1.0, 0.4, 0.2))
		player.play_sound("metalClick", 1.0, 1.0, -5.0)
		return
		
	if player.stamina < GRAPPLE_STAMINA_COST:
		player.show_status_indicator("⚠️ 战术钩爪体力不足 (需 %d 体力)" % int(GRAPPLE_STAMINA_COST), Color(1.0, 0.3, 0.3))
		player.play_sound("metalClick", 1.0, 1.0, -5.0)
		return

	if player.ray_cast.is_colliding():
		var hit_pt = player.ray_cast.get_collision_point()
		var col = player.ray_cast.get_collider()
		var max_dist = player.get("MAX_GRAPPLE_DISTANCE") if "MAX_GRAPPLE_DISTANCE" in player else 25.0
		
		var dist = player.global_position.distance_to(hit_pt)
		if dist > max_dist:
			player.show_status_indicator("⚠️ 钩爪超出最大射程 (最大 %.1fm)" % max_dist, Color(1.0, 0.3, 0.3))
			player.play_sound("metalClick", 1.0, 1.0, -5.0)
			return
			
		# 🎯 随距离动态计算动能消耗 (最远距离 22m 消耗精准 60% 动能)
		var dist_ratio = clampf(dist / max_dist, 0.15, 1.0)
		var momentum_cost = player.max_momentum * (0.15 + (dist_ratio * 0.45))
		
		if player.get("is_momentum_overheated") or player.momentum < (momentum_cost - 0.1):
			player.show_status_indicator("⚠️ 动能不足！(需要 %.0f 点动能，当前 %.0f 点)" % [momentum_cost, player.momentum], Color(1.0, 0.35, 0.2))
			player.play_sound("metalClick", 1.0, 1.0, -5.0)
			return

		player.stamina = maxf(player.stamina - GRAPPLE_STAMINA_COST, 0.0)
		player.momentum = maxf(player.momentum - momentum_cost, 0.0)
		if player.has_method("_update_stamina_and_momentum_bars"):
			player._update_stamina_and_momentum_bars()

		grapple_target_pos = hit_pt
		
		# Camera Crosshair Aim-Beam & Ancestry Enemy Detection
		var target_enemy = _find_enemy_at_hit(hit_pt, col)

		if target_enemy and is_instance_valid(target_enemy):
			# ENEMY LOCK MODE: Enter 0.6s Reaction Window with ZERO forced displacement!
			is_enemy_grapple_locked = true
			enemy_grapple_timer = ENEMY_GRAPPLE_WINDOW
			grapple_target_enemy = target_enemy
			grapple_target_pos = target_enemy.global_position + Vector3(0, 1.2, 0)
			is_grappling = false
			player.set("is_grappling", false)
			
			Engine.time_scale = 0.55 # 0.55x Matrix slow-mo to give reaction time!
			player.get_tree().create_timer(0.4, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
			
			player.show_status_indicator("🪝 锁定敌军！(消耗 %.0f%% 动能) [按 SPACE 借敌跃升 | 按 F 拽拉]" % (momentum_cost / player.max_momentum * 100.0), Color(0.2, 0.95, 1.0))
			player.play_sound("zap1", 1.2, 1.4, 2.0)
			_spawn_grapple_visuals(grapple_target_pos, target_enemy)
		else:
			# TERRAIN HOOK MODE: Immediate pull towards environment
			is_enemy_grapple_locked = false
			grapple_target_enemy = null
			is_grappling = true
			player.set("is_grappling", true)
			player.set("grapple_target_pos", hit_pt)
			grapple_cooldown_timer = 3.0
			player.show_status_indicator("🪝 战术钩爪发射！(消耗 %.0f%% 动能 | 按 SPACE 弹射)" % (momentum_cost / player.max_momentum * 100.0), Color(0.2, 0.85, 1.0))
			player.play_sound("zap1", 1.2, 1.4, 2.0)
			_spawn_grapple_visuals(hit_pt, null)
	else:
		player.show_status_indicator("⚠️ 未锁定可钩挂的障碍/墙面/敌军", Color(1.0, 0.7, 0.2))

func _process_enemy_grapple_lock(delta: float):
	if not is_enemy_grapple_locked or not is_instance_valid(grapple_target_enemy):
		_cancel_enemy_grapple_lock()
		return

	enemy_grapple_timer -= delta
	grapple_target_pos = grapple_target_enemy.global_position + Vector3(0, 1.2, 0)
	_update_grapple_rope()

	var dir = (grapple_target_pos - player.global_position).normalized()

	# Choice 1: Press SPACE within window -> Enemy Vault Leap!
	if Input.is_key_pressed(KEY_SPACE):
		Engine.time_scale = 1.0
		is_enemy_grapple_locked = false
		player.velocity = dir * 13.5 + Vector3.UP * 4.5
		player.set("air_dash_count", 0) # Reset air double dash!
		grapple_cooldown_timer = 3.0
		_clean_grapple_visuals()
		player.show_status_indicator("🚀 借敌踏板弹射跃升！(敌躯踏板重置双跳)", Color(0.2, 0.95, 0.5))
		player.play_sound("clothBelt2", 1.0, 1.3, 3.0)
		return

	# Choice 2: Press F within window -> Smooth Drag Enemy to Player via Godot 4 Tween!
	if Input.is_key_pressed(KEY_F):
		_start_enemy_drag_pull_tween()
		return

	# Option C: Timeout -> Automatic Disconnect with ZERO Forced Displacement!
	if enemy_grapple_timer <= 0.0:
		Engine.time_scale = 1.0
		is_enemy_grapple_locked = false
		grapple_cooldown_timer = 3.0
		_clean_grapple_visuals()
		player.show_status_indicator("🪝 钩爪锁定超时自动脱钩 (零强迫位移)", Color(0.7, 0.7, 0.7))

func _start_enemy_drag_pull_tween():
	if not is_instance_valid(grapple_target_enemy):
		return
		
	Engine.time_scale = 1.0
	is_enemy_grapple_locked = false
	is_pulling_enemy = true
	pull_enemy_node = grapple_target_enemy
	
	var look_dir = -player.global_transform.basis.z.normalized()
	var target_pull_pos = player.global_position + look_dir * 1.8
	
	pull_enemy_node.set("is_being_pulled", true)
	
	var tween = player.create_tween()
	tween.tween_property(pull_enemy_node, "global_position", target_pull_pos, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(func():
		if is_instance_valid(pull_enemy_node):
			is_pulling_enemy = false
			pull_enemy_node.set("is_being_pulled", false)
			pull_enemy_node.global_position = target_pull_pos
			
			var arc_dmg = player.get("grapple_arc_damage") if player.get("grapple_arc_damage") != null else 0.0
			var has_arc_card = arc_dmg > 0.0 or (player.get("picked_unique_perks") != null and "grapple_arc" in player.picked_unique_perks)
			
			if has_arc_card:
				# Grapple Arc Perk Card Active: Deal 45 electro damage and knock down into kneeling Glory Execution state!
				if pull_enemy_node.has_method("take_damage"):
					pull_enemy_node.take_damage(45, "body", player)
				pull_enemy_node.set("is_downed", true)
				pull_enemy_node.set("downed_timer", 4.0)
				if pull_enemy_node.has_method("stagger"):
					pull_enemy_node.stagger(3.0)
				player.show_status_indicator("⚡ 电弧脉冲重创击倒！(解锁荣耀跪地处决，按 F 抽弹)", Color(0.2, 0.95, 0.5))
				player.play_sound("zap1", 1.2, 1.4, 2.0)
			else:
				# Standard Pull without perk card: Pull to face without instant execution knockdown!
				if pull_enemy_node.has_method("stagger"):
					pull_enemy_node.stagger(0.8)
				player.show_status_indicator("🪝 战术拽拉！(未装备 [电弧脉冲] 卡牌，未直接破防击倒)", Color(0.9, 0.8, 0.3))
				player.play_sound("clothBelt", 1.2, 1.4, 2.0)
				
			grapple_cooldown_timer = 3.0
			_clean_grapple_visuals()
	)
	player.show_status_indicator("🪝 飞线抓拉中...", Color(0.3, 0.95, 0.5))

func _cancel_enemy_grapple_lock():
	Engine.time_scale = 1.0
	is_enemy_grapple_locked = false
	_clean_grapple_visuals()

func check_stealth_takedown(delta: float):
	if not player:
		return
		
	stealth_target_enemy = null
	
	var candidates: Array = []
	for grp in ["Enemy", "enemies", "enemy"]:
		candidates.append_array(player.get_tree().get_nodes_in_group(grp))

	var unique_enemies: Array = []
	for e in candidates:
		if is_instance_valid(e) and not unique_enemies.has(e):
			unique_enemies.append(e)

	for e in unique_enemies:
		if is_instance_valid(e) and player.global_position.distance_to(e.global_position) <= 5.0:
			var alert_progress = e.get("stealth_alert_progress") if "stealth_alert_progress" in e else 100.0
			var is_alerted = e.get("is_stealth_alerted") if "is_stealth_alerted" in e else false
			
			if alert_progress < 80.0 and not is_alerted:
				var enemy_forward = -e.global_transform.basis.z.normalized()
				var model_node = e.get_node_or_null("AnimationLibrary_Godot_Standard")
				if not model_node:
					model_node = e.get_node_or_null("Model")
				if model_node and model_node is Node3D:
					enemy_forward = -model_node.global_transform.basis.z.normalized()

				var to_player = (player.global_position - e.global_position)
				to_player.y = 0.0
				
				if to_player.length() > 0.01:
					var dir_to_player = to_player.normalized()
					var dot = enemy_forward.dot(dir_to_player)
					
					if dot >= -0.2:
						stealth_target_enemy = e
						_update_execution_highlight(delta, e)
						return

	_clear_execution_highlight()

func _update_execution_highlight(delta: float, target_enemy: CharacterBody3D):
	if target_enemy != current_highlighted_enemy:
		_clear_execution_highlight()
		current_highlighted_enemy = target_enemy
		if current_highlighted_enemy and is_instance_valid(current_highlighted_enemy):
			_apply_execution_highlight(current_highlighted_enemy)

	if current_highlighted_enemy and is_instance_valid(current_highlighted_enemy) and highlight_mat:
		highlight_pulse_timer += delta * 8.0
		var glow_energy = 1.8 + sin(highlight_pulse_timer) * 1.0
		highlight_mat.emission_energy_multiplier = glow_energy

func _apply_execution_highlight(enemy: CharacterBody3D):
	if highlight_mat == null:
		highlight_mat = StandardMaterial3D.new()
		highlight_mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		highlight_mat.albedo_color = Color(0.1, 0.95, 1.0, 0.85)
		highlight_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		highlight_mat.emission_enabled = true
		highlight_mat.emission = Color(0.15, 0.9, 1.0)
		highlight_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for child in enemy.get_children():
		if child is MeshInstance3D:
			child.material_override = highlight_mat
		elif child.get_child_count() > 0:
			for sub_c in child.get_children():
				if sub_c is MeshInstance3D:
					sub_c.material_override = highlight_mat

func _clear_execution_highlight():
	if current_highlighted_enemy and is_instance_valid(current_highlighted_enemy):
		for child in current_highlighted_enemy.get_children():
			if child is MeshInstance3D:
				child.material_override = null
			elif child.get_child_count() > 0:
				for sub_c in child.get_children():
					if sub_c is MeshInstance3D:
						sub_c.material_override = null
	current_highlighted_enemy = null

func execute_stealth_takedown() -> bool:
	var target = stealth_target_enemy
	if not target or not is_instance_valid(target):
		var enemies = player.get_tree().get_nodes_in_group("Enemy")
		if enemies.size() == 0:
			enemies = player.get_tree().get_nodes_in_group("enemies")
		for e in enemies:
			if is_instance_valid(e) and player.global_position.distance_to(e.global_position) <= 5.0:
				target = e
				break

	if target and is_instance_valid(target):
		if target.has_method("take_damage"):
			_clear_execution_highlight()
			
			# Cinematic Slow-motion Hitstop Frame Effect (0.15s)
			Engine.time_scale = 0.25
			player.get_tree().create_timer(0.08, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
			
			target.take_damage(999, "head", player)
			player.show_status_indicator("🗡️ 战术背刺暗杀成功！无声秒杀 + 50% 潜行经验！", Color(0.3, 1.0, 0.4))
			player.play_sound("clothBelt", 1.2, 1.4, 2.0)
			if player.has_method("_reward_execution_ammo"):
				player._reward_execution_ammo()
			
			var rpg_mgr = player.get_node_or_null("/root/RpgManager")
			if rpg_mgr and rpg_mgr.has_method("add_style_points"):
				rpg_mgr.add_style_points(120.0, "stealth_takedown")
				
			stealth_target_enemy = null
			return true
	return false

func process_grapple(delta: float):
	if not is_grappling:
		return

	_update_grapple_rope()
	var dir = (grapple_target_pos - player.global_position).normalized()
	
	# Electric Arc Pulse Perk Card Damage to Enemies on path
	var arc_dmg = player.get("grapple_arc_damage") if player.get("grapple_arc_damage") != null else 0.0
	if arc_dmg > 0.0:
		var enemies = player.get_tree().get_nodes_in_group("Enemy")
		for e in enemies:
			if is_instance_valid(e) and player.global_position.distance_to(e.global_position) <= 3.5:
				if e.has_method("take_damage"):
					e.take_damage(int(arc_dmg * delta * 4.0), "body", player)

	player.velocity = dir * 28.0

	# Branch 1: SPACE Key Input Handling for terrain cancel
	if Input.is_key_pressed(KEY_SPACE):
		is_grappling = false
		player.set("is_grappling", false)
		player.velocity = dir * 28.0 + Vector3.UP * 6.5
		grapple_cooldown_timer = 4.5 # Penalty 4.5s Cooldown!
		_clean_grapple_visuals()
		player.show_status_indicator("💨 钩爪中途解脱！(继承动能 100% + CD 延长至 4.5s)", Color(1.0, 0.75, 0.2))
		player.play_sound("clothBelt2", 0.9, 1.1, 2.0)
		return

	# Proximity Arrival at terrain target
	if player.global_position.distance_to(grapple_target_pos) < 2.2:
		is_grappling = false
		player.set("is_grappling", false)
		player.velocity += Vector3.UP * 4.5
		grapple_cooldown_timer = 3.0
		_clean_grapple_visuals()

func _spawn_grapple_visuals(target_pos: Vector3, parent_enemy: Node3D = null):
	_clean_grapple_visuals()
	
	# 1. Spawn Metallic 3D Hook Claw at target point
	grapple_hook_claw = MeshInstance3D.new()
	var claw_mesh = BoxMesh.new()
	claw_mesh.size = Vector3(0.35, 0.35, 0.35)
	grapple_hook_claw.mesh = claw_mesh
	
	var mat_claw = StandardMaterial3D.new()
	mat_claw.albedo_color = Color(0.2, 0.85, 1.0)
	mat_claw.metallic = 0.9
	mat_claw.emission_enabled = true
	mat_claw.emission = Color(0.2, 0.85, 1.0)
	mat_claw.emission_energy_multiplier = 3.0
	grapple_hook_claw.material_override = mat_claw
	
	if is_instance_valid(parent_enemy):
		parent_enemy.add_child(grapple_hook_claw)
		grapple_hook_claw.position = Vector3(0, 1.2, 0)
	else:
		player.get_tree().current_scene.add_child(grapple_hook_claw)
		grapple_hook_claw.global_position = target_pos
	
	# 2. Spawn 3D Energy Rope Cylinder Line
	grapple_rope_mesh = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.04
	cyl.bottom_radius = 0.04
	cyl.height = 1.0
	grapple_rope_mesh.mesh = cyl
	
	var mat_rope = StandardMaterial3D.new()
	mat_rope.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat_rope.albedo_color = Color(0.15, 0.75, 1.0, 0.9)
	mat_rope.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_rope.emission_enabled = true
	mat_rope.emission = Color(0.2, 0.85, 1.0)
	mat_rope.emission_energy_multiplier = 2.5
	grapple_rope_mesh.material_override = mat_rope
	
	player.get_tree().current_scene.add_child(grapple_rope_mesh)
	_update_grapple_rope()

func handle_grapple_input(event: InputEvent) -> bool:
	if not is_enemy_grapple_locked or not is_instance_valid(grapple_target_enemy):
		return false
		
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_SPACE or event.keycode == KEY_F:
			var dir = (grapple_target_enemy.global_position + Vector3(0, 1.2, 0) - player.global_position).normalized()
			if event.keycode == KEY_SPACE:
				# Option 1: Use enemy as vaulting pad to launch high into the air!
				Engine.time_scale = 1.0
				is_enemy_grapple_locked = false
				player.velocity = dir * 18.0 + Vector3.UP * 12.0
				player.set("air_dash_count", 0) # Reset air double dash!
				grapple_cooldown_timer = 3.0
				_clean_grapple_visuals()
				player.show_status_indicator("🚀 借敌踏板弹射跃升！(敌躯踏板重置双跳)", Color(0.2, 0.95, 0.5))
				player.play_sound("clothBelt2", 1.0, 1.3, 3.0)
				return true
			elif event.keycode == KEY_F:
				_start_enemy_drag_pull_tween()
				return true
	return false

func _update_grapple_rope():
	if (not is_grappling and not is_enemy_grapple_locked and not is_pulling_enemy) or not grapple_rope_mesh or not is_instance_valid(grapple_rope_mesh):
		return
		
	if (is_enemy_grapple_locked or is_pulling_enemy) and is_instance_valid(grapple_target_enemy):
		grapple_target_pos = grapple_target_enemy.global_position + Vector3(0, 1.2, 0)

	if is_instance_valid(grapple_hook_claw) and (not is_enemy_grapple_locked or not is_instance_valid(grapple_target_enemy)):
		grapple_hook_claw.global_position = grapple_target_pos
		
	var start_pos = player.global_position + Vector3(0, 1.2, 0)
	var end_pos = grapple_target_pos
	var dist = start_pos.distance_to(end_pos)
	
	if dist < 0.1:
		return
		
	grapple_rope_mesh.scale = Vector3(1.0, dist, 1.0)
	grapple_rope_mesh.global_position = start_pos.lerp(end_pos, 0.5)
	
	grapple_rope_mesh.look_at(end_pos, Vector3.UP)
	grapple_rope_mesh.rotate_object_local(Vector3.RIGHT, deg_to_rad(90))

func _clean_grapple_visuals():
	if grapple_rope_mesh and is_instance_valid(grapple_rope_mesh):
		grapple_rope_mesh.queue_free()
		grapple_rope_mesh = null
	if grapple_hook_claw and is_instance_valid(grapple_hook_claw):
		grapple_hook_claw.queue_free()
		grapple_hook_claw = null
