extends CharacterBody3D

# Master Player Controller (Component Orchestrator)
@onready var ray_cast = $CameraPivot/SpringArm3D/Camera3D/RayCast3D if has_node("CameraPivot/SpringArm3D/Camera3D/RayCast3D") else null

var health: int = 100
var max_health: int = 100
var stamina: float = 100.0
var max_stamina: float = 100.0
var momentum: float = 100.0
var max_momentum: float = 100.0
var gauntlet_shield: float = 0.0
var player_level: int = 1

# Sub-component instances
var visuals = null
var camera_rig = null
var movement = null
var parkour = null
var abilities = null
var combat = null

func _ready():
	_init_sub_components()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	call_deferred("_setup_ui")

func _init_sub_components():
	var vis_script = load("res://player/player_visuals.gd")
	if vis_script:
		visuals = Node.new()
		visuals.name = "Visuals"
		visuals.set_script(vis_script)
		add_child(visuals)
		visuals.setup(self)

	var cam_script = load("res://player/player_camera.gd")
	if cam_script:
		camera_rig = Node.new()
		camera_rig.name = "CameraRig"
		camera_rig.set_script(cam_script)
		add_child(camera_rig)
		camera_rig.setup(self)

	var move_script = load("res://player/player_movement.gd")
	if move_script:
		movement = Node.new()
		movement.name = "Movement"
		movement.set_script(move_script)
		add_child(movement)
		movement.setup(self)

	var parkour_script = load("res://player/player_parkour.gd")
	if parkour_script:
		parkour = Node.new()
		parkour.name = "Parkour"
		parkour.set_script(parkour_script)
		add_child(parkour)
		parkour.setup(self)

	var ability_script = load("res://player/player_abilities.gd")
	if ability_script:
		abilities = Node.new()
		abilities.name = "Abilities"
		abilities.set_script(ability_script)
		add_child(abilities)
		abilities.setup(self)

	var combat_script = load("res://player/player_combat.gd")
	if combat_script:
		combat = Node.new()
		combat.name = "Combat"
		combat.set_script(combat_script)
		add_child(combat)
		combat.setup(self)

func _unhandled_input(event):
	if camera_rig:
		camera_rig.process_mouse_input(event)
		
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_C and abilities:
			abilities.fire_grapple()
		elif event.keycode == KEY_F and abilities:
			abilities.execute_stealth_takedown()
		elif event.keycode == KEY_1 and combat:
			combat.switch_slot(0)
		elif event.keycode == KEY_2 and combat:
			combat.switch_slot(1)
		elif event.keycode == KEY_3 and combat:
			combat.switch_slot(2)

func _physics_process(delta):
	var is_aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var active_w = combat.get_active_weapon_type() if combat else -1
	
	if abilities and abilities.is_grappling:
		abilities.process_grapple(delta)
		if camera_rig:
			camera_rig.update_camera(delta, is_aiming, false, false, active_w)
		return

	if movement:
		var move_res = movement.process_movement(delta, is_aiming)
		var is_sprinting = move_res.get("is_sprinting", false)
		var is_sliding = parkour.is_sliding if parkour else false
		
		if camera_rig:
			camera_rig.update_camera(delta, is_aiming, is_sprinting, is_sliding, active_w)

	if parkour:
		parkour.update_parkour(delta)
		
	if combat:
		combat.update_combat(delta)

	move_and_slide()

func _setup_ui():
	var ui_canvas = get_tree().current_scene.get_node_or_null("UI") if get_tree().current_scene else null
	if ui_canvas:
		var perk_script = load("res://ui/perk_selection_ui.gd")
		if perk_script and not ui_canvas.has_node("PerkSelectionUI"):
			var perk_ui = Control.new()
			perk_ui.name = "PerkSelectionUI"
			perk_ui.set_script(perk_script)
			ui_canvas.add_child(perk_ui)
			
		var stealth_script = load("res://ui/stealth_hud_meter.gd")
		if stealth_script and not ui_canvas.has_node("StealthHUDMeter"):
			var stealth_ui = Control.new()
			stealth_ui.name = "StealthHUDMeter"
			stealth_ui.set_script(stealth_script)
			ui_canvas.add_child(stealth_ui)

func show_status_indicator(status_text: String, text_color: Color):
	var status_label = Label.new()
	status_label.text = status_text
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.anchors_preset = Control.PRESET_CENTER
	
	var settings = LabelSettings.new()
	settings.font_size = 24
	settings.font_color = text_color
	settings.outline_size = 6
	settings.outline_color = Color(0.0, 0.0, 0.0)
	status_label.label_settings = settings
	
	var main = get_tree().current_scene
	if main:
		var ui = main.get_node_or_null("UI")
		if ui:
			ui.add_child(status_label)
			var tween = create_tween()
			tween.tween_property(settings, "font_color:a", 0.0, 0.8)
			tween.parallel().tween_property(status_label, "position:y", status_label.position.y - 70.0, 0.8)
			tween.tween_callback(status_label.queue_free)

func update_weapon_ui(w_name: String, ammo: int, reserve: int):
	var main = get_tree().current_scene
	if main and main.has_method("update_weapon_ui"):
		main.update_weapon_ui(w_name, ammo, reserve)

func play_sound(sound_name: String, pitch_min: float = 0.9, pitch_max: float = 1.1, volume: float = 0.0):
	# Sound player helper
	pass
