# ==========================================
# 战术越野战车 Drivable Tactical Vehicle
# ==========================================
# 支持玩家按 E 上车/下车，WASD 驾驶操控，Space 手刹，L 关开大灯，按 V 切换一/三人称视角。
# Supports boarding/unboarding with E, driving with WASD, handbrake with Space, headlights with L, 1st/3rd person toggle with V.
extends CharacterBody3D
class_name DrivableCar

signal vehicle_destroyed
signal player_boarded(player: Node3D)
signal player_unboarded(player: Node3D)

# 基础性能属性 Vehicle Stats
@export var max_health: float = 150.0
@export var max_speed: float = 35.0       # 极速 ~126 km/h
@export var acceleration: float = 6.5       # 重质真实感加速度 (0-100km/h 约 5.5 秒)
@export var turn_speed: float = 2.4
@export var reverse_speed: float = 7.5
@export var brake_decel: float = 16.0

var current_health: float = 150.0
var current_speed: float = 0.0
var driver_player: Node3D = null
var is_being_driven: bool = false
var headlights_on: bool = false
var is_first_person_driver: bool = false

# 引擎 RPM 与自动挡位动力学 Gear & RPM Dynamics
var current_rpm: float = 1000.0          # 1000 Idle - 7500 Redline
var current_gear: int = 1                # 1 - 5 Gears
var engine_vibration_phase: float = 0.0  # 发动机气门冲程动力微震相位

# 重力 Gravity
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

# 内部节点引用 Node References
var camera_pivot_3rd: Node3D = null
var spring_arm_3rd: SpringArm3D = null
var camera_3rd: Camera3D = null
var camera_1st: Camera3D = null

var headlight_left: SpotLight3D = null
var headlight_right: SpotLight3D = null
var body_mesh: MeshInstance3D = null
var wheels: Array = []
var interact_area: Area3D = null
var vehicle_hud: Control = null

# 视角控制与转向阻尼参数
var cam_rot_x: float = -0.15
var cam_rot_y: float = 0.0
const MOUSE_SENS: float = 0.003

var current_steer_angle: float = 0.0  # -1.0 (Left) to 1.0 (Right)
const STEER_ACCEL: float = 14.0       # 转向阻尼加速
const STEER_RETURN: float = 16.0      # 转向回正阻尼

func _ready() -> void:
	current_health = max_health
	collision_layer = 1
	collision_mask = 1
	
	_build_vehicle_visuals()
	_build_camera_system()
	_build_headlights()
	_build_interaction_area()
	
	add_to_group("Interactable")
	add_to_group("Vehicle")

func _build_vehicle_visuals():
	# 车身 Main chassis box
	var chassis_mesh = BoxMesh.new()
	chassis_mesh.size = Vector3(1.6, 0.65, 3.2)
	var chassis_mat = StandardMaterial3D.new()
	chassis_mat.albedo_color = Color(0.12, 0.15, 0.18)
	chassis_mat.metallic = 0.8
	chassis_mat.roughness = 0.3
	
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = chassis_mesh
	body_mesh.material_override = chassis_mat
	body_mesh.position.y = 0.5
	add_child(body_mesh)
	
	# 驾驶舱防护罩 Cockpit canopy
	var canopy_mesh = BoxMesh.new()
	canopy_mesh.size = Vector3(1.2, 0.55, 1.4)
	var canopy_mat = StandardMaterial3D.new()
	canopy_mat.albedo_color = Color(0.08, 0.45, 0.65, 0.4)
	canopy_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	canopy_mat.metallic = 0.9
	
	var canopy_node = MeshInstance3D.new()
	canopy_node.mesh = canopy_mesh
	canopy_node.material_override = canopy_mat
	canopy_node.position = Vector3(0.0, 1.0, -0.2)
	add_child(canopy_node)
	
	# 车轮 4 Wheels
	var wheel_mesh = CylinderMesh.new()
	wheel_mesh.top_radius = 0.35
	wheel_mesh.bottom_radius = 0.35
	wheel_mesh.height = 0.25
	var wheel_mat = StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.1, 0.1, 0.1)
	
	var wheel_offsets = [
		Vector3(0.9, 0.35, 1.0),   # 右后 Rear Right
		Vector3(-0.9, 0.35, 1.0),  # 左后 Rear Left
		Vector3(0.9, 0.35, -1.0),  # 右前 Front Right
		Vector3(-0.9, 0.35, -1.0)  # 左前 Front Left
	]
	
	for pos in wheel_offsets:
		var w_node = MeshInstance3D.new()
		w_node.mesh = wheel_mesh
		w_node.material_override = wheel_mat
		w_node.position = pos
		w_node.rotation.z = PI / 2.0
		add_child(w_node)
		wheels.append(w_node)
	
	# 碰撞体 Collision shape
	var col = CollisionShape3D.new()
	var col_box = BoxShape3D.new()
	col_box.size = Vector3(1.8, 1.2, 3.4)
	col.shape = col_box
	col.position.y = 0.7
	add_child(col)

func _build_camera_system():
	# 第三人称视角系统 3rd Person SpringArm Camera
	camera_pivot_3rd = Node3D.new()
	camera_pivot_3rd.name = "Pivot3rd"
	camera_pivot_3rd.position = Vector3(0.0, 1.2, -0.2)
	add_child(camera_pivot_3rd)
	
	spring_arm_3rd = SpringArm3D.new()
	spring_arm_3rd.spring_length = 4.0
	spring_arm_3rd.position = Vector3(0.0, 0.3, 0.0)
	camera_pivot_3rd.add_child(spring_arm_3rd)
	
	camera_3rd = Camera3D.new()
	camera_3rd.name = "VehicleCam3rd"
	camera_3rd.fov = 75.0
	camera_3rd.current = false
	spring_arm_3rd.add_child(camera_3rd)
	
	# 第一人称视角系统 1st Person Cockpit Camera
	camera_1st = Camera3D.new()
	camera_1st.name = "VehicleCam1st"
	camera_1st.position = Vector3(0.0, 1.05, -0.2)
	camera_1st.fov = 85.0
	camera_1st.current = false
	add_child(camera_1st)

func _build_headlights():
	headlight_left = SpotLight3D.new()
	headlight_left.position = Vector3(-0.6, 0.6, -1.65)
	headlight_left.spot_range = 35.0
	headlight_left.spot_angle = 35.0
	headlight_left.light_energy = 3.5
	headlight_left.light_color = Color(0.9, 0.95, 1.0)
	headlight_left.visible = false
	add_child(headlight_left)
	
	headlight_right = SpotLight3D.new()
	headlight_right.position = Vector3(0.6, 0.6, -1.65)
	headlight_right.spot_range = 35.0
	headlight_right.spot_angle = 35.0
	headlight_right.light_energy = 3.5
	headlight_right.light_color = Color(0.9, 0.95, 1.0)
	headlight_right.visible = false
	add_child(headlight_right)

func _build_interaction_area():
	interact_area = Area3D.new()
	interact_area.name = "InteractArea"
	var area_col = CollisionShape3D.new()
	var area_sph = SphereShape3D.new()
	area_sph.radius = 3.0
	area_col.shape = area_sph
	interact_area.add_child(area_col)
	add_child(interact_area)
	
	interact_area.body_entered.connect(_on_body_entered_area)
	interact_area.body_exited.connect(_on_body_exited_area)

func _on_body_entered_area(body: Node3D):
	if body.has_method("_update_hud") and "nearby_drivable_vehicle" in body:
		body.nearby_drivable_vehicle = self
		if body.has_method("update_interaction_prompt"):
			body.update_interaction_prompt("驾驶战术越野战车 [Press E]", true)

func _on_body_exited_area(body: Node3D):
	if "nearby_drivable_vehicle" in body and body.nearby_drivable_vehicle == self:
		body.nearby_drivable_vehicle = null
		if body.has_method("update_interaction_prompt"):
			body.update_interaction_prompt("", false)

func set_hovered(_hovered: bool):
	pass

var current_pitch_tilt: float = 0.0
var current_roll_tilt: float = 0.0
var wheel_spin_angle: float = 0.0
var impact_cooldown_timer: float = 0.0

func _physics_process(delta: float) -> void:
	if impact_cooldown_timer > 0.0:
		impact_cooldown_timer -= delta

	if not is_on_floor():
		velocity.y -= gravity * delta
		
	if is_being_driven:
		_handle_driving_physics(delta)
	else:
		current_speed = move_toward(current_speed, 0.0, brake_decel * 0.8 * delta)
		velocity.x = move_toward(velocity.x, 0.0, brake_decel * 0.8 * delta)
		velocity.z = move_toward(velocity.z, 0.0, brake_decel * 0.8 * delta)
		
	var prev_velocity = velocity
	var move_success = move_and_slide()
	
	# ========== 物理碰撞反馈与防遁地 Ground Clamp & Rebound ==========
	if global_position.y < 0.1:
		global_position.y = 0.1
		if velocity.y < 0.0:
			velocity.y = 0.0

	if prev_velocity.length() > 3.0:
		_process_collision_impact(prev_velocity, delta)
		
	_update_suspension_and_wheels(delta)
	_update_vehicle_hud()

func _handle_driving_physics(delta: float):
	var move_fwd = 0.0
	var input_steer = 0.0
	
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_fwd += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_fwd -= 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_steer += 1.0
		
	var is_handbrake = Input.is_key_pressed(KEY_SPACE)
	
	# 🏎️ 极速手刹漂移烟雾与离心效果 Drift Smoke FX
	if is_handbrake and absf(current_speed) > 4.0 and is_being_driven:
		_spawn_drift_smoke_fx()
	
	# 拟真平滑挡位加速曲线 Progressive Engine Acceleration Curve
	var speed_ratio = clampf(absf(current_speed) / max_speed, 0.0, 1.0)
	var dynamic_accel = lerpf(acceleration * 1.15, acceleration * 0.2, pow(speed_ratio, 0.75))
	
	# 油门与刹车惯性 Throttle, Braking & Heavy Inertia
	if is_handbrake:
		current_speed = move_toward(current_speed, 0.0, brake_decel * 1.6 * delta)
	elif move_fwd > 0.0:
		current_speed = move_toward(current_speed, max_speed, dynamic_accel * delta)
	elif move_fwd < 0.0:
		current_speed = move_toward(current_speed, -reverse_speed, acceleration * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, acceleration * 0.35 * delta)
		
	# ========== 转向阻尼感与车速阻尼衰减 Steering Damping & Speed Resistance ==========
	var target_steer = input_steer
	if input_steer != 0.0:
		# 逐渐增加阻尼转向角度 Smooth damped buildup
		current_steer_angle = move_toward(current_steer_angle, target_steer, STEER_ACCEL * delta)
	else:
		# 松开按键时，阻尼回正 (Self-centering with damping)
		current_steer_angle = move_toward(current_steer_angle, 0.0, STEER_RETURN * delta)
		
	var target_pitch = 0.0
	var target_roll = 0.0
	
	if absf(current_speed) > 0.2:
		# 高速转向阻尼衰减 (High speed steering resistance: reduces spin at 80km/h for heavy tire grip feel!)
		var speed_steer_factor = lerpf(1.0, 0.78, speed_ratio)  # 兼顾转向敏捷与高速贴地感
		
		var effective_turn_rate = turn_speed * speed_steer_factor * (1.35 if is_handbrake else 1.0)
		var turn = sign(current_speed) * current_steer_angle
		rotate_y(-turn * effective_turn_rate * delta)
		
		# 车身侧倾与俯仰姿态 Roll & Pitch
		target_roll = -current_steer_angle * speed_ratio * 0.08
		if move_fwd > 0:
			target_pitch = -0.04
		elif move_fwd < 0:
			target_pitch = 0.04
	elif is_handbrake:
		target_pitch = 0.03
		
	current_pitch_tilt = lerpf(current_pitch_tilt, target_pitch, delta * 6.0)
	current_roll_tilt = lerpf(current_roll_tilt, target_roll, delta * 6.0)
	
	if body_mesh:
		body_mesh.rotation.x = current_pitch_tilt
		body_mesh.rotation.z = current_roll_tilt
		
	# 前车轮动态转向摆角 Front Wheel Damped Yaw Rotation
	if wheels.size() >= 4:
		var target_wheel_yaw = -current_steer_angle * 0.5  # 约 28 度转向角
		if is_instance_valid(wheels[2]):
			wheels[2].rotation.y = lerpf(wheels[2].rotation.y, target_wheel_yaw, delta * 15.0)
		if is_instance_valid(wheels[3]):
			wheels[3].rotation.y = lerpf(wheels[3].rotation.y, target_wheel_yaw, delta * 15.0)
	
	# 沿车身向量推动 Push along local forward
	var fwd_dir = -global_transform.basis.z.normalized()
	var target_vel = fwd_dir * current_speed
	
	# 侧滑与轮胎抓地力（手刹时漂移，正常时重质抓地）
	var grip_rate = 3.5 if is_handbrake else 12.0
	velocity.x = lerpf(velocity.x, target_vel.x, delta * grip_rate)
	velocity.z = lerpf(velocity.z, target_vel.z, delta * grip_rate)

func _process_collision_impact(prev_vel: Vector3, _delta: float):
	if impact_cooldown_timer > 0.0:
		return
		
	var speed = prev_vel.length()
	for i in range(get_slide_collision_count()):
		var col = get_slide_collision(i)
		var collider = col.get_collider()
		var normal = col.get_normal()
		
		# 1. 撞击敌人 Road Rage Enemy Collision
		if collider and (collider.is_in_group("Enemy") or collider.is_in_group("enemies")):
			if collider.has_method("take_damage"):
				var dmg = int(speed * 4.5)
				collider.take_damage(dmg, "body", driver_player if driver_player else self)
			if "velocity" in collider:
				var push_dir = prev_vel.normalized()
				push_dir.y = 0.35
				collider.velocity += push_dir * speed * 2.2
			impact_cooldown_timer = 0.2
			break
			
		# 2. 撞击墙体/障碍物 Heavy Damped Wall Collision
		if normal.dot(Vector3.UP) < 0.7:  # 垂直墙面
			var reflect_dir = prev_vel.bounce(normal)
			reflect_dir.y = 0.0  # 严禁向下垂直撞击速度，杜绝穿透卡地
			velocity.x = reflect_dir.x * 0.10
			velocity.z = reflect_dir.z * 0.10
			current_speed = velocity.length() * sign(velocity.dot(-global_transform.basis.z))
			
			impact_cooldown_timer = 0.3
			
			# 触发摄像机震动 Impact Screen Shake
			if driver_player and driver_player.has_method("add_fp_recoil_impulse"):
				driver_player.add_fp_recoil_impulse(0.15, 0.1)
			if driver_player and driver_player.has_method("show_status_indicator"):
				driver_player.show_status_indicator("💥 车辆撞击！", Color(1.0, 0.4, 0.2))
			break

func _update_suspension_and_wheels(delta: float):
	# 4 车轮旋转 Roll 4 wheels
	wheel_spin_angle += current_speed * delta * 3.5
	for i in range(wheels.size()):
		var w = wheels[i]
		if is_instance_valid(w):
			w.rotation.x = wheel_spin_angle

func _handle_mouse_look(relative: Vector2):
	if is_first_person_driver:
		# 第一人称驾驶舱视角 1st person cockpit view
		if camera_1st:
			camera_1st.rotate_y(-relative.x * MOUSE_SENS)
			camera_1st.rotation.x = clamp(camera_1st.rotation.x - relative.y * MOUSE_SENS, deg_to_rad(-45.0), deg_to_rad(45.0))
	else:
		# 第三人称自由观察视角 3rd person orbit view
		cam_rot_y -= relative.x * MOUSE_SENS
		cam_rot_x -= relative.y * MOUSE_SENS
		cam_rot_x = clamp(cam_rot_x, deg_to_rad(-60.0), deg_to_rad(30.0))
		
		if camera_pivot_3rd:
			camera_pivot_3rd.rotation.y = cam_rot_y
			camera_pivot_3rd.rotation.x = cam_rot_x

func toggle_view_mode():
	is_first_person_driver = !is_first_person_driver
	if is_first_person_driver:
		if camera_1st:
			camera_1st.current = true
			camera_1st.rotation = Vector3.ZERO
		if camera_3rd:
			camera_3rd.current = false
	else:
		if camera_3rd:
			camera_3rd.current = true
		if camera_1st:
			camera_1st.current = false

func toggle_headlights():
	headlights_on = !headlights_on
	if headlight_left:
		headlight_left.visible = headlights_on
	if headlight_right:
		headlight_right.visible = headlights_on

func board(player: Node3D):
	driver_player = player
	is_being_driven = true
	
	if is_first_person_driver:
		if camera_1st:
			camera_1st.current = true
	else:
		if camera_3rd:
			camera_3rd.current = true
			
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_create_vehicle_hud()
	player_boarded.emit(player)

func unboard() -> Vector3:
	var exit_pos = global_transform.origin + global_transform.basis.x * 2.0  # 车身左侧下车
	is_being_driven = false
	var player = driver_player
	driver_player = null
	
	if camera_3rd:
		camera_3rd.current = false
	if camera_1st:
		camera_1st.current = false
		
	_remove_vehicle_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player_unboarded.emit(player)
	return exit_pos

func take_damage(amount: float, _zone = "body", _attacker = null):
	current_health -= amount
	if current_health <= 0.0:
		_destroy()

func _destroy():
	vehicle_destroyed.emit()
	queue_free()

# ==========================================
# 载具 HUD (速度表 / HP / 大灯 / 提示)
# ==========================================

func _create_vehicle_hud():
	_remove_vehicle_hud()
	var main = get_tree().current_scene
	if not main:
		return
	var ui = main.get_node_or_null("UI")
	if not ui:
		return
		
	vehicle_hud = Control.new()
	vehicle_hud.name = "VehicleHUD"
	vehicle_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	vehicle_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(vehicle_hud)
	
	# 速度表仪表盘 Speedometer Dashboard (Bottom-Right)
	var spd_panel = PanelContainer.new()
	spd_panel.name = "DashboardPanel"
	spd_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spd_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	spd_panel.anchor_left = 1.0
	spd_panel.anchor_top = 1.0
	spd_panel.anchor_right = 1.0
	spd_panel.anchor_bottom = 1.0
	spd_panel.offset_left = -310
	spd_panel.offset_top = -170
	spd_panel.offset_right = -20
	spd_panel.offset_bottom = -20
	
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.94)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.2, 0.9, 1.0, 0.9)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	spd_panel.add_theme_stylebox_override("panel", sb)
	vehicle_hud.add_child(spd_panel)
	
	var margin = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	spd_panel.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)
	
	var title = Label.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.text = "🏎️ 战术越野战车 仪表盘 (TACTICAL DASHBOARD)"
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(0.2, 0.95, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	
	# 动态数字车速
	var spd_lbl = Label.new()
	spd_lbl.name = "SpeedLabel"
	spd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spd_lbl.text = "0 KM/H"
	spd_lbl.add_theme_font_size_override("font_size", 34)
	spd_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	spd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(spd_lbl)
	
	# 挡位与 RPM 文本
	var gear_lbl = Label.new()
	gear_lbl.name = "GearLabel"
	gear_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_lbl.text = "[ D 1 挡 ]   RPM: 1000"
	gear_lbl.add_theme_font_size_override("font_size", 14)
	gear_lbl.add_theme_color_override("font_color", Color(0.3, 0.95, 0.7))
	gear_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(gear_lbl)
	
	# RPM 动态转速能量条 RPM Bar
	var rpm_bg = ColorRect.new()
	rpm_bg.name = "RPMBg"
	rpm_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rpm_bg.custom_minimum_size = Vector2(0, 10)
	rpm_bg.color = Color(0.1, 0.15, 0.2, 0.8)
	
	var rpm_fill = ColorRect.new()
	rpm_fill.name = "RPMFill"
	rpm_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rpm_fill.custom_minimum_size = Vector2(0, 10)
	rpm_fill.color = Color(0.2, 0.9, 1.0)
	rpm_bg.add_child(rpm_fill)
	vbox.add_child(rpm_bg)
	
	var info_lbl = Label.new()
	info_lbl.name = "InfoLabel"
	info_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_lbl.text = "💡 大灯: OFF | 🎥 视角: 3rd"
	info_lbl.add_theme_font_size_override("font_size", 12)
	info_lbl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(info_lbl)
	
	# 操作提示 Hint (Bottom-Center)
	var hint = Label.new()
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.text = "WASD 驾驶 | Space 手刹 | L 大灯 | V 切换视角 | E 下车"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.anchors_preset = Control.PRESET_CENTER_BOTTOM
	hint.anchor_left = 0.2
	hint.anchor_right = 0.8
	hint.anchor_top = 0.92
	hint.anchor_bottom = 0.96
	vehicle_hud.add_child(hint)

func _remove_vehicle_hud():
	if vehicle_hud and is_instance_valid(vehicle_hud):
		vehicle_hud.queue_free()
		vehicle_hud = null

func _update_vehicle_hud():
	if not vehicle_hud or not is_instance_valid(vehicle_hud):
		return
		
	var delta = get_physics_process_delta_time()
	engine_vibration_phase += delta * (12.0 + absf(current_speed) * 0.8)
	
	# 拟真气门动力微震波动 (At high speed, speed fluctuates ±1.8 km/h realistically)
	var raw_kmh = absf(current_speed) * 3.6
	var vib_kmh = raw_kmh
	if raw_kmh > 15.0:
		vib_kmh += sin(engine_vibration_phase) * 1.8
	vib_kmh = maxf(0.0, vib_kmh)
	
	# 自动挡位判断 Automatic Gear Shift Dynamics (1 to 5)
	var g_min = 0.0
	var g_max = 25.0
	if vib_kmh < 25.0:
		current_gear = 1
		g_min = 0.0; g_max = 25.0
	elif vib_kmh < 50.0:
		current_gear = 2
		g_min = 25.0; g_max = 50.0
	elif vib_kmh < 85.0:
		current_gear = 3
		g_min = 50.0; g_max = 85.0
	elif vib_kmh < 115.0:
		current_gear = 4
		g_min = 85.0; g_max = 115.0
	else:
		current_gear = 5
		g_min = 115.0; g_max = 150.0
		
	# RPM 转速计算
	var ratio = clampf((vib_kmh - g_min) / maxf(1.0, g_max - g_min), 0.0, 1.0)
	var target_rpm = lerpf(2200.0, 7200.0, ratio)
	if vib_kmh <= 1.0:
		target_rpm = 1000.0
	current_rpm = lerpf(current_rpm, target_rpm + sin(engine_vibration_phase * 2.0) * 120.0, delta * 10.0)
	current_rpm = clampf(current_rpm, 1000.0, 7500.0)
	
	var spd_lbl = vehicle_hud.find_child("SpeedLabel", true, false)
	if spd_lbl:
		spd_lbl.text = str(int(vib_kmh)) + " KM/H"
		
	var gear_lbl = vehicle_hud.find_child("GearLabel", true, false)
	if gear_lbl:
		var gear_str = "R" if current_speed < -0.5 else ("N" if absf(current_speed) <= 0.1 else str(current_gear))
		gear_lbl.text = "[ " + gear_str + " 挡 ]   RPM: " + str(int(current_rpm))
		
	var rpm_fill = vehicle_hud.find_child("RPMFill", true, false)
	if rpm_fill:
		var fill_ratio = clampf((current_rpm - 1000.0) / 6500.0, 0.0, 1.0)
		rpm_fill.size.x = 276 * fill_ratio
		if current_rpm > 6200.0:
			rpm_fill.color = Color(1.0, 0.25, 0.2) # 红线区
		elif current_rpm > 4500.0:
			rpm_fill.color = Color(1.0, 0.8, 0.2) # 中高转速区
		else:
			rpm_fill.color = Color(0.2, 0.9, 1.0) # 正常区
		
	var info_lbl = vehicle_hud.find_child("InfoLabel", true, false)
	if info_lbl:
		var is_handbrake = Input.is_key_pressed(KEY_SPACE)
		var drift_str = " | 🏎️ DRIFT" if (is_handbrake and raw_kmh > 15.0) else ""
		info_lbl.text = "💡 大灯: " + ("ON" if headlights_on else "OFF") + " | 🎥 视角: " + ("1st 驾驶" if is_first_person_driver else "3rd 全景") + drift_str

func _spawn_drift_smoke_fx():
	var smoke = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = randf_range(0.2, 0.45)
	sphere.height = sphere.radius * 2.0
	smoke.mesh = sphere
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.85, 0.9, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.material_override = mat
	
	get_tree().current_scene.add_child(smoke)
	smoke.global_position = global_position + Vector3(randf_range(-0.8, 0.8), 0.1, randf_range(-1.0, 1.0))
	
	var tween = create_tween()
	tween.tween_property(smoke, "scale", Vector3(2.5, 2.5, 2.5), 0.35)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tween.tween_callback(smoke.queue_free)
