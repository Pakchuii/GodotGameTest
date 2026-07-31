extends Node3D

@onready var score_label = $UI/ScoreLabel
@onready var hp_label = $UI/HPLabel
@onready var weapon_label = $UI/WeaponLabel
@onready var instruction_label = $UI/InstructionLabel
@onready var interact_label = $UI/InteractionLabel

var score = 0
var enemies_paused = false
var enemy_static_scene = preload("res://enemy/enemy.tscn")
var enemy_melee_scene = preload("res://enemy/enemy_melee.tscn")
var enemy_ranged_scene = preload("res://enemy/enemy_ranged.tscn")
var ammo_box_script = preload("res://weapon/ammo_box.gd")

# Materials
var floor_mat: StandardMaterial3D
var wall_mat: StandardMaterial3D
var neon_blue_mat: StandardMaterial3D
var neon_pink_mat: StandardMaterial3D

func _ready():
	_setup_environment()
	_spawn_player()
	_setup_materials()
	_build_cyberpunk_level()
	
	update_ui()
	update_hp(100)
	update_interaction_prompt("", false)

func _setup_environment():
	if not has_node("DirectionalLight3D"):
		var sun = DirectionalLight3D.new()
		sun.name = "DirectionalLight3D"
		sun.light_color = Color(0.85, 0.9, 1.0)
		sun.light_energy = 1.35
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 120.0
		sun.directional_shadow_blend_splits = true
		sun.rotation_degrees = Vector3(-55, 45, 0)
		add_child(sun)
		
	if not has_node("WorldEnvironment"):
		var env = Environment.new()
		var sky_mat = ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.02, 0.04, 0.12)
		sky_mat.sky_horizon_color = Color(0.12, 0.15, 0.35)
		sky_mat.ground_bottom_color = Color(0.01, 0.01, 0.05)
		var sky = Sky.new()
		sky.sky_material = sky_mat
		env.sky = sky
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_color = Color(0.2, 0.4, 0.8)
		env.ambient_light_energy = 0.8
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.glow_enabled = true
		env.ssao_enabled = true
		env.ssao_radius = 1.6
		env.ssao_intensity = 2.4
		env.ssao_power = 1.5
		env.ssr_enabled = true
		
		var world_env = WorldEnvironment.new()
		world_env.name = "WorldEnvironment"
		world_env.environment = env
		add_child(world_env)

func _spawn_player():
	if not has_node("Player") and not get_tree().get_nodes_in_group("Player").size() > 0:
		var p_scene = load("res://player/player.tscn")
		if p_scene:
			var player = p_scene.instantiate()
			player.position = Vector3(0.0, 2.0, 0.0)
			add_child(player)

func _ensure_ui_canvas():
	var ui = get_node_or_null("UI")
	if not ui:
		ui = CanvasLayer.new()
		ui.name = "UI"
		add_child(ui)
		
	# 🎯 Crosshair 准心
	if not ui.has_node("Crosshair"):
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
		
	# 🔍 SniperScope 狙击镜
	if not ui.has_node("SniperScope"):
		var ScopeScript = load("res://main/sniper_scope.gd")
		if ScopeScript:
			var scope = Control.new()
			scope.name = "SniperScope"
			scope.set_script(ScopeScript)
			scope.set_anchors_preset(Control.PRESET_FULL_RECT)
			scope.visible = false
			ui.add_child(scope)

	if not ui.has_node("ScoreLabel"):
		var sl = Label.new()
		sl.name = "ScoreLabel"
		sl.text = "SCORE: 0"
		sl.position = Vector2(20, 20)
		ui.add_child(sl)
		
	if not ui.has_node("HPLabel"):
		var hl = Label.new()
		hl.name = "HPLabel"
		hl.text = "HP: 100"
		hl.position = Vector2(20, 60)
		ui.add_child(hl)
		
	if not ui.has_node("WeaponLabel"):
		var wl = Label.new()
		wl.name = "WeaponLabel"
		wl.text = "RIFLE"
		wl.position = Vector2(20, 100)
		ui.add_child(wl)
		
	if not ui.has_node("InteractionLabel"):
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
		
	score_label = ui.get_node_or_null("ScoreLabel")
	hp_label = ui.get_node_or_null("HPLabel")
	weapon_label = ui.get_node_or_null("WeaponLabel")
	interact_label = ui.get_node_or_null("InteractionLabel")
	
	if hp_label:
		hp_label.visible = false
	if weapon_label:
		weapon_label.anchors_preset = Control.PRESET_BOTTOM_RIGHT
		weapon_label.anchor_left = 1.0
		weapon_label.anchor_right = 1.0
		weapon_label.anchor_top = 1.0
		weapon_label.anchor_bottom = 1.0
		weapon_label.offset_left = -300
		weapon_label.offset_top = -60
		weapon_label.offset_right = -20
		weapon_label.offset_bottom = -20
		weapon_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		weapon_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	
	# Spawn Weapons at start
	spawn_weapon_pickup(3, 5, 15, "SNIPER", Vector3(2.0, 1.0, 2.0))
	spawn_weapon_pickup(4, 8, 24, "SHOTGUN", Vector3(-2.0, 1.0, 2.0))
	spawn_weapon_pickup(5, 0, 0, "GT-SWORD", Vector3(0.0, 1.0, 3.0))
	spawn_weapon_pickup(6, 0, 0, "GAUNTLET", Vector3(3.0, 1.0, 0.0))
	
	# Spawn initial enemies
	for i in range(15):
		_spawn_enemy_at_level_position()
		
	# Spawn ammo boxes on top of skyscrapers as high altitude rewards!
	_spawn_ammo_box(Vector3(-25.0, 25.4, 0.0))    # West Tower roof
	_spawn_ammo_box(Vector3(25.0, 25.4, 0.0))     # East Tower roof
	_spawn_ammo_box(Vector3(0.0, 30.4, -15.0))    # Central Tower roof
	_spawn_ammo_box(Vector3(0.0, 20.4, 25.0))     # South Tower roof

	# Spawn Fallout NPC in Cyberpunk Parkour Arena
	call_deferred("_spawn_cyber_npc")

func _spawn_cyber_npc():
	var npc_script = load("res://npc/npc_character.gd")
	if npc_script:
		var npc = CharacterBody3D.new()
		npc.name = "FalloutNPC_Reina"
		npc.set_script(npc_script)
		npc.npc_name = "游骑兵队长 蕾娜"
		npc.npc_title = "【极速游骑兵】"
		npc.accent_color = Color(0.9, 0.2, 0.8)
		npc.initial_greeting = "警惕点，游骑兵！这片楼宇间到处是敌人的隐形死角。善用你的战术钩爪和惯性跳跃！"
		npc.global_position = Vector3(-6.0, 0.5, 4.0)
		add_child(npc)

func _setup_materials():
	floor_mat = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.06, 0.08, 0.1)
	floor_mat.roughness = 0.75
	
	wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.12, 0.14, 0.16)
	wall_mat.roughness = 0.85
	
	neon_blue_mat = StandardMaterial3D.new()
	neon_blue_mat.albedo_color = Color(0.0, 0.7, 1.0)
	neon_blue_mat.emission_enabled = true
	neon_blue_mat.emission = Color(0.0, 0.6, 0.9)
	neon_blue_mat.emission_energy_multiplier = 2.0
	
	neon_pink_mat = StandardMaterial3D.new()
	neon_pink_mat.albedo_color = Color(1.0, 0.1, 0.6)
	neon_pink_mat.emission_enabled = true
	neon_pink_mat.emission = Color(0.9, 0.1, 0.5)
	neon_pink_mat.emission_energy_multiplier = 2.0

func _build_cyberpunk_level():
	var combiner = CSGCombiner3D.new()
	combiner.use_collision = true
	add_child(combiner)
	
	# Vast Dark Grid Floor
	var base_floor = CSGBox3D.new()
	base_floor.size = Vector3(90.0, 1.0, 90.0)
	base_floor.position = Vector3(0.0, -0.5, 0.0)
	base_floor.material = floor_mat
	combiner.add_child(base_floor)
	
	# Boundary Laser Walls
	var walls = [
		[Vector3(0.0, 15.0, -45.0), Vector3(90.0, 30.0, 1.0)],
		[Vector3(0.0, 15.0, 45.0), Vector3(90.0, 30.0, 1.0)],
		[Vector3(-45.0, 15.0, 0.0), Vector3(1.0, 30.0, 90.0)],
		[Vector3(45.0, 15.0, 0.0), Vector3(1.0, 30.0, 90.0)]
	]
	for w_info in walls:
		var w = CSGBox3D.new()
		w.position = w_info[0]
		w.size = w_info[1]
		w.material = wall_mat
		combiner.add_child(w)
		
	# == skyscraper 1: Central Tower (Y-axis 30m high) ==
	var center_tower = CSGBox3D.new()
	center_tower.position = Vector3(0.0, 15.0, -15.0)
	center_tower.size = Vector3(10.0, 30.0, 10.0)
	center_tower.material = wall_mat
	combiner.add_child(center_tower)
	center_tower.add_to_group("Cover")
	
	# Ledges for Central Tower
	var center_ledges = [8.0, 16.0, 24.0]
	for ly in center_ledges:
		var ledge = CSGBox3D.new()
		ledge.position = Vector3(0.0, ly, -15.0)
		ledge.size = Vector3(12.0, 0.5, 12.0)
		ledge.material = wall_mat
		combiner.add_child(ledge)
		ledge.add_to_group("Cover")
		
	# == Skyscraper 2: West Tower (Y-axis 25m high) ==
	var west_tower = CSGBox3D.new()
	west_tower.position = Vector3(-25.0, 12.5, 0.0)
	west_tower.size = Vector3(8.0, 25.0, 8.0)
	west_tower.material = wall_mat
	combiner.add_child(west_tower)
	west_tower.add_to_group("Cover")
	
	# Ledges for West Tower
	var west_ledges = [6.0, 12.0, 18.0]
	for ly in west_ledges:
		var ledge = CSGBox3D.new()
		ledge.position = Vector3(-25.0, ly, 0.0)
		ledge.size = Vector3(10.0, 0.5, 10.0)
		ledge.material = wall_mat
		combiner.add_child(ledge)
		ledge.add_to_group("Cover")

	# == Skyscraper 3: East Tower (Y-axis 25m high) ==
	var east_tower = CSGBox3D.new()
	east_tower.position = Vector3(25.0, 12.5, 0.0)
	east_tower.size = Vector3(8.0, 25.0, 8.0)
	east_tower.material = wall_mat
	combiner.add_child(east_tower)
	east_tower.add_to_group("Cover")
	
	# Ledges for East Tower
	for ly in west_ledges:
		var ledge = CSGBox3D.new()
		ledge.position = Vector3(25.0, ly, 0.0)
		ledge.size = Vector3(10.0, 0.5, 10.0)
		ledge.material = wall_mat
		combiner.add_child(ledge)
		ledge.add_to_group("Cover")

	# == Skyscraper 4: South Tower (Y-axis 20m high) ==
	var south_tower = CSGBox3D.new()
	south_tower.position = Vector3(0.0, 10.0, 25.0)
	south_tower.size = Vector3(12.0, 20.0, 12.0)
	south_tower.material = wall_mat
	combiner.add_child(south_tower)
	south_tower.add_to_group("Cover")
	
	# Ledges for South Tower
	var south_ledges = [6.0, 12.0]
	for ly in south_ledges:
		var ledge = CSGBox3D.new()
		ledge.position = Vector3(0.0, ly, 25.0)
		ledge.size = Vector3(14.0, 0.5, 14.0)
		ledge.material = wall_mat
		combiner.add_child(ledge)
		ledge.add_to_group("Cover")

	# == High-Altitude Neon Wall-Run boards ==
	var neon_walls = [
		[Vector3(-12.0, 10.0, -7.0), Vector3(14.0, 10.0, 0.4), neon_blue_mat],
		[Vector3(12.0, 10.0, -7.0), Vector3(14.0, 10.0, 0.4), neon_pink_mat],
		[Vector3(-18.0, 8.0, 18.0), Vector3(0.4, 8.0, 16.0), neon_pink_mat],
		[Vector3(18.0, 8.0, 18.0), Vector3(0.4, 8.0, 16.0), neon_blue_mat],
		[Vector3(-25.0, 16.0, -18.0), Vector3(10.0, 10.0, 0.4), neon_blue_mat],
		[Vector3(25.0, 16.0, -18.0), Vector3(10.0, 10.0, 0.4), neon_pink_mat]
	]
	for n_info in neon_walls:
		var nw = CSGBox3D.new()
		nw.position = n_info[0]
		nw.size = n_info[1]
		nw.material = n_info[2]
		combiner.add_child(nw)
		nw.add_to_group("Cover")

	# == Ground-level scaffolding / climbing blocks ==
	var blocks = [
		[Vector3(-15.0, 1.0, 0.0), Vector3(3.0, 2.0, 3.0)],
		[Vector3(-19.0, 2.0, 0.0), Vector3(3.0, 4.0, 3.0)],
		[Vector3(-22.0, 3.0, 0.0), Vector3(3.0, 6.0, 3.0)],
		
		[Vector3(15.0, 1.0, 0.0), Vector3(3.0, 2.0, 3.0)],
		[Vector3(19.0, 2.0, 0.0), Vector3(3.0, 4.0, 3.0)],
		[Vector3(22.0, 3.0, 0.0), Vector3(3.0, 6.0, 3.0)],
		
		[Vector3(0.0, 1.0, -7.0), Vector3(4.0, 2.0, 3.0)],
		[Vector3(0.0, 2.5, -11.0), Vector3(4.0, 5.0, 3.0)]
	]
	for b_info in blocks:
		var cb = CSGBox3D.new()
		cb.position = b_info[0]
		cb.size = b_info[1]
		cb.material = wall_mat
		combiner.add_child(cb)
		cb.add_to_group("Cover")
		
	_spawn_test_elements(combiner)

func _spawn_ammo_box(pos: Vector3):
	var ammo_box = StaticBody3D.new()
	ammo_box.set_script(ammo_box_script)
	ammo_box.global_position = pos
	add_child(ammo_box)

func add_score(amount):
	score += amount
	update_ui()
	call_deferred("_spawn_enemy_at_level_position")

func update_ui():
	if score_label:
		score_label.text = "SCORE: " + str(score)

func update_hp(amount):
	if hp_label:
		hp_label.text = "HP: " + str(amount) + " / 100"

func update_weapon_ui(w_name: String, ammo: int, reserve: int):
	if weapon_label:
		if ammo == -1 or max(ammo, reserve) == 0:
			weapon_label.text = w_name + " | -- / --"
		else:
			weapon_label.text = w_name + " | " + str(ammo) + " / " + str(reserve)

func update_interaction_prompt(w_name: String, show: bool):
	if interact_label:
		interact_label.visible = show
		if show:
			if w_name.begins_with("AMMO"):
				interact_label.text = "[长按 E 补充所有武器弹药]"
			else:
				interact_label.text = "[长按 E 交换 " + w_name + "]"

func update_interaction_progress(progress: float):
	if interact_label and interact_label.visible:
		var bars = int(progress * 10)
		var empty = 10 - bars
		var bar_str = ""
		for i in range(bars):
			bar_str += "█"
		for i in range(empty):
			bar_str += "░"
		
		var lines = interact_label.text.split("\n")
		var base_prompt = lines[0]
		interact_label.text = base_prompt + "\n互动进度: [" + bar_str + "]"

func spawn_weapon_pickup(w_type: int, ammo: int, reserve: int, w_name: String, pos: Vector3):
	var pickup_scene = load("res://weapon/weapon_pickup.tscn")
	if pickup_scene:
		var pickup = pickup_scene.instantiate()
		pickup.weapon_type = w_type
		pickup.ammo = ammo
		pickup.reserve_ammo = reserve
		pickup.weapon_name = w_name
		pickup.global_position = pos
		add_child(pickup)

func _spawn_enemy_at_level_position():
	var r = randf()
	var enemy
	if r < 0.2:
		enemy = enemy_static_scene.instantiate()
	elif r < 0.6:
		enemy = enemy_melee_scene.instantiate()
	else:
		enemy = enemy_ranged_scene.instantiate()
		
	# Select a height level
	var rand_pos = Vector3.ZERO
	var h_lvl = randi() % 3
	if h_lvl == 0:
		# Ground level
		rand_pos = Vector3(randf_range(-35.0, 35.0), 0.5, randf_range(-35.0, 35.0))
	elif h_lvl == 1:
		# Balconies / Ledges
		var spots = [
			Vector3(-25.0, 6.5, 0.0),   # West ledge
			Vector3(25.0, 6.5, 0.0),    # East ledge
			Vector3(0.0, 8.5, -15.0),   # Central ledge 1
			Vector3(0.0, 16.5, -15.0),  # Central ledge 2
			Vector3(0.0, 6.5, 25.0)     # South ledge
		]
		rand_pos = spots[randi() % spots.size()] + Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))
	else:
		# Tower Roofs (Snipers!)
		var roofs = [
			Vector3(-25.0, 25.5, 0.0),  # West roof
			Vector3(25.0, 25.5, 0.0),   # East roof
			Vector3(0.0, 30.5, -15.0),  # Central roof
			Vector3(0.0, 20.5, 25.0)    # South roof
		]
		rand_pos = roofs[randi() % roofs.size()] + Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))
		
	# Protect player spawn point
	while rand_pos.distance_to(Vector3.ZERO) < 6.0:
		rand_pos.x += randf_range(-5.0, 5.0)
		rand_pos.z += randf_range(-5.0, 5.0)
		
	enemy.position = rand_pos
	add_child(enemy)

func _unhandled_input(event):
	var console = find_child("DevConsoleUI", true, false)
	var is_typing = console and console.visible and console.get("is_console_open")
	if not is_typing and event is InputEventKey and event.keycode == KEY_P and event.pressed and not event.is_echo():
		get_tree().reload_current_scene()

	if event is InputEventKey and event.keycode == KEY_F10 and event.pressed and not event.is_echo():
		enemies_paused = !enemies_paused
		var notice = Label.new()
		notice.text = "DEBUG: ENEMIES PAUSED" if enemies_paused else "DEBUG: ENEMIES ACTIVE"
		notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		notice.anchors_preset = Control.PRESET_CENTER
		notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
		notice.grow_vertical = Control.GROW_DIRECTION_BOTH
		var settings = LabelSettings.new()
		settings.font_size = 28
		settings.font_color = Color(1.0, 0.3, 0.3) if enemies_paused else Color(0.3, 1.0, 0.3)
		settings.outline_size = 6
		settings.outline_color = Color(0, 0, 0)
		notice.label_settings = settings
		
		if $UI:
			$UI.add_child(notice)
			var tween = create_tween()
			tween.tween_property(settings, "font_color:a", 0.0, 0.8)
			tween.parallel().tween_property(notice, "position:y", notice.position.y - 70.0, 0.8)
			tween.tween_callback(notice.queue_free)

func toggle_sniper_scope(show: bool):
	if $UI/SniperScope:
		$UI/SniperScope.visible = show
		$UI/SniperScope.queue_redraw()
	if $UI/Crosshair:
		$UI/Crosshair.visible = not show

func _process(delta):
	var console = find_child("DevConsoleUI", true, false)
	var is_typing = console and console.visible and console.get("is_console_open")
	if not is_typing and Input.is_key_pressed(KEY_P):
		get_tree().reload_current_scene()

func _spawn_test_elements(combiner: CSGCombiner3D):
	# === 1. SPAWN CHAIRS ===
	var chair_script = preload("res://main/chair.gd")
	var chair_positions = [
		Vector3(10.0, 0.0, 10.0),
		Vector3(12.0, 0.0, 10.0),
		Vector3(14.0, 0.0, 10.0)
	]
	
	# Light brown material for chairs
	var chair_mat = StandardMaterial3D.new()
	chair_mat.albedo_color = Color(0.65, 0.45, 0.3)
	chair_mat.roughness = 0.6
	
	for i in range(chair_positions.size()):
		var pos = chair_positions[i]
		var chair = StaticBody3D.new()
		chair.name = "Chair_" + str(i)
		chair.position = pos
		chair.set_script(chair_script)
		
		# Collision shape matching seat/backrest area
		var col = CollisionShape3D.new()
		var box_shape = BoxShape3D.new()
		box_shape.size = Vector3(0.7, 0.9, 0.7)
		col.shape = box_shape
		col.position = Vector3(0.0, 0.45, 0.0)
		chair.add_child(col)
		
		# Visuals: Seat
		var seat = MeshInstance3D.new()
		var seat_mesh = BoxMesh.new()
		seat_mesh.size = Vector3(0.6, 0.08, 0.6)
		seat.mesh = seat_mesh
		seat.material_override = chair_mat
		seat.position = Vector3(0.0, 0.4, 0.0)
		chair.add_child(seat)
		
		# Visuals: Backrest
		var back = MeshInstance3D.new()
		var back_mesh = BoxMesh.new()
		back_mesh.size = Vector3(0.6, 0.5, 0.08)
		back.mesh = back_mesh
		back.material_override = chair_mat
		back.position = Vector3(0.0, 0.65, -0.26)
		chair.add_child(back)
		
		# Visuals: Legs (4 pillars)
		var leg_height = 0.4
		var leg_offsets = [
			Vector3(-0.25, 0.2, -0.25),
			Vector3(0.25, 0.2, -0.25),
			Vector3(-0.25, 0.2, 0.25),
			Vector3(0.25, 0.2, 0.25)
		]
		for offset in leg_offsets:
			var leg = MeshInstance3D.new()
			var leg_mesh = BoxMesh.new()
			leg_mesh.size = Vector3(0.06, leg_height, 0.06)
			leg.mesh = leg_mesh
			leg.material_override = chair_mat
			leg.position = offset
			chair.add_child(leg)
			
		add_child(chair)

	# === 2. SPAWN WATER POOL ===
	# Pool outer border (CSG hollowed box)
	var pool_pos = Vector3(-12.0, 0.5, -12.0)
	var pool_size = Vector3(10.0, 1.0, 10.0)
	
	var outer_wall = CSGBox3D.new()
	outer_wall.position = pool_pos
	outer_wall.size = pool_size
	outer_wall.material = wall_mat
	combiner.add_child(outer_wall)
	
	var inner_hollow = CSGBox3D.new()
	inner_hollow.position = pool_pos + Vector3(0.0, 0.1, 0.0)
	inner_hollow.size = pool_size - Vector3(0.8, -0.2, 0.8)
	inner_hollow.operation = CSGShape3D.OPERATION_SUBTRACTION
	combiner.add_child(inner_hollow)
	
	# Water volume Area3D
	var water_area = Area3D.new()
	water_area.name = "WaterPoolArea"
	water_area.set_script(preload("res://main/water_pool.gd"))
	water_area.position = pool_pos + Vector3(0.0, 0.4, 0.0)
	
	var water_col = CollisionShape3D.new()
	var water_shape = BoxShape3D.new()
	water_shape.size = pool_size - Vector3(0.8, 0.0, 0.8)
	water_col.shape = water_shape
	water_area.add_child(water_col)
	
	var water_mesh = MeshInstance3D.new()
	var w_mesh = PlaneMesh.new()
	w_mesh.size = Vector2(water_shape.size.x, water_shape.size.z)
	water_mesh.mesh = w_mesh
	water_mesh.position = Vector3(0.0, 0.05, 0.0)
	
	var water_mat = StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.1, 0.5, 0.8, 0.6)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.15
	water_mat.metallic = 0.1
	water_mat.emission_enabled = true
	water_mat.emission = Color(0.05, 0.25, 0.4)
	water_mat.emission_energy_multiplier = 0.5
	water_mesh.material_override = water_mat
	
	water_area.add_child(water_mesh)
	add_child(water_area)
