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
var enemy_sniper_scene = preload("res://enemy/enemy_sniper.tscn")
var ammo_box_script = preload("res://weapon/ammo_box.gd")
var plot_heights = {}

# Pet systems config
var pets_spawned_count = 0
var pet_names = ["小飞侠 (Flyer)", "铁头娃 (Ironhead)", "火枪手 (Musketeer)", "神枪猫 (Kitty)", "迷你保镖 (Bodyguard)"]
var pet_models = [
	"res://external_assets/kenney_mini-characters/Models/FBX format/character-female-a.fbx",
	"res://external_assets/kenney_mini-characters/Models/FBX format/character-male-a.fbx",
	"res://external_assets/kenney_mini-characters/Models/FBX format/character-female-e.fbx",
	"res://external_assets/kenney_mini-characters/Models/FBX format/character-female-c.fbx",
	"res://external_assets/kenney_mini-characters/Models/FBX format/character-male-b.fbx"
]

# Wave survivor mode variables
var wave_current = 0
var wave_enemies_total = 0
var wave_enemies_spawned = 0
var wave_enemies_alive = 0
var wave_spawn_timer = 0.0
var wave_transition_timer = 3.0 # Starts wave 1 after 3 seconds intermission
var wave_state = "intermission"

var survivor_label: Label
var intermission_label: Label

# Building types in the kit
const BUILDING_TYPES = [
	"a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "q", "r", "s", "t", "u"
]

const HOUSE_SCALE = 10.0
const TREE_SCALE = 8.0
const FENCE_SCALE = 6.0

func _ready():
	add_to_group("suburban_parkour_map")
	_setup_environment()
	_spawn_player()
	_generate_suburban_level()
	update_ui()
	update_hp(100)
	update_interaction_prompt("", false)

func _setup_environment():
	if not has_node("DirectionalLight3D"):
		var sun = DirectionalLight3D.new()
		sun.name = "DirectionalLight3D"
		sun.light_color = Color(1.0, 0.95, 0.85)
		sun.light_energy = 1.4
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 120.0
		sun.directional_shadow_blend_splits = true
		sun.rotation_degrees = Vector3(-48, 38, 0)
		add_child(sun)
		
	if not has_node("WorldEnvironment"):
		var env = Environment.new()
		var sky_mat = ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.25, 0.55, 0.9)
		sky_mat.sky_horizon_color = Color(0.65, 0.8, 0.95)
		sky_mat.ground_bottom_color = Color(0.2, 0.25, 0.2)
		var sky = Sky.new()
		sky.sky_material = sky_mat
		env.sky = sky
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_color = Color(0.6, 0.75, 0.9)
		env.ambient_light_energy = 0.6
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
			player.position = Vector3(0.0, 1.5, 0.0)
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

	# Setup wave survivor HUD labels
	_setup_survivor_ui()
	_setup_intermission_ui()

	# Spawn initial weapons near center spawn
	spawn_weapon_pickup(3, 5, 15, "SNIPER", Vector3(0.0, 1.0, 6.0))
	spawn_weapon_pickup(4, 8, 24, "SHOTGUN", Vector3(-4.0, 1.0, 6.0))
	spawn_weapon_pickup(5, 0, 0, "GT-SWORD", Vector3(4.0, 1.0, 6.0))
	spawn_weapon_pickup(6, 0, 0, "GAUNTLET", Vector3(0.0, 1.0, -6.0))

	# Spawn ammo boxes at center spawn
	_spawn_ammo_box(Vector3(-2.0, 0.5, -6.0))
	_spawn_ammo_box(Vector3(2.0, 0.5, -6.0))

	# Spawn Fallout NPC in Suburban Plaza
	call_deferred("_spawn_suburban_npc")

func _spawn_suburban_npc():
	var npc_script = load("res://npc/npc_character.gd")
	if npc_script:
		var npc = CharacterBody3D.new()
		npc.name = "FalloutNPC_Victor"
		npc.set_script(npc_script)
		npc.npc_name = "黑市军火商 维克多"
		npc.npc_title = "【流浪商人】"
		npc.accent_color = Color(1.0, 0.6, 0.1)
		npc.initial_greeting = "嘿！欢迎来到郊区集市。这里有最新的战术芯片和高能电池，只要你出得起价格！"
		npc.global_position = Vector3(8.0, 0.5, -4.0)
		add_child(npc)


func _setup_survivor_ui():
	survivor_label = Label.new()
	survivor_label.name = "SurvivorLabel"
	survivor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	survivor_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	survivor_label.anchors_preset = Control.PRESET_TOP_LEFT
	survivor_label.offset_left = 20.0
	survivor_label.offset_top = 100.0
	survivor_label.offset_right = 400.0
	survivor_label.offset_bottom = 180.0
	
	var settings = LabelSettings.new()
	settings.font_size = 22
	settings.font_color = Color(1.0, 0.35, 0.35)
	settings.outline_size = 6
	settings.outline_color = Color(0, 0, 0)
	survivor_label.label_settings = settings
	$UI.add_child(survivor_label)

func _setup_intermission_ui():
	intermission_label = Label.new()
	intermission_label.name = "IntermissionLabel"
	intermission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intermission_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intermission_label.anchors_preset = Control.PRESET_CENTER
	intermission_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	intermission_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	intermission_label.visible = false
	
	var settings = LabelSettings.new()
	settings.font_size = 38
	settings.font_color = Color(1.0, 0.9, 0.1)
	settings.outline_size = 8
	settings.outline_color = Color(0, 0, 0)
	intermission_label.label_settings = settings
	$UI.add_child(intermission_label)

func _generate_suburban_level():
	# Vast lawn ground
	var lawn = CSGBox3D.new()
	lawn.size = Vector3(200.0, 1.0, 200.0)
	lawn.position = Vector3(0.0, -0.5, 0.0)
	lawn.use_collision = true
	var lawn_mat = StandardMaterial3D.new()
	lawn_mat.albedo_color = Color(0.2, 0.32, 0.18) # Deep grass green
	lawn_mat.roughness = 0.9
	lawn.material = lawn_mat
	add_child(lawn)

	# Main asphalt street (North-South)
	var main_street = CSGBox3D.new()
	main_street.size = Vector3(15.0, 1.05, 200.0)
	main_street.position = Vector3(0.0, -0.48, 0.0)
	main_street.use_collision = true
	var street_mat = StandardMaterial3D.new()
	street_mat.albedo_color = Color(0.12, 0.12, 0.14) # Asphalt gray
	street_mat.roughness = 0.8
	main_street.material = street_mat
	add_child(main_street)

	# Side asphalt street (East-West)
	var side_street = CSGBox3D.new()
	side_street.size = Vector3(200.0, 1.05, 15.0)
	side_street.position = Vector3(0.0, -0.48, 0.0)
	side_street.use_collision = true
	side_street.material = street_mat
	add_child(side_street)

	# Create structured neighborhood houses (in 4 quadrants, extremely dense 3x3 layout)
	var quad_offsets = [
		Vector2(-48.5, -48.5), # Top-Left
		Vector2(48.5, -48.5),  # Top-Right
		Vector2(-48.5, 48.5),  # Bottom-Left
		Vector2(48.5, 48.5)    # Bottom-Right
	]

	plot_heights.clear()

	for q_idx in range(quad_offsets.size()):
		var base_offset = quad_offsets[q_idx]
		
		# In each quadrant, spawn a 3x3 cluster of houses
		for row in range(3):
			for col in range(3):
				var h_x = base_offset.x + (col - 1) * 27.0
				var h_z = base_offset.y + (row - 1) * 27.0
				
				# Generate yard base platform (size is 26.0, leaving 1.0 gap between adjacent yards)
				var yard = CSGBox3D.new()
				yard.size = Vector3(26.0, 1.02, 26.0)
				yard.position = Vector3(h_x, -0.49, h_z)
				yard.use_collision = true
				var yard_mat = StandardMaterial3D.new()
				yard_mat.albedo_color = Color(0.24, 0.38, 0.22)
				yard_mat.roughness = 0.85
				yard.material = yard_mat
				add_child(yard)
				
				# Determine logical house rotation based on distance to roads
				var rot_y = 0.0
				if abs(h_x) < abs(h_z):
					# Closer to main N-S road, face East or West
					if h_x > 0:
						rot_y = PI / 2.0 # Face West
					else:
						rot_y = -PI / 2.0 # Face East
				else:
					# Closer to side E-W road, face North or South
					if h_z > 0:
						rot_y = 0.0 # Face North
					else:
						rot_y = PI # Face South
				
				# Spawn exactly ONE single-story building
				var type_char = BUILDING_TYPES[randi() % BUILDING_TYPES.size()]
				var glb_path = "res://external_assets/kenney_city-kit-suburban_20/Models/GLB format/building-type-" + type_char + ".glb"
				
				var roof_y = 0.0
				if ResourceLoader.exists(glb_path):
					var scene = load(glb_path)
					if scene:
						var inst = scene.instantiate()
						inst.scale = Vector3(HOUSE_SCALE, HOUSE_SCALE, HOUSE_SCALE)
						
						var local_h = get_glb_local_height(inst)
						roof_y = local_h * HOUSE_SCALE
						
						inst.position = Vector3(h_x, 0.0, h_z)
						inst.rotation.y = rot_y
						
						add_child(inst)
						_create_collisions_for_glb(inst)
				
				# Save height of roof for spawning rewards and enemies
				plot_heights[Vector2(h_x, h_z)] = roof_y

				# Spawn weapon pickup on top of the roof (with 25% chance for loot variety)
				if randf() < 0.25:
					var random_w = [3, 4, 5, 6][randi() % 4]
					var w_names = ["SNIPER", "SHOTGUN", "GT-SWORD", "GAUNTLET"]
					spawn_weapon_pickup(random_w, 10, 30, w_names[random_w - 3], Vector3(h_x, roof_y + 0.5, h_z))

				# Spawn fences around the yard borders (excluding front edge)
				_spawn_yard_fences(h_x, h_z, rot_y)
				
				# Spawn trees in the yard corners
				_spawn_yard_trees(h_x, h_z)
				
				# Spawn driveway/path connecting house to street
				_spawn_driveway(h_x, h_z, rot_y)

func _spawn_driveway(hx: float, hz: float, facing_rot: float):
	var path_short = "res://kenney_city-kit-suburban_20/Models/GLB format/driveway-short.glb"
	if ResourceLoader.exists(path_short):
		var scene = load(path_short)
		if scene:
			var inst = scene.instantiate()
			inst.scale = Vector3(HOUSE_SCALE, HOUSE_SCALE, HOUSE_SCALE)
			inst.rotation.y = facing_rot
			
			# Position offset in front of the house
			var offset = Vector3(0, 0, -8.0).rotated(Vector3.UP, facing_rot)
			inst.position = Vector3(hx, 0.0, hz) + offset
			
			add_child(inst)
			_create_collisions_for_glb(inst)

func _spawn_yard_fences(hx: float, hz: float, facing_rot: float):
	var fence_path = "res://kenney_city-kit-suburban_20/Models/GLB format/fence.glb"
	if not ResourceLoader.exists(fence_path):
		return
		
	var fence_scene = load(fence_path)
	if not fence_scene:
		return

	# Place fences along perimeter depending on where the house is facing
	var left_side = Vector3(-12.0, 0.0, 0.0).rotated(Vector3.UP, facing_rot)
	var right_side = Vector3(12.0, 0.0, 0.0).rotated(Vector3.UP, facing_rot)
	var back_side = Vector3(0.0, 0.0, 12.0).rotated(Vector3.UP, facing_rot)
	
	# Spawn left fences
	for offset_z in [-8.0, 0.0, 8.0]:
		var inst = fence_scene.instantiate()
		inst.scale = Vector3(FENCE_SCALE, FENCE_SCALE, FENCE_SCALE)
		inst.position = Vector3(hx, 0.0, hz) + left_side + Vector3(0.0, 0.0, offset_z).rotated(Vector3.UP, facing_rot)
		inst.rotation.y = facing_rot + PI/2.0
		add_child(inst)
		_create_collisions_for_glb(inst)
		
	# Spawn right fences
	for offset_z in [-8.0, 0.0, 8.0]:
		var inst = fence_scene.instantiate()
		inst.scale = Vector3(FENCE_SCALE, FENCE_SCALE, FENCE_SCALE)
		inst.position = Vector3(hx, 0.0, hz) + right_side + Vector3(0.0, 0.0, offset_z).rotated(Vector3.UP, facing_rot)
		inst.rotation.y = facing_rot + PI/2.0
		add_child(inst)
		_create_collisions_for_glb(inst)
		
	# Spawn back fences
	for offset_x in [-8.0, 0.0, 8.0]:
		var inst = fence_scene.instantiate()
		inst.scale = Vector3(FENCE_SCALE, FENCE_SCALE, FENCE_SCALE)
		inst.position = Vector3(hx, 0.0, hz) + back_side + Vector3(offset_x, 0.0, 0.0).rotated(Vector3.UP, facing_rot)
		inst.rotation.y = facing_rot
		add_child(inst)
		_create_collisions_for_glb(inst)

func _spawn_yard_trees(hx: float, hz: float):
	var tree_paths = [
		"res://kenney_city-kit-suburban_20/Models/GLB format/tree-large.glb",
		"res://kenney_city-kit-suburban_20/Models/GLB format/tree-small.glb"
	]
	var path = tree_paths[randi() % tree_paths.size()]
	if not ResourceLoader.exists(path):
		return
		
	var tree_scene = load(path)
	if not tree_scene:
		return
		
	var inst = tree_scene.instantiate()
	inst.scale = Vector3(TREE_SCALE, TREE_SCALE, TREE_SCALE)
	# Position in back corner of the yard
	var offset_x = [-10.0, 10.0][randi() % 2]
	var offset_z = 10.0
	inst.position = Vector3(hx + offset_x, 0.0, hz + offset_z)
	add_child(inst)
	_create_collisions_for_glb(inst)

func get_glb_local_height(node: Node) -> float:
	var height = 0.0
	for child in node.get_children():
		if child is MeshInstance3D:
			var aabb = child.get_aabb()
			height = maxf(height, aabb.size.y)
		elif child.get_child_count() > 0:
			height = maxf(height, get_glb_local_height(child))
	# Fallback if height not resolved
	return height if height > 0.05 else 0.8

func _create_collisions_for_glb(node: Node):
	if node is MeshInstance3D:
		var static_body = StaticBody3D.new()
		static_body.collision_layer = 1 # Static environment
		node.add_child(static_body)
		
		var collision_shape = CollisionShape3D.new()
		collision_shape.shape = node.mesh.create_trimesh_shape()
		static_body.add_child(collision_shape)
		
	for child in node.get_children():
		_create_collisions_for_glb(child)

func _spawn_ammo_box(pos: Vector3):
	var ammo_box = StaticBody3D.new()
	ammo_box.set_script(ammo_box_script)
	ammo_box.global_position = pos
	add_child(ammo_box)

func add_score(amount):
	score += amount
	update_ui()
	# Decrement active enemy counter for wave tracking
	if wave_state == "fighting" or wave_state == "spawning":
		wave_enemies_alive = max(wave_enemies_alive - 1, 0)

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
	var is_sniper = false
	
	# 25% chance to spawn a rooftop sniper if we have generated plots
	if randf() < 0.25 and not plot_heights.is_empty():
		is_sniper = true
		enemy = enemy_sniper_scene.instantiate()
	else:
		# Scale active enemy types dynamically with waves
		var ranged_chance = clampf(0.3 + (wave_current * 0.05), 0.1, 0.7)
		if r < ranged_chance:
			enemy = enemy_ranged_scene.instantiate()
		else:
			enemy = enemy_melee_scene.instantiate()
		
	# Select spawn position: Rooftops for snipers, Streets for mobile combatants
	var rand_pos = Vector3.ZERO
	if is_sniper:
		var keys = plot_heights.keys()
		var rand_key = keys[randi() % keys.size()]
		var roof_y = plot_heights[rand_key]
		rand_pos = Vector3(rand_key.x, roof_y + 0.5, rand_key.y)
	else:
		# The N-S street is X from -5.0 to 5.0, Z from -90.0 to 90.0
		# The E-W street is Z from -5.0 to 5.0, X from -90.0 to 90.0
		if randf() < 0.5:
			# Spawn on North-South street
			var sx = randf_range(-5.0, 5.0)
			var sz = randf_range(-90.0, 90.0)
			rand_pos = Vector3(sx, 0.5, sz)
		else:
			# Spawn on East-West street
			var sx = randf_range(-90.0, 90.0)
			var sz = randf_range(-5.0, 5.0)
			rand_pos = Vector3(sx, 0.5, sz)
		
	# Protect player spawn point
	var player = get_tree().get_first_node_in_group("Player")
	var protect_pos = player.global_position if player else Vector3.ZERO
	while rand_pos.distance_to(protect_pos) < 15.0:
		if is_sniper:
			var keys = plot_heights.keys()
			var rand_key = keys[randi() % keys.size()]
			var roof_y = plot_heights[rand_key]
			rand_pos = Vector3(rand_key.x, roof_y + 0.5, rand_key.y)
		else:
			rand_pos.x += randf_range(-10.0, 10.0)
			rand_pos.z += randf_range(-10.0, 10.0)
		
	enemy.position = rand_pos
	add_child(enemy)
	
	# Add HUD distance wallhack marker above enemy head!
	var marker = Label3D.new()
	marker.name = "EnemyIndicator"
	marker.text = "🔴 0m"
	marker.billboard = StandardMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true # DRAW ON TOP of houses/walls!
	marker.modulate = Color(1.0, 0.15, 0.15) # Neon Red
	marker.outline_modulate = Color(0.0, 0.0, 0.0)
	marker.font_size = 60
	marker.position = Vector3(0.0, 2.5, 0.0)
	enemy.add_child(marker)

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
		return
		
	# Wave survivor state machine
	match wave_state:
		"intermission":
			wave_transition_timer -= delta
			if wave_transition_timer <= 0.0:
				# Start next wave
				wave_state = "spawning"
				wave_current += 1
				wave_enemies_total = 6 + wave_current * 5
				wave_enemies_spawned = 0
				wave_enemies_alive = 0
				wave_spawn_timer = 0.0
				
				if intermission_label:
					intermission_label.visible = false
					
				# Flashing wave start announcement
				var notice = Label.new()
				notice.text = "第 " + str(wave_current) + " 波 敌人开始逼近！"
				notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				notice.anchors_preset = Control.PRESET_CENTER
				notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
				notice.grow_vertical = Control.GROW_DIRECTION_BOTH
				var settings = LabelSettings.new()
				settings.font_size = 36
				settings.font_color = Color(1.0, 0.2, 0.2)
				settings.outline_size = 8
				settings.outline_color = Color(0, 0, 0)
				notice.label_settings = settings
				if $UI:
					$UI.add_child(notice)
					var t = create_tween()
					t.tween_property(settings, "font_color:a", 0.0, 1.5)
					t.tween_callback(notice.queue_free)
			else:
				if intermission_label:
					intermission_label.visible = true
					intermission_label.text = "战斗整备中\n下一波敌人即将于 " + "%.1f" % wave_transition_timer + " 秒后抵达"
					
		"spawning":
			wave_spawn_timer += delta
			if wave_spawn_timer >= 0.6:
				wave_spawn_timer = 0.0
				if wave_enemies_spawned < wave_enemies_total:
					_spawn_enemy_at_level_position()
					wave_enemies_spawned += 1
					wave_enemies_alive += 1
				else:
					wave_state = "fighting"
					
		"fighting":
			if wave_enemies_alive <= 0:
				# Wave cleared!
				wave_state = "intermission"
				wave_transition_timer = 5.0
				
				# Spawn pet every 5 waves
				if wave_current > 0 and wave_current % 5 == 0:
					_grant_pet()
				
				# Flashing wave cleared announcement
				var notice = Label.new()
				notice.text = "第 " + str(wave_current) + " 波 歼灭完成！"
				notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				notice.anchors_preset = Control.PRESET_CENTER
				notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
				notice.grow_vertical = Control.GROW_DIRECTION_BOTH
				var settings = LabelSettings.new()
				settings.font_size = 36
				settings.font_color = Color(0.2, 1.0, 0.2)
				settings.outline_size = 8
				settings.outline_color = Color(0, 0, 0)
				notice.label_settings = settings
				if $UI:
					$UI.add_child(notice)
					var t = create_tween()
					t.tween_property(settings, "font_color:a", 0.0, 1.5)
					t.tween_callback(notice.queue_free)
					
	# Update active wave status display
	if survivor_label:
		if wave_state == "intermission":
			survivor_label.text = "当前波次: 第 " + str(wave_current) + " 波\n下一波即将到来"
		else:
			survivor_label.text = "当前波次: 第 " + str(wave_current) + " 波\n存活敌军数量: " + str(wave_enemies_alive)
			
	# Update distance on markers
	var player = get_tree().get_first_node_in_group("Player")
	if player:
		var enemies = get_tree().get_nodes_in_group("Enemy")
		for enemy in enemies:
			if is_instance_valid(enemy) and enemy is Node3D:
				var indicator = enemy.find_child("EnemyIndicator", true, false)
				if indicator and indicator is Label3D:
					var dist = int(enemy.global_position.distance_to(player.global_position))
					indicator.text = "🎯 " + str(dist) + "m"

func _grant_pet():
	var pet_scene = load("res://player/pet.tscn")
	if not pet_scene:
		return
	var pet = pet_scene.instantiate()
	
	var idx = pets_spawned_count % pet_names.size()
	pet.pet_name = pet_names[idx]
	pet.model_path = pet_models[idx]
	
	# Customize attributes based on index
	if idx == 0:
		pet.follow_speed = 5.0
		pet.attack_cooldown = 1.2
		pet.attack_damage = 12
	elif idx == 1:
		pet.follow_speed = 5.5
		pet.attack_cooldown = 1.0
		pet.attack_damage = 15
	else:
		pet.follow_speed = 5.2
		pet.attack_cooldown = 0.8
		pet.attack_damage = 10
		
	pets_spawned_count += 1
	
	var p_node = get_tree().get_first_node_in_group("Player")
	if p_node:
		pet.position = p_node.position + Vector3(randf_range(-1.5, 1.5), 0.5, randf_range(-1.5, 1.5))
	else:
		pet.position = Vector3(0, 0.5, 0)
		
	add_child(pet)
	_show_pet_notice("🎉 获得宠物: " + pet.pet_name + "！将在战斗中协助您！")

func show_pet_death_notice(pet_name: String):
	_show_pet_notice("⚠️ 您的宠物 [" + pet_name + "] 已阵亡！", Color(1.0, 0.2, 0.2))

func _show_pet_notice(text: String, color: Color = Color(1.0, 0.8, 0.2)):
	var notice = Label.new()
	notice.text = text
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice.anchors_preset = Control.PRESET_TOP_WIDE
	notice.position.y = 80.0
	
	var settings = LabelSettings.new()
	settings.font_size = 28
	settings.font_color = color
	settings.outline_size = 6
	settings.outline_color = Color(0, 0, 0)
	notice.label_settings = settings
	
	if $UI:
		$UI.add_child(notice)
		var t = create_tween()
		t.tween_property(settings, "font_color:a", 0.0, 3.5)
		t.tween_callback(notice.queue_free)
