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

const SCI_FI_ASSET_ROOT := "res://external_assets/kenney_online/space_station/Models/GLB format/"

var _sci_fi_parent: Node3D
var _metal_dark: StandardMaterial3D
var _metal_mid: StandardMaterial3D
var _cover_mat: StandardMaterial3D
var _cyan_emissive: StandardMaterial3D
var _amber_emissive: StandardMaterial3D

func _ready():
	_apply_sci_fi_render_profile()
	_build_sci_fi_arena()
	update_ui()
	update_hp(100)
	update_interaction_prompt("", false)
	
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
	
	# Spawn 6 starting enemies of mixed types
	for i in range(6):
		spawn_enemy_at_random_position()
		
	# Spawn NPC Wasteland Mechanic
	call_deferred("spawn_npc", Vector3(-3.0, 0.0, 3.0))

	# Spawn default weapon pickups around player spawn point
	call_deferred("spawn_weapon_pickup", 0, 30, 120, "RIFLE", Vector3(0.0, 0.2, -2.5))
	call_deferred("spawn_weapon_pickup", 3, 5, 15, "SNIPER", Vector3(1.5, 0.2, 1.0))
	call_deferred("spawn_weapon_pickup", 4, 8, 24, "SHOTGUN", Vector3(-1.5, 0.2, 1.0))
	call_deferred("spawn_weapon_pickup", 5, 0, 0, "GT-SWORD", Vector3(0.0, 0.2, 2.0))
	call_deferred("spawn_weapon_pickup", 6, 0, 0, "GAUNTLET", Vector3(2.5, 0.2, 2.0))

	# Assign Obstacles to Cover group for Smart Cover AI
	var obs1 = get_node_or_null("Obstacle1")
	if obs1:
		obs1.add_to_group("Cover")
	var obs2 = get_node_or_null("Obstacle2")
	if obs2:
		obs2.add_to_group("Cover")
	for parkour_obs in ["ObstacleParkourA", "ObstacleParkourB", "ObstacleParkourC"]:
		var p_obs = get_node_or_null(parkour_obs)
		if p_obs:
			p_obs.add_to_group("Cover")
		
	# Spawn 3 static target dummies in the Shooting Range (Z = 30)
	for i in range(3):
		var dummy = enemy_static_scene.instantiate()
		dummy.position = Vector3(-4.0 + i * 4.0, 0.0, 30.0)
		dummy.name = "Dummy_" + str(i)
		call_deferred("add_child", dummy)
		
	# Spawn a Drivable Tactical Vehicle near player spawn (6, 0.2, 5)
	call_deferred("spawn_drivable_car", Vector3(6.0, 0.2, 5.0))

func spawn_npc(pos: Vector3):
	var NpcScript = load("res://npc/npc_character.gd")
	if NpcScript:
		var npc = CharacterBody3D.new()
		npc.set_script(NpcScript)
		npc.name = "WastelandMechanicNPC"
		npc.position = pos
		add_child(npc)

func spawn_drivable_car(pos: Vector3):
	var CarScript = load("res://vehicle/drivable_car.gd")
	if CarScript:
		var car = CharacterBody3D.new()
		car.set_script(CarScript)
		car.position = pos
		add_child(car)

var _respawn_timer: float = 0.0

func _process(delta: float):
	var console = find_child("DevConsoleUI", true, false)
	var is_console_typing = console and console.visible and console.get("is_console_open")
	if not is_console_typing and Input.is_key_pressed(KEY_P):
		get_tree().reload_current_scene()
		
	_respawn_timer += delta
	if _respawn_timer >= 2.5:
		_respawn_timer = 0.0
		var enemies = get_tree().get_nodes_in_group("Enemy")
		if enemies.size() == 0:
			enemies = get_tree().get_nodes_in_group("enemies")
		if enemies.size() < 6:
			spawn_enemy_at_random_position()

func add_score(amount):
	score += amount
	update_ui()
	# Spawn a replacement enemy
	call_deferred("spawn_enemy_at_random_position")

func update_ui():
	if score_label:
		score_label.text = "TACTICAL SCORE: " + str(score)

func update_hp(amount):
	if hp_label:
		hp_label.text = "HP: " + str(amount) + " / 100"

func update_weapon_ui(w_name: String, ammo: int, reserve: int):
	if weapon_label:
		if ammo == -1 or (ammo == 0 and reserve == 0):
			weapon_label.text = w_name + " | --"
		elif reserve == 0:
			weapon_label.text = w_name + " | x" + str(ammo)
		else:
			weapon_label.text = w_name + " | " + str(ammo) + " / " + str(reserve)

func update_interaction_prompt(w_name: String, show: bool):
	if interact_label:
		interact_label.visible = show
		if show:
			interact_label.text = "[Hold E] swap to " + w_name

func update_interaction_progress(progress: float):
	if interact_label and interact_label.visible:
		var bars = int(progress * 10)
		var empty = 10 - bars
		var bar_str = ""
		for i in range(bars):
			bar_str += "#"
		for i in range(empty):
			bar_str += "-"
		var lines = interact_label.text.split("\n")
		var base_prompt = lines[0]
		interact_label.text = base_prompt + "\nSwap progress: [" + bar_str + "]"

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

func spawn_enemy_at_random_position():
	var r = randf()
	var new_enemy
	if r < 0.3:
		new_enemy = enemy_static_scene.instantiate()
	elif r < 0.65:
		new_enemy = enemy_melee_scene.instantiate()
	else:
		new_enemy = enemy_ranged_scene.instantiate()
		
	# Spawn within -12 to 12 range on X and Z axis
	var x = randf_range(-12.0, 12.0)
	var z = randf_range(-12.0, 12.0)
	while Vector2(x, z).length() < 5.0:
		x = randf_range(-12.0, 12.0)
		z = randf_range(-12.0, 12.0)
	
	new_enemy.position = Vector3(x, 0.0, z)
	add_child(new_enemy)

func _apply_sci_fi_render_profile():
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.32, 0.36, 0.42)
	floor_mat.roughness = 0.55
	floor_mat.metallic = 0.15
	
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.45, 0.50, 0.58)
	wall_mat.roughness = 0.45
	wall_mat.metallic = 0.25
	
	var world_env := get_node_or_null("WorldEnvironment")
	if world_env:
		if not world_env.environment:
			world_env.environment = Environment.new()
		var env: Environment = world_env.environment
		var sky_mat = ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.2, 0.52, 0.88)
		sky_mat.sky_horizon_color = Color(0.65, 0.8, 0.95)
		sky_mat.ground_bottom_color = Color(0.2, 0.25, 0.3)
		var sky = Sky.new()
		sky.sky_material = sky_mat
		env.sky = sky
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_color = Color(0.6, 0.75, 0.9)
		env.ambient_light_energy = 0.85
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.glow_enabled = true
		env.glow_intensity = 0.5
		env.ssao_enabled = true
		env.ssao_radius = 1.6
		env.ssao_intensity = 2.4
		env.ssao_power = 1.5
		env.ssr_enabled = true
	
	var sun := get_node_or_null("DirectionalLight3D")
	if not sun:
		sun = DirectionalLight3D.new()
		sun.name = "DirectionalLight3D"
		add_child(sun)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_blend_splits = true
	sun.rotation_degrees = Vector3(-48, 38, 0)
	
	for node in get_children():
		if node is CSGBox3D:
			node.material = floor_mat if node.name == "Floor" else wall_mat

func _build_sci_fi_arena():
	pass

func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat

func _make_emissive_mat(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

func _add_asset(file_name: String, pos: Vector3, rot_y: float = 0.0, scale_value: float = 1.0) -> Node3D:
	var path := SCI_FI_ASSET_ROOT + file_name
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path)
	if scene == null:
		return null
	var instance: Node3D = scene.instantiate()
	instance.position = pos
	instance.rotation_degrees.y = rot_y
	instance.scale = Vector3.ONE * scale_value
	_sci_fi_parent.add_child(instance)
	return instance

func _build_floor_panels():
	for x in range(-5, 6):
		for z in range(-5, 6):
			var panel := _add_asset("floor-panel.glb", Vector3(x * 4.0, 0.015, z * 4.0), 0.0, 2.0)
			if panel:
				panel.rotation_degrees.y = 90.0 if (x + z) % 2 == 0 else 0.0
	for x in [-18.0, -10.0, -2.0, 6.0, 14.0]:
		_add_asset("floor-detail.glb", Vector3(x, 0.04, -22.0), 90.0, 2.0)
		_add_asset("floor-detail.glb", Vector3(x, 0.04, 22.0), 90.0, 2.0)

func _build_corridor_walls():
	for x in range(-10, 11, 2):
		_add_asset("wall.glb", Vector3(x * 4.0, 0.0, -43.8), 0.0, 2.0)
		_add_asset("wall-window.glb", Vector3(x * 4.0, 0.0, 43.8), 180.0, 2.0)
	for z in range(-10, 11, 2):
		_add_asset("wall-detail.glb", Vector3(-43.8, 0.0, z * 4.0), 90.0, 2.0)
		_add_asset("wall-pillar.glb", Vector3(43.8, 0.0, z * 4.0), -90.0, 2.0)
	_add_asset("door-double-closed.glb", Vector3(0.0, 0.0, -43.4), 0.0, 2.3)
	_add_asset("door-double.glb", Vector3(0.0, 0.0, 43.4), 180.0, 2.3)
	for p in [Vector3(-16, 0, -15), Vector3(16, 0, -15), Vector3(-16, 0, 15), Vector3(16, 0, 15)]:
		_add_asset("wall-corner.glb", p, 45.0, 1.6)

func _build_cover_and_props():
	var cover_layout := [
		["structure-barrier-high.glb", Vector3(-5, 0, -5), 18.0, 1.9],
		["container-wide.glb", Vector3(6, 0, 4), -12.0, 1.8],
		["container-tall.glb", Vector3(-9, 0, 7), 26.0, 1.5],
		["structure-barrier.glb", Vector3(8, 0, -8), -20.0, 2.2],
		["container-flat-open.glb", Vector3(0, 0, -13), 0.0, 2.0],
		["container.glb", Vector3(-13, 0, -1), 90.0, 1.6],
		["container.glb", Vector3(13, 0, 1), 90.0, 1.6],
	]
	for item in cover_layout:
		var node := _add_asset(item[0], item[1], item[2], item[3])
		if node:
			node.add_to_group("Cover")
	
	for p in [Vector3(-18, 0, -25), Vector3(-8, 0, -27), Vector3(9, 0, -27), Vector3(19, 0, -24)]:
		_add_asset("computer-wide.glb", p, 180.0, 1.35)
	for p in [Vector3(-24, 0, 10), Vector3(24, 0, -10)]:
		_add_asset("display-wall-wide.glb", p, 90.0 if p.x < 0 else -90.0, 1.8)
	for p in [Vector3(-24, 0, -24), Vector3(24, 0, 24), Vector3(27, 0, -25), Vector3(-27, 0, 24)]:
		_add_asset("pipe-ring-colored.glb", p, 0.0, 1.6)

func _build_lighting_rig():
	for i in range(7):
		var z := -30.0 + i * 10.0
		_add_light_strip(Vector3(-28.0, 3.2, z), Vector3(0.35, 0.06, 2.8), _cyan_emissive)
		_add_light_strip(Vector3(28.0, 3.2, z), Vector3(0.35, 0.06, 2.8), _cyan_emissive)
	for p in [Vector3(-10, 2.2, -10), Vector3(10, 2.2, -10), Vector3(-10, 2.2, 10), Vector3(10, 2.2, 10)]:
		var light := OmniLight3D.new()
		light.position = p
		light.light_color = Color(0.1, 0.65, 1.0)
		light.light_energy = 1.6
		light.omni_range = 13.0
		_sci_fi_parent.add_child(light)

func _add_light_strip(pos: Vector3, size: Vector3, mat: Material):
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	_sci_fi_parent.add_child(mesh_inst)
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(0.08, 0.62, 1.0)
	light.light_energy = 0.9
	light.omni_range = 7.0
	_sci_fi_parent.add_child(light)

func _build_hangar_backdrop():
	_add_asset("table-display-planet.glb", Vector3(0.0, 0.0, -31.0), 180.0, 1.6)
	_add_asset("stairs-ramp.glb", Vector3(30.0, 0.0, -22.0), 90.0, 1.8)
	_add_asset("stairs-ramp.glb", Vector3(-30.0, 0.0, 22.0), -90.0, 1.8)
	_add_light_strip(Vector3(0.0, 1.15, -30.0), Vector3(7.0, 0.08, 0.08), _amber_emissive)

func _restyle_hud():
	if score_label:
		score_label.text = "TACTICAL SCORE: 0"
	if instruction_label:
		instruction_label.text = "WASD move\nMouse aim\nLMB / RMB fire / aim\nQ / E shoulder lean\nDouble Shift dash\nR reload\n1 / 2 / 3 switch weapons\nU map selector\nESC mouse capture"
		instruction_label.modulate = Color(0.72, 0.88, 1.0, 0.72)
	if weapon_label:
		weapon_label.modulate = Color(0.55, 0.9, 1.0, 1.0)

func _unhandled_input(event):
	# F10 toggle to pause enemies
	if event is InputEventKey and event.keycode == KEY_F10 and event.pressed and not event.is_echo():
		enemies_paused = !enemies_paused
		
		# Show floating visual notice on HUD
		var crit_label = Label.new()
		crit_label.text = "DEBUG: ENEMIES PAUSED" if enemies_paused else "DEBUG: ENEMIES ACTIVE"
		crit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		crit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		crit_label.anchors_preset = Control.PRESET_CENTER
		crit_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		crit_label.grow_vertical = Control.GROW_DIRECTION_BOTH
		
		var settings = LabelSettings.new()
		settings.font_size = 28
		settings.font_color = Color(1.0, 0.3, 0.3) if enemies_paused else Color(0.3, 1.0, 0.3)
		settings.outline_size = 6
		settings.outline_color = Color(0, 0, 0)
		crit_label.label_settings = settings
		
		if $UI:
			$UI.add_child(crit_label)
			var tween = create_tween()
			tween.tween_property(settings, "font_color:a", 0.0, 0.8)
			tween.parallel().tween_property(crit_label, "position:y", crit_label.position.y - 70.0, 0.8)
			tween.tween_callback(crit_label.queue_free)

func toggle_sniper_scope(show: bool):
	if $UI/SniperScope:
		$UI/SniperScope.visible = show
		$UI/SniperScope.queue_redraw()
	if $UI/Crosshair:
		$UI/Crosshair.visible = not show
