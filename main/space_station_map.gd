# ==========================================
# 1:1 精确还原平面图设计的密闭箱庭战斗关卡
# Blueprint Faithful Replica — Enclosed Space Station Combat Arena
# ==========================================
# 平面图坐标系: 图左=西(-X), 图右=东(+X), 图上=北(-Z), 图下=南(+Z)
# 1 格 ≈ 2m，天花板高 5m，墙厚 0.4m
# ==========================================
@tool
extends Node3D

var spawner_timer: float = 0.0
const SPAWN_INTERVAL: float = 5.0
var max_enemies: int = 30
var is_power_restored: bool = false
var npc_name: String = "闯关房核心控制台"

var world_env: WorldEnvironment
var env_res: Environment
var ambient_lights: Array[OmniLight3D] = []
var ceiling_lights: Array[OmniLight3D] = []
var terminal_node: Area3D = null

# 墙壁厚度常量
const W: float = 0.4
const WALL_H: float = 5.0
const HALF_H: float = 2.5

func _ready():
	add_to_group("space_station_map")
	_setup_environment()
	
	if not Engine.is_editor_hint():
		if not has_node("StationArchitecture"):
			_build_blueprint_architecture()
		else:
			_collect_existing_lights_and_nodes()
		_spawn_player()
		
		var console = get_tree().current_scene.get_node_or_null("DevConsoleUI")
		if console and console.has_method("add_log"):
			console.add_log("[color=#33f0ff][BLUEPRINT MAP] 1:1 平面图密闭关卡已加载！从【出生点】出发，探索各房间走廊，前往西侧【闯关房】启动蓝色控制台通关！[/color]")
	else:
		if not has_node("StationArchitecture"):
			_build_blueprint_architecture()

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
	env_res.background_color = Color(0.005, 0.008, 0.012)
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color(0.04, 0.06, 0.10)
	env_res.ambient_light_energy = 0.18
	
	env_res.ssao_enabled = true
	env_res.ssao_radius = 2.0
	env_res.ssao_intensity = 3.5
	
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 1.0
	
	env_res.fog_enabled = true
	env_res.fog_light_color = Color(0.015, 0.03, 0.05)
	env_res.fog_density = 0.018

func _build_blueprint_architecture():
	var root_arch = Node3D.new()
	root_arch.name = "StationArchitecture"
	add_child(root_arch)
	
	# ==============================
	# 材质系统
	# ==============================
	# === 后室 (Backrooms) 风格材质 ===
	var wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.82, 0.75, 0.48)  # 发黄的壁纸
	wall_mat.roughness = 0.85
	wall_mat.metallic = 0.0
	
	var floor_mat = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.52, 0.42, 0.30)  # 粗糙的米色地毯
	floor_mat.roughness = 0.95
	floor_mat.metallic = 0.0

	var ceiling_mat = StandardMaterial3D.new()
	ceiling_mat.albedo_color = Color(0.88, 0.86, 0.78)  # 泛黄的天花板
	ceiling_mat.roughness = 0.9
	ceiling_mat.metallic = 0.0

	var door_mat = StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.85, 0.12, 0.08)
	door_mat.emission_enabled = true
	door_mat.emission = Color(0.7, 0.08, 0.04)
	door_mat.emission_energy_multiplier = 1.5

	var wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.48, 0.30, 0.16)
	wood_mat.roughness = 0.65

	var safe_mat = StandardMaterial3D.new()
	safe_mat.albedo_color = Color(0.12, 0.75, 0.28)
	safe_mat.emission_enabled = true
	safe_mat.emission = Color(0.08, 0.6, 0.18)
	safe_mat.emission_energy_multiplier = 1.8

	var pillar_mat = StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.65, 0.58, 0.40) # 暗黄色柱子
	pillar_mat.roughness = 0.8
	pillar_mat.metallic = 0.0

	var console_mat = StandardMaterial3D.new()
	console_mat.albedo_color = Color(0.08, 0.35, 0.90)
	console_mat.emission_enabled = true
	console_mat.emission = Color(0.1, 0.45, 1.0)
	console_mat.emission_energy_multiplier = 3.0

	var screen_mat = StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.2, 0.9, 1.0)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.2, 0.95, 1.0)
	screen_mat.emission_energy_multiplier = 4.0

	var corpse_red_mat = StandardMaterial3D.new()
	corpse_red_mat.albedo_color = Color(0.85, 0.15, 0.1)
	corpse_red_mat.emission_enabled = true
	corpse_red_mat.emission = Color(0.6, 0.05, 0.02)
	corpse_red_mat.emission_energy_multiplier = 1.0

	var corpse_yellow_mat = StandardMaterial3D.new()
	corpse_yellow_mat.albedo_color = Color(0.95, 0.8, 0.15)
	corpse_yellow_mat.emission_enabled = true
	corpse_yellow_mat.emission = Color(0.7, 0.6, 0.05)
	corpse_yellow_mat.emission_energy_multiplier = 1.0

	var geom = Node3D.new()
	geom.name = "ModularGeometry"
	root_arch.add_child(geom)

	# ==========================================================
	# 参照平面图，将整个场景视为 90m(X) × 80m(Z) 的封闭空间
	# 原点 [0,0,0] 对应出生点中心
	# 西端 X ≈ -44,  东端 X ≈ +46
	# 北端 Z ≈ -40,  南端 Z ≈ +40
	# ==========================================================

	# ==============================
	# 0. 地板 + 天花板 + 四面外墙 (完全密封)
	# ==============================
	# 地板：拆分为 4 块，在电梯井位置 (X:-36~-30, Z:4~14) 留出下行洞口
	# 北块: Z: -41 ~ 4
	_slab(geom, Vector3(0, -0.2, -18.5), Vector3(92, 0.4, 45), floor_mat)
	# 南块: Z: 14 ~ 41
	_slab(geom, Vector3(0, -0.2, 27.5), Vector3(92, 0.4, 27), floor_mat)
	# 西条: X: -46 ~ -36, Z: 4 ~ 14
	_slab(geom, Vector3(-41, -0.2, 9), Vector3(10, 0.4, 10), floor_mat)
	# 东条: X: -30 ~ 46, Z: 4 ~ 14
	_slab(geom, Vector3(8, -0.2, 9), Vector3(76, 0.4, 10), floor_mat)
	_slab(geom, Vector3(0, 5.2, 0), Vector3(92, 0.4, 82), ceiling_mat)  # 天花板
	_slab(geom, Vector3(-46, HALF_H, 0), Vector3(W, WALL_H, 82), wall_mat)  # 西外墙
	_slab(geom, Vector3(46, HALF_H, 0), Vector3(W, WALL_H, 82), wall_mat)   # 东外墙
	_slab(geom, Vector3(0, HALF_H, -41), Vector3(92, WALL_H, W), wall_mat)  # 北外墙
	_slab(geom, Vector3(0, HALF_H, 41), Vector3(92, WALL_H, W), wall_mat)   # 南外墙

	# ==========================================================
	# 1. 【出生点】中央大房间 (约 X:-8~8, Z:-8~8 = 16×16m)
	#    有北/西/东/南四个出口
	# ==========================================================
	# 出生点北墙 (左段 + 右段，中间留 3m 门洞)
	_slab(geom, Vector3(-5.5, HALF_H, -8), Vector3(5, WALL_H, W), wall_mat)
	_slab(geom, Vector3(5.5, HALF_H, -8), Vector3(5, WALL_H, W), wall_mat)
	_door(geom, Vector3(0, 3.6, -8), door_mat)
	# 出生点南墙 (左段 + 右段，中间留门洞)
	_slab(geom, Vector3(-5.5, HALF_H, 8), Vector3(5, WALL_H, W), wall_mat)
	_slab(geom, Vector3(5.5, HALF_H, 8), Vector3(5, WALL_H, W), wall_mat)
	_door(geom, Vector3(0, 3.6, 8), door_mat)
	# 出生点西墙 (上段 + 下段，中间留 3m 门洞)
	_slab(geom, Vector3(-8, HALF_H, -5.5), Vector3(W, WALL_H, 5), wall_mat)
	_slab(geom, Vector3(-8, HALF_H, 5.5), Vector3(W, WALL_H, 5), wall_mat)
	_door(geom, Vector3(-8, 3.6, 0), door_mat, true)
	# 出生点东墙 (上段 + 下段，中间留门洞)
	_slab(geom, Vector3(8, HALF_H, -5.5), Vector3(W, WALL_H, 5), wall_mat)
	_slab(geom, Vector3(8, HALF_H, 5.5), Vector3(W, WALL_H, 5), wall_mat)
	_door(geom, Vector3(8, 3.6, 0), door_mat, true)

	# 出生点室内散落柱子/掩体 (平面图中的 ■ 黑方块)
	var spawn_pillars = [
		Vector3(-4, 0.7, -4), Vector3(0, 0.7, -5), Vector3(4, 0.7, -4),
		Vector3(-5, 0.7, 0), Vector3(-2, 0.7, 1), Vector3(3, 0.7, -1),
		Vector3(-4, 0.7, 4), Vector3(1, 0.7, 5), Vector3(5, 0.7, 3)
	]
	for pp in spawn_pillars:
		_slab(geom, pp, Vector3(1.2, 1.4, 1.2), pillar_mat)

	# ==========================================================
	# 2. 【闯关房】西侧大房间 (X:-44~-18, Z:-16~2 = 26×18m)
	#    内有 8 排小方块(测试机柜)、蓝色控制台、电梯
	# ==========================================================
	# 闯关房北墙
	_slab(geom, Vector3(-31, HALF_H, -16), Vector3(26, WALL_H, W), wall_mat)
	# 闯关房南墙 (左段 + 右段，留中间通向电梯的门洞)
	_slab(geom, Vector3(-38, HALF_H, 2), Vector3(12, WALL_H, W), wall_mat)
	_slab(geom, Vector3(-24, HALF_H, 2), Vector3(12, WALL_H, W), wall_mat)
	_door(geom, Vector3(-31, 3.6, 2), door_mat)
	# 闯关房西墙 (外墙已有)
	# 闯关房东墙 (上段 + 下段，留中间门洞通往中央走廊)
	_slab(geom, Vector3(-18, HALF_H, -12.5), Vector3(W, WALL_H, 7), wall_mat)
	_slab(geom, Vector3(-18, HALF_H, -2.5), Vector3(W, WALL_H, 5), wall_mat)
	_door(geom, Vector3(-18, 3.6, -7.5), door_mat, true)

	# 闯关房内部 2×4 测试机柜 (平面图方格阵列)
	for row in range(4):
		for col in range(2):
			var fx = -40.0 + col * 3.0
			var fz = -13.0 + row * 3.5
			_slab(geom, Vector3(fx, 0.6, fz), Vector3(1.6, 1.2, 1.6), pillar_mat)

	# 电梯井 → 通往 B2 的下行阶梯井 (X:-36~-30, Z:4~14)
	# 两侧导轨墙 (从 B1 一直延伸到 B2)
	_slab(geom, Vector3(-36, -1.0, 9), Vector3(W, 12.0, 14), wall_mat) # 左侧墙 (B1+B2 全高)
	_slab(geom, Vector3(-30, -1.0, 9), Vector3(W, 12.0, 14), wall_mat) # 右侧墙 (B1+B2 全高)
	# 8 级阶梯台阶：从 Y=0 逐级下降到 Y=-8 (每级降 1m, 深 1.25m)
	for step_i in range(8):
		var step_y = -0.2 - step_i * 1.0
		var step_z = 4.5 + step_i * 1.25
		_slab(geom, Vector3(-33, step_y, step_z), Vector3(5.5, 0.4, 1.25), floor_mat)

	# ==========================================================
	# 3. 【闯关房→出生点】之间的中央走廊系统 (X:-18~-8)
	#    含双卡门、手锯拾取点
	# ==========================================================
	# 走廊北墙
	_slab(geom, Vector3(-13, HALF_H, -16), Vector3(10, WALL_H, W), wall_mat)
	# 走廊南墙
	_slab(geom, Vector3(-13, HALF_H, 2), Vector3(10, WALL_H, W), wall_mat)
	# 走廊内的十字交叉隔墙
	# 水平中间隔墙 (留两个通道)
	_slab(geom, Vector3(-15, HALF_H, -10), Vector3(6, WALL_H, W), wall_mat)
	_slab(geom, Vector3(-10, HALF_H, -10), Vector3(2, WALL_H, W), wall_mat)
	_door(geom, Vector3(-12.5, 3.6, -10), door_mat) # 双卡门 ①
	_slab(geom, Vector3(-15, HALF_H, -4), Vector3(6, WALL_H, W), wall_mat)
	_slab(geom, Vector3(-10, HALF_H, -4), Vector3(2, WALL_H, W), wall_mat)
	_door(geom, Vector3(-12.5, 3.6, -4), door_mat)  # 双卡门 ②
	# 垂直隔墙
	_slab(geom, Vector3(-13, HALF_H, -13), Vector3(W, WALL_H, 6), wall_mat)
	_slab(geom, Vector3(-13, HALF_H, -1), Vector3(W, WALL_H, 6), wall_mat)

	# 手锯拾取点标记 (发光小物件)
	var handsaw_mesh = MeshInstance3D.new()
	var hs_box = BoxMesh.new()
	hs_box.size = Vector3(0.6, 0.3, 1.2)
	handsaw_mesh.mesh = hs_box
	handsaw_mesh.material_override = door_mat
	handsaw_mesh.position = Vector3(-10, 0.8, -7)
	geom.add_child(handsaw_mesh)

	# ==========================================================
	# 4. 【北区】温度计/颜色对照表/十字走廊 (Z:-16~-32)
	# ==========================================================
	# 北区主走廊北墙 (东西贯穿)
	_slab(geom, Vector3(-20, HALF_H, -28), Vector3(20, WALL_H, W), wall_mat)
	_slab(geom, Vector3(8, HALF_H, -28), Vector3(16, WALL_H, W), wall_mat)
	# 北区主走廊南墙已经是出生点/走廊的北墙

	# 北区小房间 ①：温度计房间 (X:-30~-22, Z:-28~-22)
	_slab(geom, Vector3(-30, HALF_H, -25), Vector3(W, WALL_H, 6), wall_mat)
	_slab(geom, Vector3(-22, HALF_H, -26.5), Vector3(W, WALL_H, 3), wall_mat)
	_slab(geom, Vector3(-26, HALF_H, -22), Vector3(8, WALL_H, W), wall_mat)
	_door(geom, Vector3(-22, 3.6, -24), door_mat, true)
	# 温度计道具
	var thermo = MeshInstance3D.new()
	var t_cyl = CylinderMesh.new()
	t_cyl.top_radius = 0.1
	t_cyl.bottom_radius = 0.1
	t_cyl.height = 1.2
	thermo.mesh = t_cyl
	thermo.material_override = door_mat
	thermo.position = Vector3(-26, 1.2, -25)
	geom.add_child(thermo)

	# 北区小房间 ②：颜色对照表附近 (X:-22~-14, Z:-22~-16)
	_slab(geom, Vector3(-14, HALF_H, -19), Vector3(W, WALL_H, 6), wall_mat)
	# 颜色对照表（挂墙饰品）
	var chart = MeshInstance3D.new()
	var ch_box = BoxMesh.new()
	ch_box.size = Vector3(1.0, 0.8, 0.1)
	chart.mesh = ch_box
	var chart_mat = StandardMaterial3D.new()
	chart_mat.albedo_color = Color(0.9, 0.9, 0.8)
	chart.material_override = chart_mat
	chart.position = Vector3(-18.2, 2.0, -19)
	geom.add_child(chart)

	# 北区十字走廊交叉段 (X:-8~8, Z:-16~-28)
	# 竖走廊两侧墙
	_slab(geom, Vector3(-4, HALF_H, -22), Vector3(W, WALL_H, 12), wall_mat)
	_slab(geom, Vector3(4, HALF_H, -22), Vector3(W, WALL_H, 12), wall_mat)

	# 北区最北端小房间 (X:-6~6, Z:-32~-28)
	_slab(geom, Vector3(0, HALF_H, -32), Vector3(12, WALL_H, W), wall_mat)
	_slab(geom, Vector3(-6, HALF_H, -30), Vector3(W, WALL_H, 4), wall_mat)
	_slab(geom, Vector3(6, HALF_H, -30), Vector3(W, WALL_H, 4), wall_mat)
	_door(geom, Vector3(0, 3.6, -28), door_mat)

	# 北区右侧：木板区 (X:12~26, Z:-28~-22)
	_slab(geom, Vector3(19, HALF_H, -22), Vector3(14, WALL_H, W), wall_mat)
	_slab(geom, Vector3(12, HALF_H, -25), Vector3(W, WALL_H, 6), wall_mat)
	# 木板道具
	_slab(geom, Vector3(18, 0.5, -25), Vector3(3.0, 0.3, 1.0), wood_mat)

	# 螺丝刀区域 (X:32~40, Z:-28~-24)
	_slab(geom, Vector3(36, HALF_H, -24), Vector3(8, WALL_H, W), wall_mat)
	_slab(geom, Vector3(32, HALF_H, -26), Vector3(W, WALL_H, 4), wall_mat)
	_slab(geom, Vector3(40, HALF_H, -26), Vector3(W, WALL_H, 4), wall_mat)
	# 螺丝刀道具
	var screwdriver = MeshInstance3D.new()
	var sd_cyl = CylinderMesh.new()
	sd_cyl.top_radius = 0.06
	sd_cyl.bottom_radius = 0.06
	sd_cyl.height = 0.8
	screwdriver.mesh = sd_cyl
	screwdriver.material_override = corpse_yellow_mat
	screwdriver.position = Vector3(36, 0.8, -26)
	screwdriver.rotation_degrees = Vector3(0, 0, 90)
	geom.add_child(screwdriver)

	# ==========================================================
	# 5. 【东侧通风管道房】(X:26~44, Z:-22~-6 = 18×16m)
	#    有右侧楼梯, 尸体(黄●), 内部隔间
	# ==========================================================
	# 通风管道房西墙 (上段 + 下段，留门洞)
	_slab(geom, Vector3(26, HALF_H, -18), Vector3(W, WALL_H, 8), wall_mat)
	_slab(geom, Vector3(26, HALF_H, -9), Vector3(W, WALL_H, 6), wall_mat)
	_door(geom, Vector3(26, 3.6, -13), door_mat, true)
	# 通风管道房南墙
	_slab(geom, Vector3(35, HALF_H, -6), Vector3(18, WALL_H, W), wall_mat)
	# 通风管道房北墙已在北区构建

	# 内部十字隔墙
	_slab(geom, Vector3(35, HALF_H, -14), Vector3(14, WALL_H, W), wall_mat)
	_slab(geom, Vector3(35, HALF_H, -18), Vector3(W, WALL_H, 8), wall_mat)
	_slab(geom, Vector3(35, HALF_H, -10), Vector3(W, WALL_H, 8), wall_mat)
	_door(geom, Vector3(35, 3.6, -18), door_mat, true) # 门洞
	_door(geom, Vector3(35, 3.6, -10), door_mat, true) # 门洞

	# 尸体道具 (黄色球体 ●)
	var corpse_positions_yellow = [
		Vector3(30, 0.3, -18), Vector3(33, 0.3, -16),
		Vector3(38, 0.3, -11), Vector3(40, 0.3, -9),
		Vector3(42, 0.3, -18), Vector3(39, 0.3, -20)
	]
	for cp in corpse_positions_yellow:
		_create_corpse(geom, cp, corpse_yellow_mat)

	# 右侧楼梯 (X:42~44, Z:-22~-16)
	_create_ramp(geom, Vector3(43, 0, -19), Vector3(2.5, 4.5, 6), floor_mat, 0)

	# ==========================================================
	# 6. 【东侧中部走廊】(X:8~26, Z:-22~8) — 出生点东侧连通通道
	# ==========================================================
	# 东走廊外墙 (水平段)
	_slab(geom, Vector3(17, HALF_H, -8), Vector3(18, WALL_H, W), wall_mat)
	# 东走廊内部小隔间
	_slab(geom, Vector3(14, HALF_H, -14), Vector3(W, WALL_H, 12), wall_mat)
	_slab(geom, Vector3(20, HALF_H, -16), Vector3(12, WALL_H, W), wall_mat)
	_door(geom, Vector3(14, 3.6, -10), door_mat, true)

	# 虚线分隔区 (平面图中的虚线 ····· 代表半高围栏/格栅)
	_slab(geom, Vector3(17, 1.2, -2), Vector3(W, 2.4, 12), wall_mat)

	# ==========================================================
	# 7. 【南区柱阵大厅】(X:-14~16, Z:8~36 = 30×28m)
	#    密集的 ■ 柱子阵列 + 安全柜 + 楼梯
	# ==========================================================
	# 南区北墙已有（出生点南墙+补充段）
	_slab(geom, Vector3(-14, HALF_H, 8), Vector3(12, WALL_H, W), wall_mat)
	_slab(geom, Vector3(14, HALF_H, 8), Vector3(12, WALL_H, W), wall_mat)
	# 南区南墙
	_slab(geom, Vector3(0, HALF_H, 36), Vector3(30, WALL_H, W), wall_mat)
	# 南区西墙
	_slab(geom, Vector3(-14, HALF_H, 22), Vector3(W, WALL_H, 28), wall_mat)
	# 南区东墙 (上段 + 下段，中间留门洞通向东南)
	_slab(geom, Vector3(16, HALF_H, 14), Vector3(W, WALL_H, 12), wall_mat)
	_slab(geom, Vector3(16, HALF_H, 30), Vector3(W, WALL_H, 12), wall_mat)
	_door(geom, Vector3(16, 3.6, 22), door_mat, true)

	# 南区内部中间隔墙 (形成子房间)
	_slab(geom, Vector3(-2, HALF_H, 16), Vector3(12, WALL_H, W), wall_mat)
	_slab(geom, Vector3(10, HALF_H, 16), Vector3(8, WALL_H, W), wall_mat)
	_door(geom, Vector3(5, 3.6, 16), door_mat)

	# 密集柱阵 ■ (3×5 的矩阵阵列)
	var south_pillars = []
	for row in range(5):
		for col in range(3):
			south_pillars.append(Vector3(-8 + col * 5, 0.8, 20 + row * 3.5))
	for pp in south_pillars:
		_slab(geom, pp, Vector3(1.4, 1.6, 1.4), pillar_mat)

	# 楼梯 (南区西南角)
	_create_ramp(geom, Vector3(-10, 0, 30), Vector3(3, 3.5, 6), floor_mat, 180)
	_create_ramp(geom, Vector3(-10, 0, 34), Vector3(3, 3.5, 6), floor_mat, 0)

	# ==========================================================
	# 8. 【东南侧走廊与小房间群】(X:16~44, Z:0~36)
	# ==========================================================
	# 东南主走廊
	_slab(geom, Vector3(30, HALF_H, 0), Vector3(28, WALL_H, W), wall_mat) # 北墙
	# 东南区内部分隔
	_slab(geom, Vector3(24, HALF_H, 14), Vector3(W, WALL_H, 14), wall_mat)
	_slab(geom, Vector3(36, HALF_H, 14), Vector3(W, WALL_H, 14), wall_mat)
	_slab(geom, Vector3(30, HALF_H, 22), Vector3(12, WALL_H, W), wall_mat)
	_door(geom, Vector3(30, 3.6, 22), door_mat)
	_slab(geom, Vector3(24, HALF_H, 30), Vector3(W, WALL_H, 12), wall_mat)
	_slab(geom, Vector3(36, HALF_H, 30), Vector3(W, WALL_H, 12), wall_mat)
	_slab(geom, Vector3(30, HALF_H, 36), Vector3(12, WALL_H, W), wall_mat)
	_door(geom, Vector3(24, 3.6, 8), door_mat, true)
	_door(geom, Vector3(36, 3.6, 8), door_mat, true)

	# 东南小房间内掩体
	_slab(geom, Vector3(28, 0.8, 6), Vector3(2, 1.6, 2), pillar_mat)
	_slab(geom, Vector3(34, 0.8, 10), Vector3(2, 1.6, 2), pillar_mat)
	_slab(geom, Vector3(40, 0.8, 4), Vector3(2, 1.6, 2), pillar_mat)

	# ==========================================================
	# 9. 【西南侧走廊】(X:-44~-14, Z:2~20)
	# ==========================================================
	_slab(geom, Vector3(-29, HALF_H, 10), Vector3(24, WALL_H, W), wall_mat)
	_slab(geom, Vector3(-29, HALF_H, 20), Vector3(24, WALL_H, W), wall_mat)
	_door(geom, Vector3(-18, 3.6, 10), door_mat)
	_door(geom, Vector3(-18, 3.6, 20), door_mat)

	# ==========================================================
	# 10. 家具与道具 (蓝图标注物件)
	# ==========================================================

	# 🟫 木柜 (闯关房附近)
	_slab(geom, Vector3(-10, 0.9, -7), Vector3(1.6, 1.8, 0.8), wood_mat)
	# 🟫 木桌 (南区)
	_slab(geom, Vector3(-6, 0.5, 28), Vector3(2.5, 1.0, 1.2), wood_mat)

	# 🟩 安全柜 (绿色)
	var safe_positions = [
		Vector3(-10, 0.9, 18), Vector3(10, 0.9, 14),
		Vector3(10, 0.9, 28), Vector3(20, 0.9, 14),
		Vector3(20, 0.9, 28), Vector3(30, 0.9, 32)
	]
	for sp in safe_positions:
		_slab(geom, sp, Vector3(1.0, 1.8, 1.0), safe_mat)

	# 🔴 尸体 (红色球)
	_create_corpse(geom, Vector3(-18, 0.3, -19), corpse_red_mat)

	# ==========================================================
	# 11. 蓝色控制台 Area3D + 灯光系统
	# ==========================================================
	_setup_terminal_in_tree(root_arch, console_mat, screen_mat)
	_setup_lights_in_tree(root_arch)

	# ==========================================================
	# 12. 【B2 地下层】通过电梯楼梯通往下层
	#     电梯位于 B1 闯关房南下方 [-33, 0, 5]
	#     B2 层: Y = -8 (floor), Y = -2 (ceiling)
	# ==========================================================
	_build_b2_floor(geom, wall_mat, floor_mat, ceiling_mat, door_mat, wood_mat, safe_mat, pillar_mat, corpse_red_mat, corpse_yellow_mat, console_mat)


# ==============================
# 构建辅助函数
# ==============================

func _slab(parent: Node3D, pos: Vector3, size: Vector3, mat: Material):
	var body = StaticBody3D.new()
	body.position = pos
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs = CollisionShape3D.new()
	var bs = BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	parent.add_child(body)

func _door(parent: Node3D, pos: Vector3, mat: Material, vertical: bool = false):
	# 红色门框标识 (仅视觉，不阻碍通行)
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	if vertical:
		bm.size = Vector3(W + 0.1, 0.15, 3.0)
	else:
		bm.size = Vector3(3.0, 0.15, W + 0.1)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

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

func _create_corpse(parent: Node3D, pos: Vector3, mat: Material):
	var mi = MeshInstance3D.new()
	var sp = SphereMesh.new()
	sp.radius = 0.35
	sp.height = 0.7
	mi.mesh = sp
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

# ==============================
# 控制台 & 灯光
# ==============================

func _setup_terminal_in_tree(root: Node3D, c_mat: Material, s_mat: Material):
	# 🔵 蓝色控制台位于【闯关房】内 [-26, 1.0, -7]
	terminal_node = Area3D.new()
	terminal_node.name = "MasterPowerTerminal"
	terminal_node.position = Vector3(-26, 1.0, -7)
	
	var col = CollisionShape3D.new()
	var bs = BoxShape3D.new()
	bs.size = Vector3(3.5, 3.5, 3.5)
	col.shape = bs
	terminal_node.add_child(col)
	
	var cmesh = MeshInstance3D.new()
	var cb = BoxMesh.new()
	cb.size = Vector3(1.8, 1.3, 1.0)
	cmesh.mesh = cb
	cmesh.material_override = c_mat
	terminal_node.add_child(cmesh)
	
	var smesh = MeshInstance3D.new()
	var sq = QuadMesh.new()
	sq.size = Vector2(1.3, 0.75)
	smesh.mesh = sq
	smesh.position = Vector3(0, 0.38, -0.51)
	smesh.material_override = s_mat
	terminal_node.add_child(smesh)
	
	terminal_node.connect("body_entered", _on_terminal_body_entered)
	terminal_node.connect("body_exited", _on_terminal_body_exited)
	root.add_child(terminal_node)

func _setup_lights_in_tree(root: Node3D):
	var lg = root.get_node_or_null("LightsGroup")
	if not lg:
		lg = Node3D.new()
		lg.name = "LightsGroup"
		root.add_child(lg)
	
	ambient_lights.clear()
	ceiling_lights.clear()

	# 后室风格荧光灯 —— 每个主要区域一盏
	var sconce_data = [
		Vector3(0, 3.5, 0),       # 出生点
		Vector3(-31, 3.5, -7),    # 闯关房
		Vector3(-13, 3.5, -7),    # 中央走廊
		Vector3(0, 3.5, -22),     # 北区十字
		Vector3(-26, 3.5, -25),   # 温度计房
		Vector3(30, 3.5, -14),    # 通风管道房左侧
		Vector3(40, 3.5, -14),    # 通风管道房右侧
		Vector3(0, 3.5, 22),      # 南区柱阵
		Vector3(30, 3.5, 14),     # 东南走廊
		Vector3(-29, 3.5, 15),    # 西南走廊
		# B2 地下层灯光
		Vector3(-33, -4.5, 16),   # B2 电梯入口
		Vector3(-33, -4.5, 30),   # B2 马房
		Vector3(-33, -4.5, 44),   # B2 花瓶房
		Vector3(-10, -4.5, 22),   # B2 长廊西
		Vector3(10, -4.5, 22),    # B2 长廊东
		Vector3(0, -4.5, 10),     # B2 停尸间
		Vector3(-30, -4.5, 8),    # B2 生化房
		Vector3(20, -4.5, 22),    # B2 大厅
		Vector3(35, -4.5, 22),    # B2 镜子房
		Vector3(30, -4.5, 38),    # B2 红门区
	]
	for pos in sconce_data:
		var light = OmniLight3D.new()
		light.name = "SconceLight"
		light.position = pos
		light.light_color = Color(0.95, 0.92, 0.72) # 后室风荧光灯暖黄色
		light.light_energy = 1.2
		light.omni_range = 12.0
		light.shadow_enabled = true
		lg.add_child(light)
		ambient_lights.append(light)

	# 顶棚通电高亮日光灯网 (初始全灭 energy = 0)
	var ceil_data = [
		Vector3(0, 4.8, 0),
		Vector3(-31, 4.8, -7),
		Vector3(-13, 4.8, -7),
		Vector3(0, 4.8, -22),
		Vector3(-26, 4.8, -25),
		Vector3(35, 4.8, -14),
		Vector3(0, 4.8, 22),
		Vector3(30, 4.8, 14),
		Vector3(-29, 4.8, 15),
		Vector3(0, 4.8, -30),
		Vector3(18, 4.8, -25),
		# B2 地下层顶灯
		Vector3(-33, -2.5, 16),
		Vector3(-33, -2.5, 30),
		Vector3(-33, -2.5, 44),
		Vector3(-10, -2.5, 22),
		Vector3(10, -2.5, 22),
		Vector3(0, -2.5, 10),
		Vector3(-30, -2.5, 8),
		Vector3(20, -2.5, 22),
		Vector3(35, -2.5, 22),
		Vector3(30, -2.5, 38),
	]
	for pos in ceil_data:
		var light = OmniLight3D.new()
		light.name = "CeilingFloodlight"
		light.position = pos
		light.light_color = Color(0.92, 0.96, 1.0)
		light.light_energy = 0.0
		light.omni_range = 18.0
		light.shadow_enabled = true
		lg.add_child(light)
		ceiling_lights.append(light)

func _collect_existing_lights_and_nodes():
	ambient_lights.clear()
	ceiling_lights.clear()
	var root_arch = get_node_or_null("StationArchitecture")
	if not root_arch:
		return
	var lg = root_arch.get_node_or_null("LightsGroup")
	if lg:
		for child in lg.get_children():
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

# ==============================
# 游戏逻辑
# ==============================

func _on_terminal_body_entered(body):
	if body.name == "Player" and not is_power_restored:
		if body.has_method("set_interactable_npc"):
			body.set_interactable_npc(self)
		if body.has_method("show_status_indicator"):
			body.show_status_indicator("⚡ 靠近闯关房蓝色控制台！[按 E 启动备用电源]", Color(0.2, 0.95, 1.0))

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
			player.show_status_indicator("⚡ 闯关成功！全舱电源恢复，日光灯亮起，敌军停止刷新！", Color(0.2, 0.95, 0.4))

	for cl in ceiling_lights:
		var tw = create_tween()
		tw.tween_property(cl, "light_energy", 5.5, 1.2).set_trans(Tween.TRANS_QUAD)
	
	if env_res:
		var tw2 = create_tween()
		tw2.tween_property(env_res, "ambient_light_energy", 1.4, 1.5)
		tw2.parallel().tween_property(env_res, "fog_density", 0.003, 1.5)
	
	_trigger_power_on_flash()

func _trigger_power_on_flash():
	var flash = ColorRect.new()
	flash.color = Color(0.8, 0.95, 1.0, 0.75)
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
		# 出生在平面图中央 [出生点] 房间内
		player.position = Vector3(0.0, 0.8, 0.0)
		add_child(player)

func _process(delta: float):
	if Engine.is_editor_hint() or is_power_restored:
		return
	spawner_timer += delta
	if spawner_timer >= SPAWN_INTERVAL:
		spawner_timer = 0.0
		_spawn_enemy_wave()

func _spawn_enemy_wave():
	var current_enemies = get_tree().get_nodes_in_group("Enemy").size()
	if current_enemies >= max_enemies:
		return
	
	var spawn_points = [
		Vector3(-31, 0.8, -7),  # 闯关房
		Vector3(35, 0.8, -14),  # 通风管道房
		Vector3(0, 0.8, -22),   # 北区
		Vector3(0, 0.8, 22),    # 南区柱阵
		Vector3(30, 0.8, 14),   # 东南走廊
		Vector3(-29, 0.8, 15),  # 西南走廊
		# B2 地下层刷怪点
		Vector3(-33, -7.2, 30), # B2 马房
		Vector3(-33, -7.2, 44), # B2 花瓶房
		Vector3(0, -7.2, 10),   # B2 停尸间
		Vector3(20, -7.2, 22),  # B2 大厅
		Vector3(30, -7.2, 38),  # B2 红门区
		Vector3(-30, -7.2, 8),  # B2 生化房
	]
	
	var sp_pos = spawn_points[randi() % spawn_points.size()]
	var enemy_types = [
		"res://enemy/enemy_melee.tscn",
		"res://enemy/enemy_ranged.tscn",
		"res://enemy/enemy_sniper.tscn"
	]
	var selected = enemy_types[randi() % enemy_types.size()]
	var e_scene = load(selected)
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
	var tw = create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.5)
	tw.tween_callback(light.queue_free)

func _build_b2_floor(geom: Node3D, wall_mat: Material, floor_mat: Material, ceiling_mat: Material, door_mat: Material, wood_mat: Material, safe_mat: Material, pillar_mat: Material, corpse_red_mat: Material, corpse_yellow_mat: Material, console_mat: Material):
	var B2_Y: float = -8.0
	var B2_CEIL: float = -2.0
	var B2_MID: float = -5.0
	var B2_H: float = 6.0
	var D: float = 0.5  # wall thickness
	
	var mirror_mat = StandardMaterial3D.new()
	mirror_mat.albedo_color = Color(0.7, 0.8, 0.85)
	mirror_mat.metallic = 1.0
	mirror_mat.roughness = 0.05
	
	var red_door_mat = StandardMaterial3D.new()
	red_door_mat.albedo_color = Color(0.9, 0.1, 0.05)
	red_door_mat.emission_enabled = true
	red_door_mat.emission = Color(0.8, 0.05, 0.02)
	red_door_mat.emission_energy_multiplier = 2.5

	var vase_mat = StandardMaterial3D.new()
	vase_mat.albedo_color = Color(0.85, 0.3, 0.65)
	vase_mat.roughness = 0.5

	var wardrobe_mat = StandardMaterial3D.new()
	wardrobe_mat.albedo_color = Color(0.15, 0.35, 0.85)
	wardrobe_mat.roughness = 0.45

	# ==========================================================
	# 0. B2 外壳: 地板 + 天花板(开洞) + 外墙
	# ==========================================================
	_slab(geom, Vector3(0, B2_Y - 0.2, 22), Vector3(92, 0.4, 82), floor_mat)
	# 天花板拆分留楼梯洞口 (X:-36~-30, Z:4~14)
	_slab(geom, Vector3(0, B2_CEIL + 0.2, -7.5), Vector3(92, 0.4, 23), ceiling_mat)
	_slab(geom, Vector3(0, B2_CEIL + 0.2, 38.5), Vector3(92, 0.4, 49), ceiling_mat)
	_slab(geom, Vector3(-41, B2_CEIL + 0.2, 9), Vector3(10, 0.4, 10), ceiling_mat)
	_slab(geom, Vector3(8, B2_CEIL + 0.2, 9), Vector3(76, 0.4, 10), ceiling_mat)
	_slab(geom, Vector3(-46, B2_MID, 22), Vector3(D, B2_H, 82), wall_mat)
	_slab(geom, Vector3(46, B2_MID, 22), Vector3(D, B2_H, 82), wall_mat)
	_slab(geom, Vector3(0, B2_MID, -19), Vector3(92, B2_H, D), wall_mat)
	_slab(geom, Vector3(0, B2_MID, 63), Vector3(92, B2_H, D), wall_mat)

	# ==========================================================
	# 1. 楼梯出口→入口大厅 (X:-40~-24, Z:14~24) 开放区域
	# ==========================================================
	# Z=14 入口墙 (避开楼梯 X:-36~-30)
	_slab(geom, Vector3(-41, B2_MID, 14), Vector3(10, B2_H, D), wall_mat)   # X:-46~-36
	_slab(geom, Vector3(-27, B2_MID, 14), Vector3(6, B2_H, D), wall_mat)    # X:-30~-24
	_door(geom, Vector3(-33, B2_CEIL - 0.6, 14), door_mat)

	# 入口大厅西墙 X=-40
	_slab(geom, Vector3(-40, B2_MID, 19), Vector3(D, B2_H, 10), wall_mat)
	# 入口大厅东墙 X=-24 (留南口通长廊, 留北口通生化房)
	_slab(geom, Vector3(-24, B2_MID, 14), Vector3(D, B2_H, 4), wall_mat)  # Z:12~16 短段

	# ==========================================================
	# 2. 马房 (X:-40~-28, Z:24~36) 
	# ==========================================================
	# 北墙 Z=24: 左段+右段 留3m门洞
	_slab(geom, Vector3(-38, B2_MID, 24), Vector3(4, B2_H, D), wall_mat)   # X:-40~-36
	_slab(geom, Vector3(-30, B2_MID, 24), Vector3(4, B2_H, D), wall_mat)   # X:-32~-28
	_door(geom, Vector3(-34, B2_CEIL - 0.6, 24), door_mat)
	# 西墙
	_slab(geom, Vector3(-40, B2_MID, 30), Vector3(D, B2_H, 12), wall_mat)
	# 东墙 X=-28, Z:24~36, 留门洞 Z:30~33
	_slab(geom, Vector3(-28, B2_MID, 26.5), Vector3(D, B2_H, 5), wall_mat)
	_slab(geom, Vector3(-28, B2_MID, 34.5), Vector3(D, B2_H, 3), wall_mat)
	_door(geom, Vector3(-28, B2_CEIL - 0.6, 30), door_mat, true)
	# 南墙
	_slab(geom, Vector3(-34, B2_MID, 36), Vector3(12, B2_H, D), wall_mat)
	# 掩体
	_slab(geom, Vector3(-35, B2_Y + 0.7, 28), Vector3(3, 1.4, 2), wood_mat)
	_slab(geom, Vector3(-32, B2_Y + 0.7, 32), Vector3(2, 1.4, 3), wood_mat)

	# ==========================================================
	# 3. 花瓶房 (X:-44~-30, Z:38~56)
	# ==========================================================
	# 北墙 Z=38: 留门洞 X:-37~-34
	_slab(geom, Vector3(-41, B2_MID, 38), Vector3(6, B2_H, D), wall_mat)
	_slab(geom, Vector3(-32, B2_MID, 38), Vector3(4, B2_H, D), wall_mat)
	_door(geom, Vector3(-37, B2_CEIL - 0.6, 38), door_mat)
	# 南墙
	_slab(geom, Vector3(-37, B2_MID, 56), Vector3(14, B2_H, D), wall_mat)
	# 东墙
	_slab(geom, Vector3(-30, B2_MID, 47), Vector3(D, B2_H, 18), wall_mat)
	# 花瓶
	_slab(geom, Vector3(-40, B2_Y + 1.0, 44), Vector3(1.5, 2.0, 1.5), vase_mat)
	_slab(geom, Vector3(-36, B2_Y + 1.0, 50), Vector3(1.5, 2.0, 1.5), vase_mat)
	_slab(geom, Vector3(-42, B2_Y + 1.0, 48), Vector3(1.5, 2.0, 1.5), vase_mat)

	# 数字锁 (X:-44~-38, Z:56~62)
	_slab(geom, Vector3(-38, B2_MID, 59), Vector3(D, B2_H, 6), wall_mat)
	_slab(geom, Vector3(-41, B2_MID, 62), Vector3(6, B2_H, D), wall_mat)

	# ==========================================================
	# 4. 生化房 (X:-44~-24, Z:-10~10)
	# ==========================================================
	# 北墙
	_slab(geom, Vector3(-34, B2_MID, -10), Vector3(20, B2_H, D), wall_mat)
	# 南墙 Z=10: 留门洞 X:-35~-32
	_slab(geom, Vector3(-41, B2_MID, 10), Vector3(6, B2_H, D), wall_mat)
	_slab(geom, Vector3(-30, B2_MID, 10), Vector3(12, B2_H, D), wall_mat)
	_door(geom, Vector3(-35, B2_CEIL - 0.6, 10), door_mat)
	# 东墙 X=-24: 留门洞 Z:-1~2
	_slab(geom, Vector3(-24, B2_MID, -6), Vector3(D, B2_H, 8), wall_mat)
	_slab(geom, Vector3(-24, B2_MID, 6), Vector3(D, B2_H, 8), wall_mat)
	_door(geom, Vector3(-24, B2_CEIL - 0.6, 0), door_mat, true)
	# 实验桌
	_slab(geom, Vector3(-36, B2_Y + 0.5, -4), Vector3(4, 1.0, 1.5), pillar_mat)
	_slab(geom, Vector3(-36, B2_Y + 0.5, 4), Vector3(4, 1.0, 1.5), pillar_mat)
	_slab(geom, Vector3(-30, B2_Y + 0.5, 0), Vector3(3, 1.0, 3), pillar_mat)
	_slab(geom, Vector3(-42, B2_Y + 0.9, -6), Vector3(1.0, 1.8, 1.0), safe_mat)
	_slab(geom, Vector3(-42, B2_Y + 0.9, 6), Vector3(1.0, 1.8, 1.0), safe_mat)

	# ==========================================================
	# 5. 停尸间 (X:-16~16, Z:-10~10)
	# ==========================================================
	# 北墙
	_slab(geom, Vector3(0, B2_MID, -10), Vector3(32, B2_H, D), wall_mat)
	# 南墙 Z=10: 左段+右段, 留门洞 X:-1.5~1.5
	_slab(geom, Vector3(-9, B2_MID, 10), Vector3(14, B2_H, D), wall_mat)
	_slab(geom, Vector3(9, B2_MID, 10), Vector3(14, B2_H, D), wall_mat)
	_door(geom, Vector3(0, B2_CEIL - 0.6, 10), door_mat)
	# 西墙 X=-16: 留门洞 Z:-1.5~1.5
	_slab(geom, Vector3(-16, B2_MID, -6), Vector3(D, B2_H, 8), wall_mat)
	_slab(geom, Vector3(-16, B2_MID, 6), Vector3(D, B2_H, 8), wall_mat)
	_door(geom, Vector3(-16, B2_CEIL - 0.6, 0), door_mat, true)
	# 东墙 X=16: 留门洞 Z:-1.5~1.5
	_slab(geom, Vector3(16, B2_MID, -6), Vector3(D, B2_H, 8), wall_mat)
	_slab(geom, Vector3(16, B2_MID, 6), Vector3(D, B2_H, 8), wall_mat)
	_door(geom, Vector3(16, B2_CEIL - 0.6, 0), door_mat, true)
	# 停尸台
	for row in range(3):
		for col in range(3):
			var mx = -10.0 + col * 6.0
			var mz = -4.0 + row * 4.0
			_slab(geom, Vector3(mx, B2_Y + 0.5, mz), Vector3(3.0, 1.0, 1.5), pillar_mat)
	_create_corpse(geom, Vector3(-10, B2_Y + 1.2, -4), corpse_red_mat)
	_create_corpse(geom, Vector3(2, B2_Y + 1.2, 0), corpse_yellow_mat)
	_create_corpse(geom, Vector3(-4, B2_Y + 1.2, 4), corpse_red_mat)

	# ==========================================================
	# 6. 长廊 (X:-24~16, Z:14~26) — 核心枢纽，连接所有区域
	# ==========================================================
	# 北墙 Z=14: 分3段, 留2个门洞 X:-19~-16 和 X:5~8
	_slab(geom, Vector3(-22.5, B2_MID, 14), Vector3(3, B2_H, D), wall_mat)   # X:-24~-21
	_slab(geom, Vector3(-14, B2_MID, 14), Vector3(10, B2_H, D), wall_mat)    # X:-19~-9 (挡停尸间入口)
	# 留门洞 X:-21~-19 → 连接生化房方向
	_door(geom, Vector3(-20, B2_CEIL - 0.6, 14), door_mat)
	_slab(geom, Vector3(2, B2_MID, 14), Vector3(14, B2_H, D), wall_mat)      # X:-5~9
	_door(geom, Vector3(-6, B2_CEIL - 0.6, 14), door_mat)
	_slab(geom, Vector3(13, B2_MID, 14), Vector3(6, B2_H, D), wall_mat)      # X:10~16
	# 南墙 Z=26
	_slab(geom, Vector3(-4, B2_MID, 26), Vector3(40, B2_H, D), wall_mat)
	# 手电筒
	_slab(geom, Vector3(-2, B2_Y + 0.5, 20), Vector3(0.3, 0.3, 1.0), corpse_yellow_mat)
	# 长廊掩体
	_slab(geom, Vector3(-12, B2_Y + 0.7, 20), Vector3(2, 1.4, 2), pillar_mat)
	_slab(geom, Vector3(6, B2_Y + 0.7, 20), Vector3(2, 1.4, 2), pillar_mat)
	_slab(geom, Vector3(-18, B2_Y + 0.9, 16), Vector3(1.2, 1.8, 0.8), wardrobe_mat)
	_slab(geom, Vector3(-18, B2_Y + 0.9, 24), Vector3(1.2, 1.8, 0.8), wardrobe_mat)

	# ==========================================================
	# 7. 大厅 (X:16~36, Z:10~36)
	# ==========================================================
	# 北墙
	_slab(geom, Vector3(26, B2_MID, 10), Vector3(20, B2_H, D), wall_mat)
	# 东墙
	_slab(geom, Vector3(36, B2_MID, 23), Vector3(D, B2_H, 26), wall_mat)
	# 南墙 Z=36: 留门洞 X:24.5~27.5
	_slab(geom, Vector3(21, B2_MID, 36), Vector3(6, B2_H, D), wall_mat)
	_slab(geom, Vector3(32, B2_MID, 36), Vector3(8, B2_H, D), wall_mat)
	_door(geom, Vector3(26, B2_CEIL - 0.6, 36), door_mat)
	# 西墙 X=16: 留门洞 Z:18.5~21.5
	_slab(geom, Vector3(16, B2_MID, 13.5), Vector3(D, B2_H, 7), wall_mat)
	_slab(geom, Vector3(16, B2_MID, 25), Vector3(D, B2_H, 7), wall_mat)
	_door(geom, Vector3(16, B2_CEIL - 0.6, 20), door_mat, true)
	# 柱子
	_slab(geom, Vector3(22, B2_MID, 18), Vector3(1.5, B2_H, 1.5), wall_mat)
	_slab(geom, Vector3(30, B2_MID, 18), Vector3(1.5, B2_H, 1.5), wall_mat)
	_slab(geom, Vector3(22, B2_MID, 30), Vector3(1.5, B2_H, 1.5), wall_mat)
	_slab(geom, Vector3(30, B2_MID, 30), Vector3(1.5, B2_H, 1.5), wall_mat)
	_slab(geom, Vector3(28, B2_Y + 1.0, 16), Vector3(2.0, 1.2, 0.3), pillar_mat)

	# ==========================================================
	# 8. 镜子房 (X:36~44, Z:14~30)
	# ==========================================================
	_slab(geom, Vector3(40, B2_MID, 14), Vector3(8, B2_H, D), wall_mat)
	_slab(geom, Vector3(44, B2_MID, 22), Vector3(D, B2_H, 16), wall_mat)
	_slab(geom, Vector3(40, B2_MID, 30), Vector3(8, B2_H, D), wall_mat)
	# 西墙 X=36: 留门洞 Z:20.5~23.5
	_slab(geom, Vector3(36, B2_MID, 16.5), Vector3(D, B2_H, 5), wall_mat)
	_slab(geom, Vector3(36, B2_MID, 27), Vector3(D, B2_H, 6), wall_mat)
	_door(geom, Vector3(36, B2_CEIL - 0.6, 22), door_mat, true)
	_slab(geom, Vector3(43.5, B2_MID, 22), Vector3(0.15, 4.0, 12.0), mirror_mat)
	_slab(geom, Vector3(38, B2_Y + 0.9, 18), Vector3(1.0, 1.8, 1.0), safe_mat)
	_slab(geom, Vector3(38, B2_Y + 0.9, 26), Vector3(1.0, 1.8, 1.0), safe_mat)

	# ==========================================================
	# 9. 红门区 & 养殖处 (X:20~44, Z:36~58)
	# ==========================================================
	# 北墙 Z=36 (大厅南墙已做)
	_slab(geom, Vector3(40, B2_MID, 36), Vector3(8, B2_H, D), wall_mat)
	# 南墙
	_slab(geom, Vector3(32, B2_MID, 58), Vector3(24, B2_H, D), wall_mat)
	# 西墙 X=20: 留门洞 Z:44.5~47.5
	_slab(geom, Vector3(20, B2_MID, 40), Vector3(D, B2_H, 8), wall_mat)
	_slab(geom, Vector3(20, B2_MID, 53), Vector3(D, B2_H, 10), wall_mat)
	_door(geom, Vector3(20, B2_CEIL - 0.6, 46), door_mat, true)
	# 东墙
	_slab(geom, Vector3(44, B2_MID, 47), Vector3(D, B2_H, 22), wall_mat)
	# 红门隔墙
	_slab(geom, Vector3(38, B2_MID, 44), Vector3(D, B2_H, 4), wall_mat)
	_slab(geom, Vector3(38, B2_MID, 52), Vector3(D, B2_H, 8), red_door_mat)
	_door(geom, Vector3(38, B2_CEIL - 0.6, 47), red_door_mat, true)
	# 掩体
	_slab(geom, Vector3(26, B2_Y + 0.7, 42), Vector3(3, 1.4, 2), wood_mat)
	_slab(geom, Vector3(34, B2_Y + 0.7, 52), Vector3(2, 1.4, 3), wood_mat)
	_slab(geom, Vector3(40, B2_Y + 0.7, 42), Vector3(2, 1.4, 2), pillar_mat)
	_create_corpse(geom, Vector3(28, B2_Y + 0.3, 50), corpse_yellow_mat)
	_create_corpse(geom, Vector3(42, B2_Y + 0.3, 54), corpse_red_mat)
