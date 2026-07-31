# ==========================================
# 战术无人机 Tactical Reconnaissance Drone
# ==========================================
# 可操控的飞行侦察无人机，用于探测敌人位置
# A controllable flying recon drone for scouting enemy positions
extends CharacterBody3D

signal drone_destroyed
signal distance_warning(distance: float)
signal distance_critical(distance: float)

# 操控状态 Control State
var is_being_controlled: bool = false
var owner_player: Node3D = null
var distance_to_owner: float = 0.0

# 飞行参数 Flight Parameters
const FLY_SPEED: float = 8.0
const MOUSE_SENS: float = 0.002
const MAX_PITCH: float = 60.0

# 生命值 Health
var health: float = 30.0
var max_health: float = 30.0

# 探测参数 Detection Parameters
const SCAN_RADIUS: float = 15.0
const SCAN_INTERVAL: float = 0.5
const MARK_DURATION: float = 8.0
var scan_timer: float = 0.0
var active_markers: Array = []

# 距离参数 Distance Parameters
const WARNING_DIST: float = 22.0
const MAX_DIST: float = 30.0

# 内部节点引用 Internal Node References
var camera_pivot: Node3D = null
var drone_camera: Camera3D = null
var body_mesh: MeshInstance3D = null
var led_light: OmniLight3D = null
var hover_time: float = 0.0

func _ready():
	# 设置碰撞 Setup collision
	collision_layer = 1
	collision_mask = 1
	
	# 创建碰撞体 Create collision shape
	var col_shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(0.35, 0.12, 0.35)
	col_shape.shape = box_shape
	add_child(col_shape)
	
	# 构建外观 Build procedural visual
	_build_visual()
	
	# 创建第三人称摄像机系统 Create 3rd-person camera system
	camera_pivot = Node3D.new()
	camera_pivot.name = "DroneCamPivot"
	camera_pivot.position = Vector3(0, 0.2, 0)
	add_child(camera_pivot)
	
	drone_camera = Camera3D.new()
	drone_camera.name = "DroneCamera"
	drone_camera.fov = 75.0
	drone_camera.position = Vector3(0.0, 0.45, 1.4)  # 第三人称后方上方位置
	drone_camera.current = false
	camera_pivot.add_child(drone_camera)
	
	# 添加到可被攻击的组 Add to targetable group
	add_to_group("PlayerDevice")

func _build_visual():
	# 主机身 Main body - flat dark gray box
	body_mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.3, 0.1, 0.3)
	body_mesh.mesh = box
	var body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.25, 0.25, 0.28)
	body_mat.metallic = 0.6
	body_mesh.material_override = body_mat
	add_child(body_mesh)
	
	# 四个旋翼球 4 rotor spheres at corners
	var rotor_positions = [
		Vector3(0.15, 0.06, 0.15),
		Vector3(-0.15, 0.06, 0.15),
		Vector3(0.15, 0.06, -0.15),
		Vector3(-0.15, 0.06, -0.15),
	]
	var rotor_mat = StandardMaterial3D.new()
	rotor_mat.albedo_color = Color(0.9, 0.15, 0.15)
	rotor_mat.emission_enabled = true
	rotor_mat.emission = Color(0.9, 0.15, 0.15)
	rotor_mat.emission_energy_multiplier = 0.5
	
	for pos in rotor_positions:
		var rotor = MeshInstance3D.new()
		var sph = SphereMesh.new()
		sph.radius = 0.05
		sph.height = 0.1
		rotor.mesh = sph
		rotor.material_override = rotor_mat
		rotor.position = pos
		add_child(rotor)
	
	# 绿色LED指示灯 Green LED indicator
	led_light = OmniLight3D.new()
	led_light.light_color = Color(0.1, 1.0, 0.3)
	led_light.light_energy = 0.8
	led_light.omni_range = 2.0
	led_light.position = Vector3(0, 0.08, 0.12)
	add_child(led_light)

func setup(player: Node3D):
	owner_player = player

func start_control():
	is_being_controlled = true
	if drone_camera:
		drone_camera.current = true
	# 绿色滤镜效果 Green tint effect via environment
	var env = Environment.new()
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.7
	drone_camera.environment = env

func stop_control():
	is_being_controlled = false
	if drone_camera:
		drone_camera.current = false
		drone_camera.environment = null

func _handle_mouse_look(relative: Vector2):
	rotate_y(-relative.x * MOUSE_SENS)
	if camera_pivot:
		camera_pivot.rotate_x(-relative.y * MOUSE_SENS)
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-MAX_PITCH), deg_to_rad(MAX_PITCH))

func _unhandled_input(event):
	if not is_being_controlled:
		return
	
	# 鼠标视角 Mouse look
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_handle_mouse_look(event.relative)

func _physics_process(delta):
	# 悬浮动画 Hover animation (subtle sine bob)
	hover_time += delta
	if body_mesh:
		body_mesh.position.y = sin(hover_time * 3.0) * 0.015
	
	if not is_being_controlled:
		# 无人控制时悬停 Hover in place when not controlled
		velocity = Vector3.ZERO
		move_and_slide()
		_update_distance()
		return
	
	# 飞行控制 Flight controls
	var input_dir = Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		input_dir.z -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_dir.z += 1.0
	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1.0
	if Input.is_key_pressed(KEY_SPACE):
		input_dir.y += 1.0
	if Input.is_key_pressed(KEY_CTRL):
		input_dir.y -= 1.0
	
	input_dir = input_dir.normalized()
	var move_dir = global_transform.basis * Vector3(input_dir.x, 0, input_dir.z) + Vector3(0, input_dir.y, 0)
	velocity = velocity.lerp(move_dir * FLY_SPEED, delta * 8.0)
	move_and_slide()
	
	# 距离检测 Distance tracking
	_update_distance()
	
	# 敌人扫描 Enemy scanning
	scan_timer += delta
	if scan_timer >= SCAN_INTERVAL:
		scan_timer = 0.0
		_scan_for_enemies()
	
	# 清理过期标记 Clean expired markers
	_cleanup_markers(delta)

func _update_distance():
	if owner_player and is_instance_valid(owner_player):
		distance_to_owner = global_position.distance_to(owner_player.global_position)
		
		if distance_to_owner > MAX_DIST:
			distance_critical.emit(distance_to_owner)
		elif distance_to_owner > WARNING_DIST:
			distance_warning.emit(distance_to_owner)

func _scan_for_enemies():
	var enemies = get_tree().get_nodes_in_group("Enemy")
	if enemies.size() == 0:
		enemies = get_tree().get_nodes_in_group("enemies")
	
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var dist = global_position.distance_to(enemy.global_position)
		if dist <= SCAN_RADIUS:
			_mark_enemy(enemy)

func _mark_enemy(enemy: Node3D):
	# 检查是否已标记 Check if already marked
	for marker_data in active_markers:
		if marker_data.enemy == enemy:
			marker_data.timer = MARK_DURATION  # 刷新标记时间 Refresh mark timer
			return
	
	# 创建标记视觉 Create marker visual - red diamond above enemy
	var marker = MeshInstance3D.new()
	var prism = PrismMesh.new()
	prism.size = Vector3(0.3, 0.4, 0.3)
	marker.mesh = prism
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.15, 0.15, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.1, 0.1)
	mat.emission_energy_multiplier = 1.5
	mat.no_depth_test = true
	marker.material_override = mat
	
	get_tree().current_scene.add_child(marker)
	
	active_markers.append({
		"enemy": enemy,
		"marker": marker,
		"timer": MARK_DURATION
	})

func _cleanup_markers(delta):
	var to_remove = []
	for i in range(active_markers.size()):
		var data = active_markers[i]
		data.timer -= delta
		
		if data.timer <= 0.0 or not is_instance_valid(data.enemy):
			if is_instance_valid(data.marker):
				data.marker.queue_free()
			to_remove.append(i)
		else:
			# 更新标记位置 Update marker position above enemy head
			if is_instance_valid(data.marker) and is_instance_valid(data.enemy):
				data.marker.global_position = data.enemy.global_position + Vector3(0, 2.5, 0)
				data.marker.rotate_y(delta * 2.0)
	
	to_remove.reverse()
	for idx in to_remove:
		active_markers.remove_at(idx)

func take_damage(amount, _zone = "body", _attacker = null):
	health -= amount
	
	# 受击闪红 Flash red on hit
	if body_mesh and body_mesh.material_override:
		var mat = body_mesh.material_override as StandardMaterial3D
		var original_color = mat.albedo_color
		mat.albedo_color = Color(1.0, 0.2, 0.2)
		var tween = create_tween()
		tween.tween_property(mat, "albedo_color", original_color, 0.2)
	
	if health <= 0.0:
		_destroy()

func _destroy():
	# 清理所有标记 Clean all markers
	for data in active_markers:
		if is_instance_valid(data.marker):
			data.marker.queue_free()
	active_markers.clear()
	
	# 爆炸特效 Explosion visual
	var explosion = MeshInstance3D.new()
	var sph = SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	explosion.mesh = sph
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.5, 0.1, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.4, 0.1)
	mat.emission_energy_multiplier = 3.0
	explosion.material_override = mat
	explosion.global_position = global_position
	get_tree().current_scene.add_child(explosion)
	
	var tween = get_tree().create_tween()
	tween.tween_property(explosion, "scale", Vector3.ONE * 2.5, 0.3)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(explosion.queue_free)
	
	drone_destroyed.emit()
	queue_free()
