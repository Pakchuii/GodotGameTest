# ==========================================
# 晴空山地高速赛道 Mountain Highway Circuit Map
# ==========================================
# 完整集成玩家 UI CanvasLayer 节点，并基于 SurfaceTool 动态构建 100% 丝滑无缝的环形曲面沥青公路！
@tool
extends Node3D

@onready var ui_canvas: CanvasLayer = $UI
@onready var score_label = $UI/ScoreLabel if has_node("UI/ScoreLabel") else null
@onready var hp_label = $UI/HPLabel if has_node("UI/HPLabel") else null
@onready var weapon_label = $UI/WeaponLabel if has_node("UI/WeaponLabel") else null
@onready var instruction_label = $UI/InstructionLabel if has_node("UI/InstructionLabel") else null
@onready var interact_label = $UI/InteractionLabel if has_node("UI/InteractionLabel") else null

var score: int = 0
var player_node: Node3D = null

func _ready() -> void:
	# 清理编辑器重复生成节点
	for child in get_children():
		if child.name in ["SunnySunLight", "WorldEnvironment", "SmoothRoadMesh", "TreesContainer", "StartArch"]:
			child.queue_free()

	_setup_sunny_environment()
	_build_smooth_highway_circuit()
	_build_trees_and_scenery()
	_build_start_finish_arch()
	
	if not Engine.is_editor_hint():
		_spawn_player_and_vehicles()

# ==========================================
# 1. 晴朗蓝天环境 Sunny Environment
# ==========================================

func _setup_sunny_environment():
	var sun = DirectionalLight3D.new()
	sun.name = "SunnySunLight"
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	sun.directional_shadow_blend_splits = true
	sun.rotation_degrees = Vector3(-45, 30, 0)
	add_child(sun)
	
	var env = Environment.new()
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.5, 0.9)
	sky_mat.sky_horizon_color = Color(0.65, 0.8, 0.95)
	sky_mat.ground_bottom_color = Color(0.2, 0.25, 0.2)
	sky_mat.ground_horizon_color = Color(0.6, 0.7, 0.8)
	
	var sky = Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.6, 0.75, 0.9)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.4
	env.ssao_power = 1.5
	env.ssr_enabled = true
	
	env.fog_enabled = true
	env.fog_light_color = Color(0.65, 0.8, 0.95)
	env.fog_density = 0.0012
	
	var world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

# ==========================================
# 2. 丝滑无缝曲面跑道 Smooth Curved Ribbon Road
# ==========================================

func _build_smooth_highway_circuit():
	# 大地形 Ground Base
	var grass_mesh = PlaneMesh.new()
	grass_mesh.size = Vector2(600, 600)
	var grass_mat = StandardMaterial3D.new()
	grass_mat.albedo_color = Color(0.2, 0.42, 0.18)
	grass_mat.roughness = 0.9
	
	var grass_node = MeshInstance3D.new()
	grass_node.mesh = grass_mesh
	grass_node.material_override = grass_mat
	grass_node.position.y = -0.05
	add_child(grass_node)
	
	var static_body = StaticBody3D.new()
	var ground_col = CollisionShape3D.new()
	var col_box = BoxShape3D.new()
	col_box.size = Vector3(600, 0.2, 600)
	ground_col.shape = col_box
	ground_col.position.y = -0.1
	static_body.add_child(ground_col)
	add_child(static_body)
	
	# 使用 SurfaceTool 动态构建 100% 丝滑无梯度的曲面跑道 Mesh
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	var road_mat = StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.12, 0.13, 0.15)
	road_mat.roughness = 0.55
	
	var SEGMENTS: int = 64
	var RX: float = 105.0  # 椭圆长轴
	var RZ: float = 65.0   # 椭圆短轴
	var WIDTH: float = 12.0 # 赛道宽度
	
	var centers: Array = []
	var normals: Array = []
	
	for i in range(SEGMENTS + 1):
		var angle = (float(i) / float(SEGMENTS)) * TAU
		var cx = cos(angle) * RX
		var cz = sin(angle) * RZ
		var center = Vector3(cx, 0.05, cz)
		
		# 法向量（垂直于切线朝外）
		var n = Vector3(cos(angle) * RZ, 0.0, sin(angle) * RX).normalized()
		centers.append(center)
		normals.append(n)
		
	# 生成丝滑网格
	for i in range(SEGMENTS):
		var c1 = centers[i]
		var n1 = normals[i]
		var c2 = centers[i+1]
		var n2 = normals[i+1]
		
		var p1_l = c1 - n1 * (WIDTH * 0.5)
		var p1_r = c1 + n1 * (WIDTH * 0.5)
		var p2_l = c2 - n2 * (WIDTH * 0.5)
		var p2_r = c2 + n2 * (WIDTH * 0.5)
		
		# 三角形 1
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, 0))
		st.add_vertex(p1_l)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1, 0))
		st.add_vertex(p1_r)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, 1))
		st.add_vertex(p2_l)
		
		# 三角形 2
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1, 0))
		st.add_vertex(p1_r)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1, 1))
		st.add_vertex(p2_r)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, 1))
		st.add_vertex(p2_l)

	var road_array_mesh = st.commit()
	var road_mesh_inst = MeshInstance3D.new()
	road_mesh_inst.name = "SmoothRoadMesh"
	road_mesh_inst.mesh = road_array_mesh
	road_mesh_inst.material_override = road_mat
	add_child(road_mesh_inst)
	
	# 外侧丝滑护栏 Guardrails
	var rail_mat = StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.75, 0.78, 0.82)
	rail_mat.metallic = 0.85
	
	var st_rail = SurfaceTool.new()
	st_rail.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	for i in range(SEGMENTS):
		var c1 = centers[i]
		var n1 = normals[i]
		var c2 = centers[i+1]
		var n2 = normals[i+1]
		
		var r1_b = c1 + n1 * (WIDTH * 0.5 + 0.1)
		var r1_t = r1_b + Vector3(0, 0.7, 0)
		var r2_b = c2 + n2 * (WIDTH * 0.5 + 0.1)
		var r2_t = r2_b + Vector3(0, 0.7, 0)
		
		var norm_out = (n1 + n2).normalized()
		
		st_rail.set_normal(norm_out)
		st_rail.add_vertex(r1_b)
		st_rail.set_normal(norm_out)
		st_rail.add_vertex(r1_t)
		st_rail.set_normal(norm_out)
		st_rail.add_vertex(r2_b)
		
		st_rail.set_normal(norm_out)
		st_rail.add_vertex(r1_t)
		st_rail.set_normal(norm_out)
		st_rail.add_vertex(r2_t)
		st_rail.set_normal(norm_out)
		st_rail.add_vertex(r2_b)
		
	var rail_mesh = st_rail.commit()
	var rail_inst = MeshInstance3D.new()
	rail_inst.mesh = rail_mesh
	rail_inst.material_override = rail_mat
	add_child(rail_inst)

	# 护栏物理碰撞体 Guardrail Physics Triggers
	for i in range(0, SEGMENTS, 2):
		var c = centers[i]
		var n = normals[i]
		var rail_pos = c + n * (WIDTH * 0.5 + 0.2) + Vector3(0, 0.5, 0)
		
		var body = StaticBody3D.new()
		var col = CollisionShape3D.new()
		var box = BoxShape3D.new()
		box.size = Vector3(1.0, 1.4, 8.0)
		col.shape = box
		body.position = rail_pos
		body.look_at(rail_pos + Vector3(-n.z, 0, n.x), Vector3.UP)
		body.add_child(col)
		add_child(body)

# ==========================================
# 3. 绿树与景观 Trees & Scenery
# ==========================================

func _build_trees_and_scenery():
	var trees_node = Node3D.new()
	trees_node.name = "TreesContainer"
	add_child(trees_node)
	
	var num_trees = 80
	var RX: float = 105.0
	var RZ: float = 65.0
	
	var trunk_mesh = CylinderMesh.new()
	trunk_mesh.top_radius = 0.25
	trunk_mesh.bottom_radius = 0.4
	trunk_mesh.height = 3.0
	var trunk_mat = StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.35, 0.22, 0.12)
	
	var foliage_mesh = CylinderMesh.new()
	foliage_mesh.top_radius = 0.0
	foliage_mesh.bottom_radius = 2.4
	foliage_mesh.height = 5.8
	var foliage_mat = StandardMaterial3D.new()
	foliage_mat.albedo_color = Color(0.12, 0.48, 0.22)
	foliage_mat.roughness = 0.8
	
	for i in range(num_trees):
		var angle = (float(i) / float(num_trees)) * TAU
		var side = 1.0 if (i % 2 == 0) else -1.0
		var offset_dist = 10.0 + (i % 5) * 3.0
		
		var tree_x = cos(angle) * (RX + side * offset_dist)
		var tree_z = sin(angle) * (RZ + side * offset_dist)
		
		var tree_root = Node3D.new()
		tree_root.position = Vector3(tree_x, 0.0, tree_z)
		
		var trunk = MeshInstance3D.new()
		trunk.mesh = trunk_mesh
		trunk.material_override = trunk_mat
		trunk.position.y = 1.5
		tree_root.add_child(trunk)
		
		var foliage = MeshInstance3D.new()
		foliage.mesh = foliage_mesh
		foliage.material_override = foliage_mat
		foliage.position.y = 4.4
		tree_root.add_child(foliage)
		
		trees_node.add_child(tree_root)

# ==========================================
# 4. 起点拱门 Start Arch
# ==========================================

func _build_start_finish_arch():
	var arch_root = Node3D.new()
	arch_root.name = "StartArch"
	arch_root.position = Vector3(105.0, 0.0, 0.0)
	
	var pillar_mat = StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.12, 0.15, 0.22)
	pillar_mat.metallic = 0.9
	
	var p1 = MeshInstance3D.new()
	var p_mesh = BoxMesh.new()
	p_mesh.size = Vector3(1.0, 7.0, 1.0)
	p1.mesh = p_mesh
	p1.material_override = pillar_mat
	p1.position = Vector3(0.0, 3.5, -7.5)
	arch_root.add_child(p1)
	
	var p2 = MeshInstance3D.new()
	p2.mesh = p_mesh
	p2.material_override = pillar_mat
	p2.position = Vector3(0.0, 3.5, 7.5)
	arch_root.add_child(p2)
	
	var top = MeshInstance3D.new()
	var t_mesh = BoxMesh.new()
	t_mesh.size = Vector3(1.0, 1.0, 16.0)
	top.mesh = t_mesh
	top.material_override = pillar_mat
	top.position = Vector3(0.0, 6.8, 0.0)
	arch_root.add_child(top)
	
	var banner_mat = StandardMaterial3D.new()
	banner_mat.albedo_color = Color(0.2, 0.9, 1.0)
	banner_mat.emission_enabled = true
	banner_mat.emission = Color(0.2, 0.9, 1.0)
	banner_mat.emission_energy_multiplier = 2.0
	
	var banner = MeshInstance3D.new()
	var b_mesh = BoxMesh.new()
	b_mesh.size = Vector3(0.2, 1.5, 12.0)
	banner.mesh = b_mesh
	banner.material_override = banner_mat
	banner.position = Vector3(0.0, 5.5, 0.0)
	arch_root.add_child(banner)
	
	add_child(arch_root)

# ==========================================
# 5. 完整 UI CanvasLayer 节点构建 (修复 UI 丢失)
# ==========================================

# ==========================================
# 5. 完整 UI CanvasLayer 节点构建 (准心 / 狙击镜 / 交互提示居中)
# ==========================================

func _build_full_ui_canvas():
	var ui = CanvasLayer.new()
	ui.name = "UI"
	add_child(ui)
	
	# 🎯 屏幕正中心 Crosshair 准心
	var crosshair = Control.new()
	crosshair.name = "Crosshair"
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.anchor_left = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_bottom = 0.5
	
	var dot = ColorRect.new()
	dot.custom_minimum_size = Vector2(4, 4)
	dot.position = Vector2(-2, -2)
	dot.color = Color(0.2, 0.95, 1.0, 0.9)
	crosshair.add_child(dot)
	ui.add_child(crosshair)
	
	# 🔍 狙击枪开镜 SniperScope Overlay
	var ScopeScript = load("res://main/sniper_scope.gd")
	if ScopeScript:
		var scope = Control.new()
		scope.name = "SniperScope"
		scope.set_script(ScopeScript)
		scope.set_anchors_preset(Control.PRESET_FULL_RECT)
		scope.visible = false
		ui.add_child(scope)
	
	# 💬 屏幕底部正中间 交互提示 InteractionLabel
	var il = Label.new()
	il.name = "InteractionLabel"
	il.text = ""
	il.add_theme_font_size_override("font_size", 18)
	il.add_theme_color_override("font_color", Color(0.2, 0.95, 1.0))
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	il.anchors_preset = Control.PRESET_CENTER_BOTTOM
	il.anchor_left = 0.0
	il.anchor_right = 1.0
	il.anchor_top = 0.82
	il.anchor_bottom = 0.88
	il.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ui.add_child(il)
	interact_label = il
	
	# ScoreLabel
	var sl = Label.new()
	sl.name = "ScoreLabel"
	sl.text = "TACTICAL SCORE: 0"
	sl.add_theme_font_size_override("font_size", 20)
	sl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	sl.position = Vector2(20, 20)
	ui.add_child(sl)
	score_label = sl
	
	# Top Banner Hint
	var top_hint = Label.new()
	top_hint.text = "🏎️ 晴空山地高速赛道 | 按 [U] 键切换地图 | 靠近战车按 [E] 驾驶"
	top_hint.add_theme_font_size_override("font_size", 15)
	top_hint.add_theme_color_override("font_color", Color(0.2, 0.95, 1.0))
	top_hint.position = Vector2(20, 50)
	ui.add_child(top_hint)

func toggle_sniper_scope(show: bool):
	var scope = get_node_or_null("UI/SniperScope")
	var crosshair = get_node_or_null("UI/Crosshair")
	if scope:
		scope.visible = show
		if scope.has_method("queue_redraw"):
			scope.queue_redraw()
	if crosshair:
		crosshair.visible = not show

func _spawn_player_and_vehicles():
	var player_scene = load("res://player/player.tscn")
	if player_scene:
		player_node = player_scene.instantiate()
		player_node.position = Vector3(103.0, 0.5, -3.0)
		add_child(player_node)
		
	var CarScript = load("res://vehicle/drivable_car.gd")
	if CarScript:
		var car1 = CharacterBody3D.new()
		car1.set_script(CarScript)
		car1.position = Vector3(103.0, 0.3, 2.0)
		add_child(car1)
		
		var car2 = CharacterBody3D.new()
		car2.set_script(CarScript)
		car2.position = Vector3(103.0, 0.3, -6.0)
		add_child(car2)

func update_ui():
	if score_label:
		score_label.text = "TACTICAL SCORE: " + str(score)

func update_hp(_amount: int):
	pass

func update_interaction_prompt(prompt_text: String, is_visible: bool):
	if interact_label:
		interact_label.text = prompt_text
		interact_label.visible = is_visible

func update_interaction_progress(_progress: float):
	pass

func add_score(amount: int):
	score += amount
	update_ui()
