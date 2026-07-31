# ==========================================
# 赛博黑客矩阵 深渊虚空试炼关卡 (Matrix Abyss Void Arena)
# ==========================================
@tool
extends Node3D

var spawner_timer: float = 0.0
const SPAWN_INTERVAL: float = 6.0
var max_enemies: int = 24
var is_power_restored: bool = false
var npc_name: String = "矩阵核心数据节点"

var world_env: WorldEnvironment
var env_res: Environment
var ambient_lights: Array[OmniLight3D] = []
var ceiling_lights: Array[OmniLight3D] = []
var terminal_node: Area3D = null

func _ready():
	add_to_group("matrix_abyss_map")
	_setup_environment()
	
	if not Engine.is_editor_hint():
		if not has_node("MatrixArchitecture"):
			_build_matrix_architecture()
		else:
			_collect_existing_lights_and_nodes()
		_spawn_player()
		
		var console = get_tree().current_scene.get_node_or_null("DevConsoleUI")
		if console and console.has_method("add_log"):
			console.add_log("[color=#00ffaa][MATRIX ABYSS] 赛博矩阵深渊关卡已加载！浮空平台悬浮于无底虚空，掉落会自动引发量子传送！按 [X] 手电筒破暗，靠近中央黑客节点 [E] 解除矩阵锁定！[/color]")
	else:
		if not has_node("MatrixArchitecture"):
			_build_matrix_architecture()

func _setup_environment():
	var env_node = get_node_or_null("WorldEnvironment")
	if env_node and env_node is WorldEnvironment:
		world_env = env_node
		env_res = world_env.environment
	else:
		world_env = WorldEnvironment.new()
		world_env.name = "WorldEnvironment"
		env_res = Environment.new()
		world_env.environment = env_res
		add_child(world_env)
	
	env_res.background_mode = Environment.BG_COLOR
	env_res.background_color = Color(0.0, 0.02, 0.04) # 深邃矩阵夜色
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color(0.02, 0.08, 0.12)
	env_res.ambient_light_energy = 0.25
	
	env_res.ssao_enabled = true
	env_res.ssao_radius = 2.2
	env_res.ssao_intensity = 3.6
	
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 1.0
	
	env_res.fog_enabled = true
	env_res.fog_light_color = Color(0.01, 0.05, 0.08)
	env_res.fog_density = 0.02

func _build_matrix_architecture():
	var root_arch = Node3D.new()
	root_arch.name = "MatrixArchitecture"
	add_child(root_arch)
	
	var floor_mat = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.06, 0.09, 0.12)
	floor_mat.roughness = 0.2
	floor_mat.metallic = 0.9

	var wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.08, 0.11, 0.15)
	wall_mat.roughness = 0.35
	wall_mat.metallic = 0.8

	var cyan_glow = StandardMaterial3D.new()
	cyan_glow.albedo_color = Color(0.1, 0.9, 1.0)
	cyan_glow.emission_enabled = true
	cyan_glow.emission = Color(0.1, 0.95, 1.0)
	cyan_glow.emission_energy_multiplier = 4.0

	var green_glow = StandardMaterial3D.new()
	green_glow.albedo_color = Color(0.2, 1.0, 0.4)
	green_glow.emission_enabled = true
	green_glow.emission = Color(0.15, 0.95, 0.3)
	green_glow.emission_energy_multiplier = 3.5

	# ==========================================
	# 矩阵深渊悬浮平台阵列 (Floating Platform Matrix Network)
	# ==========================================
	var geom_group = Node3D.new()
	geom_group.name = "ModularGeometry"
	root_arch.add_child(geom_group)

	# 1. 登录起点 Platform [0, 0, -40]
	_create_slab(geom_group, Vector3(0, 0, -40), Vector3(14, 0.5, 14), floor_mat)
	_create_glow_rim(geom_group, Vector3(0, 0.3, -40), Vector3(14.2, 0.1, 14.2), cyan_glow)

	# 2. 中央反应堆矩阵主大厅 [0, 0, 0]
	_create_slab(geom_group, Vector3(0, 0, 0), Vector3(26, 0.5, 26), floor_mat)
	_create_glow_rim(geom_group, Vector3(0, 0.3, 0), Vector3(26.2, 0.1, 26.2), cyan_glow)

	# 3. 四角高空卫星浮岛 (NorthWest, NorthEast, SouthWest, SouthEast)
	_create_slab(geom_group, Vector3(-32, 4.0, -32), Vector3(16, 0.5, 16), floor_mat)
	_create_glow_rim(geom_group, Vector3(-32, 4.3, -32), Vector3(16.2, 0.1, 16.2), green_glow)

	_create_slab(geom_group, Vector3(32, 4.0, -32), Vector3(16, 0.5, 16), floor_mat)
	_create_glow_rim(geom_group, Vector3(32, 4.3, -32), Vector3(16.2, 0.1, 16.2), green_glow)

	_create_slab(geom_group, Vector3(-32, -4.0, 32), Vector3(16, 0.5, 16), floor_mat)
	_create_glow_rim(geom_group, Vector3(-32, -3.7, 32), Vector3(16.2, 0.1, 16.2), cyan_glow)

	_create_slab(geom_group, Vector3(32, -4.0, 32), Vector3(16, 0.5, 16), floor_mat)
	_create_glow_rim(geom_group, Vector3(32, -3.7, 32), Vector3(16.2, 0.1, 16.2), cyan_glow)

	# 4. 连接浮岛的穿梭桥梁 (Connecting Catwalks)
	_create_slab(geom_group, Vector3(0, 0, -20), Vector3(6, 0.4, 26), floor_mat)
	_create_slab(geom_group, Vector3(-16, 2.0, -16), Vector3(18, 0.4, 6), floor_mat)
	_create_slab(geom_group, Vector3(16, 2.0, -16), Vector3(18, 0.4, 6), floor_mat)
	_create_slab(geom_group, Vector3(-16, -2.0, 16), Vector3(18, 0.4, 6), floor_mat)
	_create_slab(geom_group, Vector3(16, -2.0, 16), Vector3(18, 0.4, 6), floor_mat)

	# 5. 连接高低浮岛的斜坡梯道
	_create_ramp(geom_group, Vector3(-16, 2.0, -16), Vector3(6, 4.0, 12), floor_mat, 45)
	_create_ramp(geom_group, Vector3(16, 2.0, -16), Vector3(6, 4.0, 12), floor_mat, -45)

	# 6. 中央黑客控制台 Area3D
	_setup_terminal_in_tree(root_arch)
	_setup_lights_in_tree(root_arch)

func _create_slab(parent: Node3D, pos: Vector3, size: Vector3, mat: Material):
	var body = StaticBody3D.new()
	body.position = pos
	
	var mesh_inst = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	
	var col = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = size
	col.shape = box_shape
	body.add_child(col)
	
	parent.add_child(body)

func _create_glow_rim(parent: Node3D, pos: Vector3, size: Vector3, mat: Material):
	var mesh_inst = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	parent.add_child(mesh_inst)

func _create_ramp(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot_y: float):
	var body = StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = rot_y
	
	var poly = CSGPolygon3D.new()
	poly.polygon = PackedVector2Array([Vector2(0, 0), Vector2(size.z, 0), Vector2(size.z, size.y)])
	poly.depth = size.x
	poly.material = mat
	poly.position = Vector3(-size.x / 2.0, -size.y / 2.0, -size.z / 2.0)
	poly.use_collision = true
	body.add_child(poly)
	
	parent.add_child(body)

func _setup_lights_in_tree(root: Node3D):
	var lights_group = Node3D.new()
	lights_group.name = "LightsGroup"
	root.add_child(lights_group)
	
	ambient_lights.clear()
	ceiling_lights.clear()

	var sconce_positions = [
		Vector3(0, 2.5, -40), Vector3(0, 2.5, 0),
		Vector3(-32, 6.5, -32), Vector3(32, 6.5, -32),
		Vector3(-32, -1.5, 32), Vector3(32, -1.5, 32)
	]
	for pos in sconce_positions:
		var light = OmniLight3D.new()
		light.name = "SconceLight"
		light.position = pos
		light.light_color = Color(0.1, 0.9, 1.0) # 赛博青光
		light.light_energy = 3.0
		light.omni_range = 14.0
		light.shadow_enabled = true
		lights_group.add_child(light)
		ambient_lights.append(light)

	var ceiling_positions = [
		Vector3(0, 6.0, -40), Vector3(0, 8.0, 0),
		Vector3(-32, 10.0, -32), Vector3(32, 10.0, -32),
		Vector3(-32, 2.0, 32), Vector3(32, 2.0, 32)
	]
	for pos in ceiling_positions:
		var light = OmniLight3D.new()
		light.name = "CeilingFloodlight"
		light.position = pos
		light.light_color = Color(0.85, 0.95, 1.0)
		light.light_energy = 0.0
		light.omni_range = 18.0
		light.shadow_enabled = true
		lights_group.add_child(light)
		ceiling_lights.append(light)

func _setup_terminal_in_tree(root: Node3D):
	terminal_node = Area3D.new()
	terminal_node.name = "MasterPowerTerminal"
	terminal_node.position = Vector3(0, 1.0, 0)
	
	var col = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(3.5, 3.5, 3.5)
	col.shape = box_shape
	terminal_node.add_child(col)
	
	var console_mesh = MeshInstance3D.new()
	var c_box = BoxMesh.new()
	c_box.size = Vector3(1.8, 1.3, 1.0)
	console_mesh.mesh = c_box
	
	var c_mat = StandardMaterial3D.new()
	c_mat.albedo_color = Color(0.08, 0.15, 0.22)
	c_mat.metallic = 0.95
	c_mat.roughness = 0.15
	console_mesh.material_override = c_mat
	terminal_node.add_child(console_mesh)
	
	var screen_mesh = MeshInstance3D.new()
	var s_quad = QuadMesh.new()
	s_quad.size = Vector2(1.3, 0.75)
	screen_mesh.mesh = s_quad
	screen_mesh.position = Vector3(0, 0.38, -0.51)
	
	var s_mat = StandardMaterial3D.new()
	s_mat.albedo_color = Color(0.1, 0.9, 1.0)
	s_mat.emission_enabled = true
	s_mat.emission = Color(0.1, 0.95, 1.0)
	s_mat.emission_energy_multiplier = 4.0
	screen_mesh.material_override = s_mat
	terminal_node.add_child(screen_mesh)
	
	terminal_node.connect("body_entered", _on_terminal_body_entered)
	terminal_node.connect("body_exited", _on_terminal_body_exited)
	
	root.add_child(terminal_node)

func _collect_existing_lights_and_nodes():
	ambient_lights.clear()
	ceiling_lights.clear()
	
	var root_arch = get_node_or_null("MatrixArchitecture")
	if not root_arch:
		return
		
	var lights_grp = root_arch.get_node_or_null("LightsGroup")
	if lights_grp:
		for child in lights_grp.get_children():
			if child is OmniLight3D:
				if child.name.begins_with("SconceLight"):
					ambient_lights.append(child)
				elif child.name.begins_with("CeilingFloodlight"):
					ceiling_lights.append(child)
					
	var term = root_arch.get_node_or_null("MasterPowerTerminal")
	if term and term is Area3D:
		terminal_node = term
		if not terminal_node.is_connected("body_entered", _on_terminal_body_entered):
			terminal_node.connect("body_entered", _on_terminal_body_entered)
		if not terminal_node.is_connected("body_exited", _on_terminal_body_exited):
			terminal_node.connect("body_exited", _on_terminal_body_exited)

func _on_terminal_body_entered(body):
	if body.name == "Player" and not is_power_restored:
		if body.has_method("set_interactable_npc"):
			body.set_interactable_npc(self)
		if body.has_method("show_status_indicator"):
			body.show_status_indicator("⚡ 靠近矩阵黑客核心！[按 E 解除矩阵锁定]", Color(0.2, 0.95, 1.0))

func _on_terminal_body_exited(body):
	if body.name == "Player":
		if body.has_method("set_interactable_npc"):
			body.set_interactable_npc(null)

func interact(_player_node = null):
	trigger_dialogue()

func trigger_dialogue():
	if is_power_restored:
		return
		
	is_power_restored = true
	
	var player = get_tree().get_first_node_in_group("Player")
	if player:
		player.play_sound("zap1", 1.2, 1.5, 4.0)
		player.play_sound("metalLatch", 0.9, 1.1, 2.0)
		if player.has_method("show_status_indicator"):
			player.show_status_indicator("⚡ 矩阵数据锁定解除！全场浮空岛亮起青色霓虹，敌军停止刷新！", Color(0.2, 0.95, 0.4))
			
	for cl in ceiling_lights:
		var tween = create_tween()
		tween.tween_property(cl, "light_energy", 6.0, 1.2).set_trans(Tween.TRANS_QUAD)
		
	if env_res:
		var env_tween = create_tween()
		env_tween.tween_property(env_res, "ambient_light_energy", 1.5, 1.5)
		env_tween.parallel().tween_property(env_res, "fog_density", 0.003, 1.5)

	_trigger_power_on_flash()

func _trigger_power_on_flash():
	var flash = ColorRect.new()
	flash.color = Color(0.1, 0.95, 1.0, 0.75)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var main = get_tree().current_scene
	if main:
		var ui = main.get_node_or_null("UI")
		if ui:
			ui.add_child(flash)
			var t = create_tween()
			t.tween_property(flash, "color:a", 0.0, 0.65)
			t.tween_callback(flash.queue_free)

func _spawn_player():
	var player_scene = load("res://player/player.tscn")
	if player_scene:
		var player = player_scene.instantiate()
		player.name = "Player"
		player.position = Vector3(0.0, 0.8, -40.0)
		add_child(player)

func _process(delta: float):
	if Engine.is_editor_hint():
		return
		
	# 🌀 矩阵掉落虚空量子传送机制 Matrix Void Out-Of-Bounds Teleport!
	_check_player_void_fall()
		
	if is_power_restored:
		return
		
	spawner_timer += delta
	if spawner_timer >= SPAWN_INTERVAL:
		spawner_timer = 0.0
		_spawn_enemy_wave()

func _check_player_void_fall():
	var player = get_tree().get_first_node_in_group("Player")
	if player and is_instance_valid(player):
		if player.global_position.y < -15.0:
			player.global_position = Vector3(0.0, 1.5, -40.0)
			player.velocity = Vector3.ZERO
			player.play_sound("zap1", 1.2, 1.6, 5.0)
			if player.has_method("show_status_indicator"):
				player.show_status_indicator("🌀 矩阵量子纠缠：掉落深渊虚空！已重定向传送至安全平台！", Color(0.2, 0.95, 1.0))
			_trigger_teleport_flash()

func _trigger_teleport_flash():
	var flash = ColorRect.new()
	flash.color = Color(0.1, 0.95, 1.0, 0.6)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var main = get_tree().current_scene
	if main:
		var ui = main.get_node_or_null("UI")
		if ui:
			ui.add_child(flash)
			var t = create_tween()
			t.tween_property(flash, "color:a", 0.0, 0.4)
			t.tween_callback(flash.queue_free)

func _spawn_enemy_wave():
	var current_enemies = get_tree().get_nodes_in_group("Enemy").size()
	if current_enemies >= max_enemies:
		return
		
	var spawn_points = [
		Vector3(-32, 4.8, -32),
		Vector3(32, 4.8, -32),
		Vector3(-32, -3.2, 32),
		Vector3(32, -3.2, 32)
	]
	
	var sp_pos = spawn_points[randi() % spawn_points.size()]
	var enemy_types = [
		"res://enemy/enemy_melee.tscn",
		"res://enemy/enemy_ranged.tscn",
		"res://enemy/enemy_sniper.tscn"
	]
	var selected_type = enemy_types[randi() % enemy_types.size()]
	var e_scene = load(selected_type)
	if e_scene:
		var enemy = e_scene.instantiate()
		enemy.position = sp_pos
		add_child(enemy)
		_spawn_teleport_flash(sp_pos)

func _spawn_teleport_flash(pos: Vector3):
	var light = OmniLight3D.new()
	light.position = pos + Vector3(0, 1.0, 0)
	light.light_color = Color(0.85, 0.15, 1.0)
	light.light_energy = 6.0
	light.omni_range = 9.0
	add_child(light)
	
	var tween = create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.5)
	tween.tween_callback(light.queue_free)
