extends CharacterBody3D
class_name ReconCar

# 侦察车信号 / Recon Car Signals
signal car_destroyed
signal distance_warning
signal distance_critical
signal enemy_marked(enemy)

# 基础属性 / Base Stats
@export var max_health: float = 20.0
@export var speed: float = 6.0
@export var turn_speed: float = 3.0
@export var acceleration: float = 10.0
@export var scan_radius: float = 15.0
@export var max_distance: float = 25.0
@export var warning_distance: float = 18.0

var current_health: float
var is_being_controlled: bool = false
var origin_position: Vector3

# 重力 / Gravity
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

# 节点引用 / Node References
var camera_pivot: Node3D
var camera: Camera3D
var scan_timer: Timer

# 摄像机控制变量 / Camera Control Variables
var mouse_sensitivity: float = 0.002
var camera_rotation_x: float = 0.0
var camera_rotation_y: float = 0.0

func _ready() -> void:
	current_health = max_health
	origin_position = global_position
	
	_create_visuals()
	_create_camera_system()
	_create_collision()
	
	# 设置扫描计时器 / Setup scan timer
	scan_timer = Timer.new()
	scan_timer.wait_time = 0.5
	scan_timer.timeout.connect(_on_scan_timer_timeout)
	add_child(scan_timer)
	scan_timer.start()

func _physics_process(delta: float) -> void:
	# 处理重力 / Handle gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	if is_being_controlled:
		_handle_movement(delta)
	else:
		# 停止移动，保留重力 / Stop moving, keep gravity
		velocity.x = move_toward(velocity.x, 0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0, acceleration * delta)
	
	move_and_slide()
	_check_distance()

var owner_player: Node3D = null
var distance_to_owner: float = 0.0

func setup(player: Node3D):
	owner_player = player

func start_control():
	set_controlled(true)

func stop_control():
	set_controlled(false)

func _handle_mouse_look(relative: Vector2):
	camera_rotation_y -= relative.x * mouse_sensitivity
	camera_rotation_x -= relative.y * mouse_sensitivity
	camera_rotation_x = clamp(camera_rotation_x, -PI/3, PI/4) # 限制仰角 / Limit pitch
	
	if camera_pivot:
		camera_pivot.rotation.y = camera_rotation_y
		camera_pivot.rotation.x = camera_rotation_x

func _input(event: InputEvent) -> void:
	if is_being_controlled and event is InputEventMouseMotion:
		_handle_mouse_look(event.relative)

func _handle_movement(delta: float) -> void:
	var move_fwd = 0.0
	var steer_dir = 0.0
	
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_fwd += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_fwd -= 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer_dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer_dir += 1.0
		
	# 仅在前进或后退时允许转向 / Only steer when moving
	if move_fwd != 0.0:
		var turn = sign(move_fwd) * steer_dir
		rotate_y(-turn * turn_speed * delta)
		
	var forward_dir = -global_transform.basis.z.normalized()
	var target_speed = move_fwd * speed
	
	var target_vel_x = forward_dir.x * target_speed
	var target_vel_z = forward_dir.z * target_speed
	
	velocity.x = move_toward(velocity.x, target_vel_x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_vel_z, acceleration * delta)

func set_controlled(controlled: bool) -> void:
	is_being_controlled = controlled
	if camera:
		camera.current = controlled
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func take_damage(amount: float) -> void:
	current_health -= amount
	if current_health <= 0:
		_destroy()

func _check_distance() -> void:
	if owner_player and is_instance_valid(owner_player):
		distance_to_owner = global_position.distance_to(owner_player.global_position)
		if distance_to_owner > max_distance:
			emit_signal("distance_critical")
		elif distance_to_owner > warning_distance:
			emit_signal("distance_warning")
	else:
		var dist = global_position.distance_to(origin_position)
		if dist > max_distance:
			emit_signal("distance_critical")
		elif dist > warning_distance:
			emit_signal("distance_warning")

func _on_scan_timer_timeout() -> void:
	# 扫描附近敌人 / Scan for nearby enemies
	var enemies = get_tree().get_nodes_in_group("Enemy")
	if enemies.size() == 0:
		enemies = get_tree().get_nodes_in_group("enemies")
	
	for enemy in enemies:
		if is_instance_valid(enemy):
			var dist = global_position.distance_to(enemy.global_position)
			if dist <= scan_radius:
				emit_signal("enemy_marked", enemy)

func _destroy() -> void:
	emit_signal("car_destroyed")
	queue_free()

func _create_visuals() -> void:
	# 车身 / Body (0.25 x 0.12 x 0.4)
	var body_mesh = BoxMesh.new()
	body_mesh.size = Vector3(0.25, 0.12, 0.4)
	var body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color.DARK_SLATE_GRAY
	
	var body_node = MeshInstance3D.new()
	body_node.mesh = body_mesh
	body_node.material_override = body_mat
	body_node.position.y = 0.1
	add_child(body_node)
	
	# 车轮 / Wheels
	var wheel_mesh = CylinderMesh.new()
	wheel_mesh.top_radius = 0.04
	wheel_mesh.bottom_radius = 0.04
	wheel_mesh.height = 0.03
	var wheel_mat = StandardMaterial3D.new()
	wheel_mat.albedo_color = Color.BLACK
	
	var wheel_positions = [
		Vector3(0.14, 0.04, 0.15),
		Vector3(-0.14, 0.04, 0.15),
		Vector3(0.14, 0.04, -0.15),
		Vector3(-0.14, 0.04, -0.15)
	]
	
	for pos in wheel_positions:
		var wheel_node = MeshInstance3D.new()
		wheel_node.mesh = wheel_mesh
		wheel_node.material_override = wheel_mat
		wheel_node.position = pos
		wheel_node.rotation.z = PI/2
		add_child(wheel_node)
	
	# 天线 / Antenna
	var antenna_mesh = CylinderMesh.new()
	antenna_mesh.top_radius = 0.005
	antenna_mesh.bottom_radius = 0.005
	antenna_mesh.height = 0.2
	var antenna_node = MeshInstance3D.new()
	antenna_node.mesh = antenna_mesh
	antenna_node.position = Vector3(0.1, 0.26, 0.15)
	add_child(antenna_node)
	
	# 蓝色 LED 灯 / Blue LED light
	var omni_light = OmniLight3D.new()
	omni_light.light_color = Color.BLUE
	omni_light.light_energy = 1.0
	omni_light.omni_range = 1.0
	omni_light.position = Vector3(0, 0.18, -0.15)
	add_child(omni_light)

func _create_camera_system() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 0.25, 0)
	add_child(camera_pivot)
	
	camera = Camera3D.new()
	# 第三人称后方上方位置 / 3rd-person position
	camera.position = Vector3(0.0, 0.45, 1.2)
	camera.fov = 75.0
	camera_pivot.add_child(camera)
	
	# 绿色滤镜效果 / Green tint effect
	var env = Environment.new()
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.8
	env.adjustment_color_correction = GradientTexture1D.new()
	env.adjustment_color_correction.gradient = Gradient.new()
	env.adjustment_color_correction.gradient.set_color(1, Color(0.2, 1.0, 0.2))
	
	camera.environment = env

func _create_collision() -> void:
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(0.3, 0.2, 0.5)
	col.shape = shape
	col.position.y = 0.1
	add_child(col)
