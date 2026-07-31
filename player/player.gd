extends CharacterBody3D

const CharacterAssetUtils = preload("res://character/character_asset_utils.gd")
const WALK_SPEED = 5.0
const WALK_SLOW_SPEED = 1.8
const SPRINT_SPEED = 8.0
const CROUCH_SPEED = 2.5
const SLIDE_SPEED = 13.0
const DASH_SPEED = 12.0
const JUMP_VELOCITY = 4.5
var MOUSE_SENSITIVITY: float = 0.003

# Slide and dash timers
const SHIFT_TAP_THRESHOLD = 0.25
var shift_tap_timer = 0.0
var is_sliding = false
var slide_duration = 0.4
var slide_timer = 0.0
var slide_cooldown = 0.8
var slide_cooldown_timer = 0.0
var slide_direction = Vector3.ZERO
var queue_landing_slide = false

# Air slide
var is_air_sliding = false
var is_god_mode: bool = false

# Dash values
var is_dashing = false
var dash_duration = 0.22
var dash_timer = 0.0
var dash_direction = Vector3.ZERO

const ACTION_ANIMS = ["Pistol_Shoot", "Pistol_Reload", "Sword_Attack", "Push", "Punch_Jab", "Punch_Cross", "Death01", "Roll", "Spell_Simple_Shoot", "Spell_Simple_Enter", "Spell_Simple_Exit", "Fixing_Kneeling", "Jump_Land"]

# Melee and shove F key timers
var f_hold_timer = 0.0
var f_timer_active = false
var has_triggered_f_melee = false
var is_blocking = false

# Weapon Slots: Slot 0 = Primary, Slot 1 = Secondary, Slot 2 = Melee, Slot 3 = Throwable, Slot 4 = Tactical
enum Weapon { RIFLE, PISTOL, KNIFE, SNIPER, SHOTGUN, GREATSWORD, GAUNTLET }
var weapon_slots = [Weapon.RIFLE, Weapon.PISTOL, Weapon.KNIFE, -1, -1]
var current_slot = 0 # 0 = Primary, 1 = Secondary, 2 = Melee, 3 = Throwable, 4 = Tactical

# ==========================================
# 投掷道具系统 THROWABLE ITEMS SYSTEM (Slot 3)
# ==========================================
enum Throwable { GRENADE, FLASHBANG, INCENDIARY, SMOKE }
var current_throwable: int = Throwable.GRENADE
var throwables = {
	Throwable.GRENADE:    { "name": "手雷",   "count": 2, "max": 3, "fuse": 2.5, "radius": 8.0, "damage": 80 },
	Throwable.FLASHBANG:  { "name": "闪光弹", "count": 2, "max": 3, "fuse": 1.5, "radius": 12.0, "duration": 4.0 },
	Throwable.INCENDIARY: { "name": "燃烧弹", "count": 1, "max": 2, "fuse": 1.0, "radius": 5.0, "damage": 12, "burn_time": 6.0 },
	Throwable.SMOKE:      { "name": "烟雾弹", "count": 2, "max": 3, "fuse": 1.5, "radius": 7.0, "duration": 10.0 },
}
var is_throwing: bool = false
var throw_charge_timer: float = 0.0
const MAX_THROW_CHARGE: float = 1.5
const MIN_THROW_FORCE: float = 8.0
const MAX_THROW_FORCE: float = 22.0

# ==========================================
# 战术装备系统 TACTICAL EQUIPMENT SYSTEM (Slot 4)
# ==========================================
enum TacGear { DRONE, RECON_CAR, I_FIELD_SHIELD }
var current_tac_gear: int = TacGear.DRONE
var tac_gear_data = {
	TacGear.DRONE:          { "name": "战术无人机", "count": 1, "max": 1, "range": 30.0, "speed": 8.0, "health": 30 },
	TacGear.RECON_CAR:      { "name": "探测小车",   "count": 1, "max": 1, "range": 25.0, "speed": 6.0, "health": 20 },
	TacGear.I_FIELD_SHIELD: { "name": "I立场护盾",  "count": 1, "max": 1, "duration": 8.0, "cooldown": 25.0, "shield_hp": 60 },
}
var is_controlling_tac_device: bool = false
var deployed_drone: Node3D = null
var deployed_car: Node3D = null
var active_tac_device: Node3D = null
var tac_device_held: bool = false  # 手持投掷前状态
var i_field_active: bool = false
var i_field_shield_node: Node3D = null
var tac_device_distance_timer: float = 0.0  # 超距倒计时
const TAC_DEVICE_OVERDIST_TIMEOUT: float = 5.0  # 超距5秒后强制销毁

# 战术设备 HUD 引用与载具 System Variables
var tac_hud: Control = null
var is_driving_vehicle: bool = false
var current_driven_vehicle: Node3D = null
var nearby_drivable_vehicle: Node3D = null
var trajectory_node: Node3D = null

var weapons = {
	Weapon.RIFLE: {
		"name": "RIFLE", "max_ammo": 30, "ammo": 30, "reserve_ammo": 90,
		"damage": 8, "fire_rate": 0.12, "reload_time": 1.5, "is_auto": true,
		"recoil_pitch": 0.02, "recoil_yaw": 0.006, "ads_fov": 40.0,
	},
	Weapon.PISTOL: {
		"name": "PISTOL", "max_ammo": 12, "ammo": 12, "reserve_ammo": 36,
		"damage": 12, "fire_rate": 0.3, "reload_time": 1.0, "is_auto": false,
		"recoil_pitch": 0.035, "recoil_yaw": 0.01, "ads_fov": 40.0,
	},
	Weapon.KNIFE: {
		"name": "KNIFE", "max_ammo": 0, "ammo": 0, "reserve_ammo": 0,
		"damage": 20, "fire_rate": 0.4, "reload_time": 0.0, "is_auto": false,
		"recoil_pitch": 0.0, "recoil_yaw": 0.0, "ads_fov": 55.0,
	},
	Weapon.SNIPER: {
		"name": "SNIPER", "max_ammo": 5, "ammo": 5, "reserve_ammo": 15,
		"damage": 45, "fire_rate": 1.2, "reload_time": 2.0, "is_auto": false,
		"recoil_pitch": 0.14, "recoil_yaw": 0.02, "ads_fov": 18.0,
	},
	Weapon.SHOTGUN: {
		"name": "SHOTGUN", "max_ammo": 8, "ammo": 8, "reserve_ammo": 24,
		"damage": 6, "fire_rate": 0.8, "reload_time": 1.8, "is_auto": false,
		"recoil_pitch": 0.08, "recoil_yaw": 0.025, "ads_fov": 55.0,
	},
	Weapon.GREATSWORD: {
		"name": "GT-SWORD", "max_ammo": 0, "ammo": 0, "reserve_ammo": 0,
		"damage": 30, "fire_rate": 0.8, "reload_time": 0.0, "is_auto": false,
		"recoil_pitch": 0.0, "recoil_yaw": 0.0, "ads_fov": 55.0,
	},
	Weapon.GAUNTLET: {
		"name": "GAUNTLET", "max_ammo": 4, "ammo": 4, "reserve_ammo": 0,
		"damage": 4, "fire_rate": 0.35, "reload_time": 0.0, "is_auto": false,
		"recoil_pitch": 0.04, "recoil_yaw": 0.01, "ads_fov": 50.0,
	}
}

var is_reloading = false
var reload_timer = 0.0
var fire_timer = 0.0
var trigger_released = true

# Interactive Items Hold E swapping
var last_hovered_interactable: Node3D = null
var hold_e_timer = 0.0
const HOLD_E_REQUIRED = 0.5

# Sitting and swimming states
var is_sitting: bool = false
var current_chair: Node3D = null
var is_swimming: bool = false

# Doomfist-like Gauntlet states
var gauntlet_regen_timer: float = 0.0
var r_timer_active: bool = false
var r_hold_timer: float = 0.0
var has_triggered_r_ult: bool = false
var f_timer_active_gauntlet: bool = false
var f_hold_timer_gauntlet: float = 0.0
var is_punching: bool = false
var punch_dash_timer: float = 0.0
var punch_direction: Vector3 = Vector3.ZERO
var rocket_punch_charging: bool = false
var rocket_punch_charge_timer: float = 0.0
var hit_enemies_this_punch: Array = []
var is_slamming: bool = false
var slam_air_time: float = 0.0
var is_using_ult: bool = false
var ult_timer: float = 0.0
var ult_marker: MeshInstance3D = null
var is_ult_slamming: bool = false
var ult_target_pos: Vector3 = Vector3.ZERO
var ult_landing_y: float = 0.0
var charge_sphere_mesh: MeshInstance3D = null
var block_shield_mesh: MeshInstance3D = null

# Health system
@export var max_health = 100
var health = max_health
var hp_bar: ProgressBar = null
var shield_bar: ProgressBar = null
var gauntlet_shield: float = 0.0

# Gravity
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var collision_shape = $CollisionShape3D
@onready var model_node = $AnimationLibrary_Godot_Standard
@onready var mesh_instance: MeshInstance3D = CharacterAssetUtils.find_primary_mesh_instance(model_node)
@onready var animation_player: AnimationPlayer = CharacterAssetUtils.find_animation_player(model_node)
@onready var skeleton: Skeleton3D = CharacterAssetUtils.find_skeleton(model_node)
@onready var camera_pivot = $CameraPivot
@onready var camera = $CameraPivot/SpringArm3D/Camera3D
@onready var spring_arm = $CameraPivot/SpringArm3D
@onready var ray_cast = $CameraPivot/SpringArm3D/Camera3D/RayCast3D

var last_hovered_enemy: Node3D = null
var is_first_person = false
var camera_shoulder = 1.0 # 1.0 = Right shoulder, -1.0 = Left shoulder
var preferred_camera_shoulder = 1.0
var gauntlet_charge_bar: ProgressBar = null
var v_tap_timer = 0.0
var mesh_instances: Array[MeshInstance3D] = []

var abilities_node: Node = null
var current_interactable_npc: Node = null
var is_grappling: bool = false
var grapple_target_pos: Vector3 = Vector3.ZERO
var adrenaline_speed_buff: float = 1.0
var adrenaline_buff_timer: float = 0.0
var enemy_detection_ratio: float = 0.0
const PRONE_SPEED = 1.2
var is_crouching: bool = false
var is_prone: bool = false

# X Key Hold for Sonar Scan / Short press for Flashlight
var x_key_down: bool = false
var x_key_hold_timer: float = 0.0
var x_key_sonar_triggered: bool = false
const X_KEY_HOLD_THRESHOLD: float = 0.4

var air_dash_count: int = 0
var air_dash_max: int = 1
var has_air_dashed: bool = false
var touched_wall_after_first_dash: bool = false

# Roguelike Perk Card Variables
var active_perk_ids: Array = []
var MAX_GRAPPLE_DISTANCE: float = 25.0
var grapple_arc_damage: float = 0.0
var crit_chance_bonus: float = 0.0
var has_explosive_crit: bool = false
var sprint_speed_mult: float = 1.0
var stamina_regen_mult: float = 1.0
var lifesteal_ratio: float = 0.0
var medkit_healing_mult: float = 1.0
var fire_rate_mult: float = 1.0
var recoil_mult: float = 1.0
var perk_damage_mult: float = 1.0
var reload_speed_mult: float = 1.0

func execute_stealth_takedown() -> bool:
	var target: CharacterBody3D = null

	var candidates: Array = []
	for grp in ["Enemy", "enemies", "enemy"]:
		candidates.append_array(get_tree().get_nodes_in_group(grp))

	var unique_enemies: Array = []
	for e in candidates:
		if is_instance_valid(e) and not unique_enemies.has(e):
			unique_enemies.append(e)

	for e in unique_enemies:
		if is_instance_valid(e) and e.has_method("take_damage"):
			var to_player_h = (global_position - e.global_position)
			to_player_h.y = 0.0
			var dist_h = to_player_h.length()

			if dist_h <= 5.0:
				var fully_combat_alerted = false
				var ai_node = e.get_node_or_null("AIBehavior")
				if ai_node:
					var progress = ai_node.get("detection_progress") if "detection_progress" in ai_node else 0.0
					if progress >= 1.0:
						fully_combat_alerted = true
					elif "is_alerted" in ai_node and ai_node.is_alerted and "current_state" in ai_node and ai_node.current_state == 2:
						fully_combat_alerted = true

				if not fully_combat_alerted:
					var enemy_forward = -e.global_transform.basis.z.normalized()
					var model_node = e.get_node_or_null("AnimationLibrary_Godot_Standard")
					if not model_node:
						model_node = e.get_node_or_null("Model")
					if model_node and model_node is Node3D:
						enemy_forward = -model_node.global_transform.basis.z.normalized()

					var dir_to_player = to_player_h.normalized()
					var dot = enemy_forward.dot(dir_to_player)

					# Correct direction: +1.0 is enemy BACK, -1.0 is enemy FRONT!
					# Require dot >= -0.2 (permits back & rear-sides, strictly blocks front!)
					if dot >= -0.2:
						target = e
						break

	if target and is_instance_valid(target):
		if target.has_method("take_damage"):
			# Cinematic Slow-motion Hitstop Frame Effect (0.15s)
			Engine.time_scale = 0.25
			get_tree().create_timer(0.08, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

			target.take_damage(999, "head", self)
			show_status_indicator("🗡️ 战术背刺暗杀成功！无声秒杀 + 50% 潜行经验！", Color(0.3, 1.0, 0.4))
			play_sound("clothBelt", 1.2, 1.4, 2.0)
			_reward_execution_ammo()

			var rpg_mgr = get_node_or_null("/root/RpgManager")
			if rpg_mgr and rpg_mgr.has_method("add_style_points"):
				rpg_mgr.add_style_points(120.0, "stealth_takedown")
			return true
	return false

func _reward_execution_ammo():
	var rpg_mgr = get_node_or_null("/root/RpgManager")
	var rank_str = rpg_mgr.style_rank if (rpg_mgr and "style_rank" in rpg_mgr) else "D"
	
	var pct = 0.15
	match rank_str:
		"D": pct = 0.15
		"C": pct = 0.18
		"B": pct = 0.22
		"A": pct = 0.26
		"S": pct = 0.30
		"SS": pct = 0.35
		"SSS": pct = 0.40
		_: pct = 0.15
		
	var active_w = weapon_slots[current_slot]
	var total_restored = 0
	var main_gun_name = ""

	if active_w != -1 and weapons.has(active_w) and weapons[active_w].max_ammo > 0:
		var w_data = weapons[active_w]
		var restored_amt = maxi(5, int(ceil(w_data.max_ammo * pct)))
		w_data.ammo = mini(w_data.max_ammo, w_data.ammo + restored_amt)
		w_data.reserve_ammo += restored_amt * 2
		total_restored = restored_amt
		main_gun_name = w_data.name
	else:
		# If holding melee weapon, restore ammo for ALL firearms in slots!
		for slot_w in weapon_slots:
			if slot_w != -1 and weapons.has(slot_w) and weapons[slot_w].max_ammo > 0:
				var w_data = weapons[slot_w]
				var restored_amt = maxi(5, int(ceil(w_data.max_ammo * pct)))
				w_data.ammo = mini(w_data.max_ammo, w_data.ammo + restored_amt)
				w_data.reserve_ammo += restored_amt * 2
				total_restored += restored_amt
				if main_gun_name == "": main_gun_name = w_data.name

	_update_hud()
	show_status_indicator("⚡ 处决掠夺！[Style %s] %s 弹药大幅补充 +%d！" % [rank_str, main_gun_name, total_restored], Color(0.2, 0.95, 0.4))

func set_interactable_npc(npc: Node):
	current_interactable_npc = npc
	if npc:
		var name_str = npc.npc_name if "npc_name" in npc else (npc.name if "name" in npc else "目标")
		show_status_indicator("[E] 交互：%s" % name_str, Color(0.2, 0.85, 1.0))

func refill_all_reserve_ammo():
	for w_key in weapons:
		if weapons[w_key].max_ammo > 0:
			weapons[w_key].reserve_ammo = weapons[w_key].max_ammo * 3
	_update_hud()
	show_status_indicator("所有枪械后备弹药已补满！", Color(1.0, 0.85, 0.2))

func apply_adrenaline_buff(speed_boost: float, duration: float):
	adrenaline_speed_buff = speed_boost
	adrenaline_buff_timer = duration
	show_status_indicator("⚡ 肾上腺素爆发！速度与反射拉满！", Color(1.0, 0.3, 0.8))

func _spawn_floating_text(pos: Vector3, amount: int, type_int: int):
	var text_script = load("res://ui/floating_text.gd")
	if text_script:
		var float_node = Node3D.new()
		float_node.set_script(text_script)
		float_node.global_position = pos + Vector3(randf_range(-0.3, 0.3), randf_range(0.2, 0.5), randf_range(-0.3, 0.3))
		get_tree().current_scene.add_child(float_node)
		float_node.setup(amount, type_int)



var active_weapon_instance: Node3D = null
var weapon_attachment: BoneAttachment3D = null
var action_anim_lock_timer = 0.0
var spine_bone_idx = -1
var current_lean_angle = 0.0
var current_pitch_angle = 0.0
var ads_sway_timer = 0.0

# Parkour Climb variables
var is_climbing = false
var climb_timer = 0.0
var climb_duration = 0.6
var climb_start_pos = Vector3.ZERO
var climb_target_pos = Vector3.ZERO

# Wall Run & Hang variables
var is_wall_running = false
var is_wall_hanging = false
var has_wall_run_this_jump = false
var wall_run_speed = 0.0
var current_wall_normal = Vector3.ZERO
var last_jumped_wall_normal = Vector3.ZERO

# Wall Scramble variables
var is_wall_scrambling = false
var scramble_timer = 0.0
var scramble_duration = 0.6
var scramble_start_pos = Vector3.ZERO
var scramble_target_pos = Vector3.ZERO
var has_scrambled_this_jump = false

# Stamina & Momentum variables
var max_stamina = 100.0
var stamina = 100.0
var stamina_recovery_rate = 9.0
var stamina_bar: ProgressBar = null
var is_stamina_fatigued = false
var max_momentum = 100.0
var momentum = 100.0
var momentum_bar: ProgressBar = null
var is_momentum_overheated = false
var is_fatigued_dash = false
var map_menu_instance: Panel = null
var is_currently_sprinting = false

# Velocity inheritance & conversion variables
var air_max_speed_reached: float = 0.0
var hang_stored_speed: float = 0.0
var hang_stored_dir: Vector3 = Vector3.ZERO
var hang_timer: float = 0.0
const HANG_SPEED_DECAY_DELAY = 0.8
var hang_momentum_converted: float = 0.0
var was_on_floor_last_frame: bool = true
var was_wall_hanging_last_frame: bool = false
var speed_label: Label = null
var custom_inertia_speed: float = 0.0
var is_dead: bool = false
var footstep_timer: float = 0.0
const FOOTSTEP_INTERVAL_WALK = 0.42
const FOOTSTEP_INTERVAL_SPRINT = 0.28


# Cooldown timers
var climb_cooldown_timer = 0.0
var wall_jump_cooldown = 0.0
var custom_camera_distance = 2.4

func _ready():
	is_driving_vehicle = false
	current_driven_vehicle = null
	is_controlling_tac_device = false
	active_tac_device = null
	
	mesh_instances = CharacterAssetUtils.find_mesh_instances(model_node)
	for m in mesh_instances:
		if is_instance_valid(m):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_apply_tactical_armor_material()
	collision_shape.shape = collision_shape.shape.duplicate()
	ray_cast.add_exception(self)
	ray_cast.collision_mask = 15
	
	# Exclude player self from spring arm collision to eliminate camera collapse & jitter!
	if spring_arm:
		spring_arm.add_excluded_object(get_rid())
		spring_arm.collision_mask = 1 # Environment geometry only
		
	if camera:
		camera.make_current()
		
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	call_deferred("_update_hud")
	call_deferred("_update_weapon_mesh")
	
	# Initialize PlayerAbilities script module
	var ab_script = load("res://player/player_abilities.gd")
	if ab_script:
		abilities_node = Node.new()
		abilities_node.name = "PlayerAbilities"
		abilities_node.set_script(ab_script)
		add_child(abilities_node)
		if abilities_node.has_method("setup"):
			abilities_node.setup(self)
	
	# Find spine bone dynamically for procedural Q/E lean
	if skeleton:
		for bone_name in ["mixamorig:Spine2", "mixamorig:Spine1", "mixamorig:Spine", "mixamorig:Chest", "Spine2", "Spine1", "Spine", "Chest"]:
			var idx = skeleton.find_bone(bone_name)
			if idx != -1:
				spine_bone_idx = idx
				break

	# Force all action animations to LOOP_NONE (do not loop)
	CharacterAssetUtils.configure_common_loops(animation_player)
	CharacterAssetUtils.set_loop_none(animation_player, ACTION_ANIMS)

	call_deferred("_setup_rpg_and_ui")

func _setup_rpg_and_ui():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	var rpg_mgr = get_node_or_null("/root/RpgManager")
	if not rpg_mgr:
		var script = load("res://player/rpg_manager.gd")
		if script:
			rpg_mgr = Node.new()
			rpg_mgr.name = "RpgManager"
			rpg_mgr.set_script(script)
			get_tree().root.call_deferred("add_child", rpg_mgr)
			
	call_deferred("_enable_default_toon_shader")
	var main_scene = get_tree().current_scene
	if not main_scene:
		return
		
	var ui_canvas = main_scene.get_node_or_null("UI")
	if not ui_canvas:
		ui_canvas = CanvasLayer.new()
		ui_canvas.name = "UI"
		main_scene.add_child(ui_canvas)

	# 🎯 Crosshair 准心
	if not ui_canvas.has_node("Crosshair"):
		var crosshair = Control.new()
		crosshair.name = "Crosshair"
		crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crosshair.set_anchors_preset(Control.PRESET_CENTER)
		crosshair.anchor_left = 0.5
		crosshair.anchor_top = 0.5
		crosshair.anchor_right = 0.5
		crosshair.anchor_bottom = 0.5
		var dot = ColorRect.new()
		dot.custom_minimum_size = Vector2(4, 4)
		dot.position = Vector2(-2, -2)
		dot.color = Color(0.2, 0.95, 1.0, 0.9)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crosshair.add_child(dot)
		ui_canvas.add_child(crosshair)
		
	# 🔍 SniperScope 狙击镜
	if not ui_canvas.has_node("SniperScope"):
		var ScopeScript = load("res://main/sniper_scope.gd")
		if ScopeScript:
			var scope = Control.new()
			scope.name = "SniperScope"
			scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
			scope.set_script(ScopeScript)
			scope.set_anchors_preset(Control.PRESET_FULL_RECT)
			scope.visible = false
			ui_canvas.add_child(scope)

	# 💬 屏幕正下方居中 InteractionLabel
	if not ui_canvas.has_node("InteractionLabel"):
		var il = Label.new()
		il.name = "InteractionLabel"
		il.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		ui_canvas.add_child(il)

	# 🔫 屏幕右下角通用武器弹药与槽位 HUD Card
	if not ui_canvas.has_node("WeaponHUDCard"):
		var hud_card = PanelContainer.new()
		hud_card.name = "WeaponHUDCard"
		hud_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		hud_card.anchor_left = 1.0
		hud_card.anchor_top = 1.0
		hud_card.anchor_right = 1.0
		hud_card.anchor_bottom = 1.0
		hud_card.offset_left = -320
		hud_card.offset_top = -135
		hud_card.offset_right = -20
		hud_card.offset_bottom = -20
		
		var card_sb = StyleBoxFlat.new()
		card_sb.bg_color = Color(0.04, 0.07, 0.12, 0.92)
		card_sb.border_width_left = 2
		card_sb.border_width_top = 2
		card_sb.border_width_right = 2
		card_sb.border_width_bottom = 2
		card_sb.border_color = Color(0.2, 0.95, 1.0, 0.85)
		card_sb.corner_radius_top_left = 8
		card_sb.corner_radius_top_right = 8
		card_sb.corner_radius_bottom_left = 8
		card_sb.corner_radius_bottom_right = 8
		hud_card.add_theme_stylebox_override("panel", card_sb)
		ui_canvas.add_child(hud_card)
		
		var margin = MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 10)
		hud_card.add_child(margin)
		
		var vbox = VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 4)
		margin.add_child(vbox)
		
		var w_name = Label.new()
		w_name.name = "HUDWeaponName"
		w_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w_name.text = "🎯 突击步枪 (RIFLE)"
		w_name.add_theme_font_size_override("font_size", 16)
		w_name.add_theme_color_override("font_color", Color(0.2, 0.95, 1.0))
		w_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vbox.add_child(w_name)
		
		var ammo_lbl = Label.new()
		ammo_lbl.name = "HUDAmmoText"
		ammo_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ammo_lbl.text = "30 / 120"
		ammo_lbl.add_theme_font_size_override("font_size", 28)
		ammo_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		ammo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vbox.add_child(ammo_lbl)
		
		var slots_lbl = Label.new()
		slots_lbl.name = "HUDSlotsText"
		slots_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots_lbl.text = "1:主 2:副 3:近 4:投 5:具"
		slots_lbl.add_theme_font_size_override("font_size", 12)
		slots_lbl.add_theme_color_override("font_color", Color(0.65, 0.75, 0.85))
		slots_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vbox.add_child(slots_lbl)

	var inv_script = load("res://ui/inventory_ui.gd")
	if inv_script and not ui_canvas.has_node("InventoryUI"):
		var inv_ui = Control.new()
		inv_ui.name = "InventoryUI"
		inv_ui.set_script(inv_script)
		ui_canvas.add_child(inv_ui)
		if inv_ui.has_method("setup_rpg"):
			inv_ui.setup_rpg(rpg_mgr)

	var dial_script = load("res://ui/dialogue_ui.gd")
	if dial_script and not ui_canvas.has_node("DialogueUI"):
		var dial_ui = Control.new()
		dial_ui.name = "DialogueUI"
		dial_ui.set_script(dial_script)
		ui_canvas.add_child(dial_ui)

	var pause_script = load("res://ui/pause_menu.gd")
	if pause_script and not ui_canvas.has_node("PauseMenu"):
		var pause_ui = Control.new()
		pause_ui.name = "PauseMenu"
		pause_ui.set_script(pause_script)
		ui_canvas.add_child(pause_ui)

	var perk_script = load("res://ui/perk_selection_ui.gd")
	if perk_script and not ui_canvas.has_node("PerkSelectionUI"):
		var perk_ui = Control.new()
		perk_ui.name = "PerkSelectionUI"
		perk_ui.set_script(perk_script)
		ui_canvas.add_child(perk_ui)

	var style_script = load("res://ui/style_rank_ui.gd")
	if style_script and not ui_canvas.has_node("StyleRankUI"):
		var style_ui = Control.new()
		style_ui.name = "StyleRankUI"
		style_ui.set_script(style_script)
		ui_canvas.add_child(style_ui)

	var stealth_script = load("res://ui/stealth_hud_meter.gd")
	if stealth_script and not ui_canvas.has_node("StealthHUDMeter"):
		var stealth_ui = Control.new()
		stealth_ui.name = "StealthHUDMeter"
		stealth_ui.set_script(stealth_script)
		ui_canvas.add_child(stealth_ui)

	if not main_scene.has_node("DevConsoleUI"):
		var console_script = load("res://ui/dev_console.gd")
		if console_script:
			var console_node = CanvasLayer.new()
			console_node.name = "DevConsoleUI"
			console_node.set_script(console_script)
			main_scene.add_child(console_node)

func _apply_tactical_armor_material():
	var armor_mat := StandardMaterial3D.new()
	armor_mat.albedo_color = Color(0.08, 0.095, 0.115)
	armor_mat.metallic = 0.42
	armor_mat.roughness = 0.72
	armor_mat.emission_enabled = true
	armor_mat.emission = Color(0.02, 0.18, 0.32)
	armor_mat.emission_energy_multiplier = 0.45
	CharacterAssetUtils.set_material_override(mesh_instances, armor_mat)

func _input(event):
	if is_dead or _is_dev_console_open():
		return

	# 点击画面空白处自动重新捕获鼠标视角
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			var main_sc = get_tree().current_scene
			var is_modal = false
			if main_sc:
				for modal_name in ["MapSelectorUI", "DevConsoleUI", "PerkSelectionUI", "SquadCommandUI", "PauseMenu", "DialogueUI", "InventoryUI"]:
					var m_node = main_sc.find_child(modal_name, true, false)
					if m_node and m_node.visible and ("is_active" not in m_node or m_node.is_active):
						is_modal = true
						break
			if not is_modal:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# 1. 战术载具驾驶视角控制
	if is_driving_vehicle and current_driven_vehicle and is_instance_valid(current_driven_vehicle):
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if current_driven_vehicle.has_method("_handle_mouse_look"):
				current_driven_vehicle._handle_mouse_look(event.relative)
		elif event is InputEventKey and event.pressed and not event.is_echo() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if event.keycode == KEY_E:
				_unboard_vehicle()
			elif event.keycode == KEY_V:
				if current_driven_vehicle.has_method("toggle_view_mode"):
					current_driven_vehicle.toggle_view_mode()
			elif event.keycode == KEY_L:
				if current_driven_vehicle.has_method("toggle_headlights"):
					current_driven_vehicle.toggle_headlights()
		return

	# 2. 战术设备操控视角控制
	if is_controlling_tac_device and active_tac_device and is_instance_valid(active_tac_device):
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if active_tac_device.has_method("_handle_mouse_look"):
				active_tac_device._handle_mouse_look(event.relative)
		return

	# 3. 正常玩家 3D 视角旋转 (放置在 _input 确保永远在 UI GUI 拦截前响应，100% 拒绝任何视角死锁！)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		if camera_pivot and is_instance_valid(camera_pivot):
			camera_pivot.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
			camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-70), deg_to_rad(60))

func _unhandled_input(event):
	if is_dead:
		return
		
	if abilities_node and abilities_node.has_method("handle_grapple_input"):
		if abilities_node.handle_grapple_input(event):
			get_viewport().set_input_as_handled()
			return
		
	# X key handling: Short press = Flashlight, Long press (>0.4s) = Sonar Scan!
	if event is InputEventKey and event.keycode == KEY_X:
		if event.pressed and not event.is_echo():
			x_key_down = true
			x_key_hold_timer = 0.0
			x_key_sonar_triggered = false
		elif not event.pressed:
			if x_key_down:
				x_key_down = false
				if not x_key_sonar_triggered:
					toggle_flashlight()
		return

	# Z key toggles Prone (卧倒匍匐前进与低姿态瞄准)!
	if event is InputEventKey and event.keycode == KEY_Z and event.pressed and not event.is_echo():
		if is_on_floor() and not is_sliding and not is_dashing:
			is_prone = not is_prone
			if is_prone:
				show_status_indicator("🙇 姿态: 卧倒匍匐 (PRONE) - 极低姿态/极高隐蔽性 (按Z恢复)", Color(0.3, 0.95, 0.6))
				play_sound("cloth1", 0.9, 1.1, 0.0)
			else:
				show_status_indicator("🚶 姿态: 恢复站立", Color(0.8, 0.8, 0.8))
				play_sound("cloth1", 0.9, 1.1, 0.0)
		return

	# V key toggles between 1st Person & 3rd Person camera!
	if event is InputEventKey and event.keycode == KEY_V and event.pressed and not event.is_echo():
		toggle_camera_perspective()
		return

	# U key opens Map Selector Menu
	if event is InputEventKey and event.keycode == KEY_U and event.pressed and not event.is_echo():
		open_map_selector_ui()
		return

	# T key opens Tactical Squad Command Menu
	if event is InputEventKey and event.keycode == KEY_T and event.pressed and not event.is_echo():
		open_squad_command_ui()
		return


	# Wall Jump / Air Dash / Execution! If F is pressed
	if event is InputEventKey and event.keycode == KEY_F and event.pressed and not event.is_echo():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if _try_execute_downed_enemy():
				return
			if is_wall_running or is_wall_hanging:
				if momentum >= 30.0 and not is_momentum_overheated:
					play_sound("clothBelt", 0.85, 1.05, 2.0)
					var look_dir = -camera.global_transform.basis.z.normalized()
					look_dir.y = 0.0
					look_dir = look_dir.normalized()
					
					var launch_speed = 9.5
					if hang_stored_speed > 0.01:
						launch_speed = maxf(9.5, hang_stored_speed + 3.5)
						show_status_indicator("INERTIA JUMP! (惯性累加跳跃: %.1f m/s)" % launch_speed, Color(0.2, 0.9, 0.5))
					
					velocity = look_dir * launch_speed + current_wall_normal * 2.0
					last_jumped_wall_normal = current_wall_normal
					if air_dash_count == 1:
						touched_wall_after_first_dash = true
					is_wall_running = false
					is_wall_hanging = false
					wall_jump_cooldown = 0.35
					momentum -= 30.0
					
					hang_stored_speed = 0.0
					_play_action_anim("Jump_Start", 0.2, 0.05, 1.0)
					return
				else:
					if is_momentum_overheated:
						show_status_indicator("OVERHEATED (过热中，无法跳跃)", Color(1.0, 0.4, 0.1))
					else:
						show_status_indicator("OUT OF MOMENTUM (动量不足)", Color(1.0, 0.4, 0.1))
					return
			elif not is_on_floor() and Input.is_key_pressed(KEY_SHIFT):
				if air_dash_count < air_dash_max:
					air_dash_count += 1
					has_air_dashed = true
					play_sound("clothBelt2", 0.9, 1.1, 2.0)
					
					var was_under_threshold = (stamina < 25.0 or momentum < 25.0 or is_stamina_fatigued or is_momentum_overheated)
					
					stamina = maxf(stamina - 25.0, 0.0)
					momentum = maxf(momentum - 25.0, 0.0)
					
					var boost_dir = -camera.global_transform.basis.z.normalized()
					
					# 2nd Air Dash Balancing: Horizontal Momentum Conversion!
					if air_dash_count == 2 and not touched_wall_after_first_dash:
						# Convert upward Y momentum into explosive horizontal kinetic speed!
						var upward_y_energy = maxf(0.0, boost_dir.y * 6.0 + maxf(0.0, velocity.y))
						boost_dir.y = clampf(boost_dir.y, -0.15, 0.05) # Suppress Y ascension
						var horiz_boost_dir = Vector3(boost_dir.x, 0.0, boost_dir.z).normalized()
						
						var horizontal_speed = maxf(velocity.length() + 5.5 + upward_y_energy * 0.7, 16.0)
						velocity.x = horiz_boost_dir.x * horizontal_speed
						velocity.z = horiz_boost_dir.z * horizontal_speed
						velocity.y = minf(velocity.y, 1.0) # Cap Y velocity so player doesn't fly sky-high
						show_status_indicator("💨 水平战术冲刺 (Y轴动能转化 + 极速水平推进)", Color(0.85, 0.3, 1.0))
					else:
						# Normal 1st Air Dash OR 2nd Air Dash after wall contact
						var current_speed = velocity.length()
						var target_speed = maxf(current_speed + 4.5, 14.0)
						velocity = boost_dir * target_speed
						if air_dash_count == 2 and touched_wall_after_first_dash:
							touched_wall_after_first_dash = false # Immediately consume for this single dash!
							show_status_indicator("🧱 借墙踏空重置冲刺 (全3D战术冲刺)", Color(0.2, 0.9, 0.5))
						elif was_under_threshold:
							show_status_indicator("FORCED BOOST (极限透支冲刺)", Color(0.9, 0.45, 0.15))
						else:
							show_status_indicator("AIR BOOST (空中冲刺)", Color(0.15, 0.85, 0.95))
						
					var zoom_tween = create_tween()
					camera.fov = 95.0
					zoom_tween.tween_property(camera, "fov", 75.0, 0.25)
						
					_play_action_anim("Roll", 0.2, 0.05, 1.5)
					return

	# Release mouse Escape key
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Double Tap V to switch FPS/TPS
	if event is InputEventKey and event.keycode == KEY_V and event.pressed and not event.is_echo():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if v_tap_timer > 0.0:
				is_first_person = !is_first_person
				_update_model_visibility()
				v_tap_timer = 0.0
			else:
				v_tap_timer = 0.25

	# C key Grappling Hook (Delegate to abilities_node)
	if event is InputEventKey and event.keycode == KEY_C and event.pressed and not event.is_echo():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if abilities_node and abilities_node.has_method("fire_grapple"):
				abilities_node.fire_grapple()
	# F key Stealth Takedown / Backstab
	if event is InputEventKey and event.keycode == KEY_F and event.pressed and not event.is_echo():
		execute_stealth_takedown()

	# TPS / FPS Universal E Interaction > Q/E Lean & Shoulder Swap
	if event is InputEventKey and event.pressed and not event.is_echo() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.keycode == KEY_E:
			if _try_universal_interaction():
				return
			elif not is_first_person:
				camera_shoulder = 1.0
				preferred_camera_shoulder = 1.0
		elif event.keycode == KEY_Q and not is_first_person:
			camera_shoulder = -1.0
			preferred_camera_shoulder = -1.0

	# Switch active weapon slot (1, 2, 3, 4, 5)
	if event is InputEventKey and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_controlling_tac_device:
		if event.keycode == KEY_1:
			_switch_slot(0)
		elif event.keycode == KEY_2:
			_switch_slot(1)
		elif event.keycode == KEY_3:
			_switch_slot(2)
		elif event.keycode == KEY_4:
			if current_slot == 3:
				# 已在投掷槽位 → 轮换投掷物类型 Cycle throwable type
				_cycle_throwable()
			else:
				_switch_slot(3)
		elif event.keycode == KEY_5:
			if current_slot != 4:
				_switch_slot(4)
				tac_device_held = (current_tac_gear != TacGear.I_FIELD_SHIELD)
			else:
				# 已在 5号位 → 按 5 轮换 3 种战术装备 (无人机 -> 探测小车 -> I立场护盾)
				_cycle_tac_gear()
	
	# H键: 战术装备使用 Tactical Equipment Activation
	if event is InputEventKey and event.keycode == KEY_H and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if current_tac_gear == TacGear.I_FIELD_SHIELD:
			if event.pressed and not event.is_echo():
				_press_i_field_shield()
			elif not event.pressed:
				_release_i_field_shield()
		else:
			if event.pressed and not event.is_echo():
				_use_tactical_equipment()

	# Scroll wheel to adjust third-person camera distance (zoom)
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			custom_camera_distance = clampf(custom_camera_distance - 0.25, 0.8, 5.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			custom_camera_distance = clampf(custom_camera_distance + 0.25, 0.8, 5.0)

	# Weapon Reload (R key)
	if event is InputEventKey and event.keycode == KEY_R:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_reloading and not is_sliding and not is_dashing and not is_air_sliding and not is_blocking:
			var active_w = weapon_slots[current_slot]
			if active_w == Weapon.GAUNTLET:
				if event.pressed and not event.is_echo():
					r_timer_active = true
					r_hold_timer = 0.0
					has_triggered_r_ult = false
				elif not event.pressed:
					if r_timer_active:
						r_timer_active = false
						if r_hold_timer < 0.5:
							_gauntlet_rising_uppercut()
						r_hold_timer = 0.0
			else:
				if event.pressed and not event.is_echo():
					_start_reload()

	# Drop current weapon (G key)
	if event is InputEventKey and event.keycode == KEY_G and event.pressed and not event.is_echo():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_reloading and not is_sliding and not is_dashing and not is_air_sliding and not is_blocking:
			_drop_current_weapon()

	# Melee / Blocking F key detection
	if event is InputEventKey and event.keycode == KEY_F and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var active_w = weapon_slots[current_slot]
		
		# Animation cancel check: only allow cancel in the second half of fire_timer!
		if fire_timer > 0.0:
			var w_rate = weapons[active_w].fire_rate if (active_w != -1 and weapons.has(active_w)) else 0.4
			if fire_timer > w_rate * 0.5:
				return # Too early, ignore!
			else:
				# Cancel successful: break the lock and proceed!
				fire_timer = 0.0
				action_anim_lock_timer = 0.0
				
		if active_w == Weapon.GREATSWORD:
			# For Greatsword, block is active while F is pressed
			if event.pressed and not event.is_echo():
				is_blocking = true
			elif not event.pressed:
				is_blocking = false
		elif active_w == Weapon.KNIFE:
			if event.pressed and not event.is_echo():
				_knife_quick_attack()
		elif active_w == Weapon.GAUNTLET:
			if event.pressed and not event.is_echo():
				f_timer_active_gauntlet = true
				f_hold_timer_gauntlet = 0.0
				is_blocking = false
			elif not event.pressed:
				if f_timer_active_gauntlet:
					f_timer_active_gauntlet = false
					if f_hold_timer_gauntlet < 0.4:
						_gauntlet_seismic_slam()
					else:
						# If they were blocking, release it
						is_blocking = false
					f_hold_timer_gauntlet = 0.0
		else:
			# For other weapons, detect tap/hold
			if event.pressed and not event.is_echo():
				f_timer_active = true
				f_hold_timer = 0.0
				has_triggered_f_melee = false
			elif not event.pressed:
				if f_timer_active:
					f_timer_active = false
					if not has_triggered_f_melee:
						_shove_attack()
					has_triggered_f_melee = false
					f_hold_timer = 0.0

	# Double tap Shift triggers Dash
	if event is InputEventKey and event.keycode == KEY_SHIFT and event.pressed and not event.is_echo():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if shift_tap_timer > 0.0 and slide_cooldown_timer <= 0.0 and is_on_floor() and velocity.length() > 0.5 and not is_sliding and not is_dashing and not is_blocking:
				_start_dash()
			else:
				shift_tap_timer = SHIFT_TAP_THRESHOLD

func _update_stamina_and_momentum_values(delta):
	# 1. Determine if the player wants to sprint and is moving on floor
	var has_move_input = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D)
	var want_sprint = Input.is_key_pressed(KEY_SHIFT) and is_on_floor() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and has_move_input
	
	var can_sprint_stamina = stamina > 0.0 and not is_stamina_fatigued
	var can_sprint_momentum = is_stamina_fatigued and momentum > 0.0 and not is_momentum_overheated
	
	var is_actively_sprinting = want_sprint and (can_sprint_stamina or can_sprint_momentum)
	is_currently_sprinting = is_actively_sprinting

	# 2. Update Stamina
	if is_actively_sprinting and can_sprint_stamina:
		stamina = maxf(stamina - 12.0 * delta, 0.0)
	elif not is_actively_sprinting and not is_climbing and not is_wall_scrambling and not is_dashing:
		stamina = minf(stamina + stamina_recovery_rate * delta, max_stamina)

	if is_on_floor():
		is_fatigued_dash = false

	# State thresholds check for Stamina
	if stamina <= 0.01 and not is_stamina_fatigued:
		is_stamina_fatigued = true
		show_status_indicator("FATIGUE PENALTY! (进入疲劳状态)", Color(0.9, 0.35, 0.15))
	elif is_stamina_fatigued and stamina >= max_stamina:
		is_stamina_fatigued = false
		show_status_indicator("FATIGUE OVER! (疲劳状态解除)", Color(0.2, 0.9, 0.5))

	# 3. Update Momentum
	# Apply wall momentum depletion
	if is_wall_hanging:
		var is_converting = hang_timer > 1.0 and hang_stored_speed > 0.01 and hang_momentum_converted < 20.0
		if not is_converting:
			momentum = maxf(momentum - 15.0 * delta, 0.0)
	elif is_wall_running:
		momentum = maxf(momentum - 10.0 * delta, 0.0)
	elif is_actively_sprinting and can_sprint_momentum:
		# Sprinting under fatigue consumes momentum
		momentum = maxf(momentum - 12.0 * delta, 0.0)

	# Check momentum depletion IMMEDIATELY before recovery adds to it
	if momentum <= 0.01 and not is_momentum_overheated:
		is_momentum_overheated = true
		is_wall_hanging = false
		is_wall_running = false
		show_status_indicator("OVERHEAT PENALTY! (动量过热-脱离壁面)", Color(0.9, 0.35, 0.15))
	elif is_momentum_overheated and momentum >= max_momentum:
		is_momentum_overheated = false
		show_status_indicator("OVERHEAT OVER! (过热状态解除)", Color(0.2, 0.9, 0.5))

	# Apply momentum recovery ONLY when not actively consuming momentum
	var is_consuming_momentum = is_wall_hanging or is_wall_running or (is_actively_sprinting and can_sprint_momentum)
	if not is_consuming_momentum:
		if not is_on_floor():
			momentum = minf(momentum + 12.0 * delta, max_momentum)
		else:
			momentum = minf(momentum + 30.0 * delta, max_momentum)

	_update_stamina_and_momentum_bars()

func _physics_process(delta):
	if is_dead:
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			velocity.x = lerp(velocity.x, 0.0, delta * 10.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 10.0)
		move_and_slide()
		return

	# 长按 X 键 (>0.4s) 触发超声波扫描
	if x_key_down and not x_key_sonar_triggered:
		x_key_hold_timer += delta
		if x_key_hold_timer >= X_KEY_HOLD_THRESHOLD:
			x_key_sonar_triggered = true
			activate_sonar_pulse()
	if stamina_warning_cooldown_timer > 0.0:
		stamina_warning_cooldown_timer -= delta
		
	_process_first_person_ads(delta)
	_process_sonar_pulse(delta)
	
	# Landing dip detection for weapon sway
	if is_on_floor() and not was_on_floor_last_frame:
		fp_landing_dip = 0.07
	was_on_floor_last_frame = is_on_floor()
	fp_landing_dip = lerp(fp_landing_dip, 0.0, delta * 8.0)
	
	# 战术载具驾驶模式：停止玩家角色物理行走 Freeze player movement when driving vehicle
	if is_driving_vehicle:
		velocity = Vector3.ZERO
		move_and_slide()
		return

	# 战术设备操控模式：冻结玩家移动 Freeze player during tactical device control
	if is_controlling_tac_device:
		velocity = Vector3.ZERO
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_process_tac_device_hud(delta)
		return

	if adrenaline_buff_timer > 0.0:
		adrenaline_buff_timer -= delta
		if adrenaline_buff_timer <= 0.0:
			adrenaline_speed_buff = 1.0

	if is_grappling:
		if abilities_node and abilities_node.has_method("_update_grapple_rope"):
			abilities_node._update_grapple_rope()
		_play_anim("Jump_Start", 0.1, 1.5)
		
		var dir = (grapple_target_pos - global_position).normalized()
		velocity = dir * 25.0
		
		if model_node:
			var local_dir = global_transform.basis.inverse() * dir
			model_node.rotation.y = lerp_angle(model_node.rotation.y, atan2(local_dir.x, local_dir.z), delta * 15.0)
			
		move_and_slide()
		
		# Space Key Slingshot Boost!
		if Input.is_key_pressed(KEY_SPACE):
			is_grappling = false
			velocity = dir * 17.5 + Vector3.UP * 3.5
			if abilities_node and abilities_node.has_method("_clean_grapple_visuals"):
				abilities_node._clean_grapple_visuals()
			show_status_indicator("⚡ 战术钩爪惯性弹射", Color(0.2, 0.95, 1.0))
			_play_action_anim("Roll", 0.1, 0.05, 1.6)
			play_sound("clothBelt2", 1.0, 1.2, 3.0)
		elif global_position.distance_to(grapple_target_pos) < 2.5 or is_on_ceiling() or (is_on_wall() and velocity.length_squared() < 4.0):
			is_grappling = false
			if is_on_ceiling():
				velocity.y = -2.0  # 天花板触顶后自然下落
			else:
				velocity += Vector3.UP * 1.5
			if abilities_node and abilities_node.has_method("_clean_grapple_visuals"):
				abilities_node._clean_grapple_visuals()
		return

	if is_sitting:
		velocity = Vector3.ZERO
		if Input.is_action_just_pressed("jump") or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D):
			stand_up_from_chair()
		move_and_slide()
		_update_character_animation(delta)
		return

	if is_swimming:
		# Process swimming movement
		var input_dir = Vector2.ZERO
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
				input_dir.y -= 1
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				input_dir.y += 1
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
				input_dir.x -= 1
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
				input_dir.x += 1
		
		input_dir = input_dir.normalized()
		var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		
		var swim_speed = WALK_SPEED * 0.6
		if direction:
			velocity.x = lerp(velocity.x, direction.x * swim_speed, delta * 5.0)
			velocity.z = lerp(velocity.z, direction.z * swim_speed, delta * 5.0)
		else:
			velocity.x = lerp(velocity.x, 0.0, delta * 5.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 5.0)
			
		# Buoyancy and vertical control
		if Input.is_key_pressed(KEY_SPACE):
			velocity.y = lerp(velocity.y, 2.5, delta * 5.0)
		elif Input.is_key_pressed(KEY_CTRL):
			velocity.y = lerp(velocity.y, -2.5, delta * 5.0)
		else:
			velocity.y = lerp(velocity.y, -0.2, delta * 2.0)
			
		move_and_slide()
		_update_character_animation(delta)
		# Process normal item hover & weapons cooldown
		if fire_timer > 0.0:
			fire_timer -= delta
		if action_anim_lock_timer > 0.0:
			action_anim_lock_timer -= delta
		if reload_timer > 0.0:
			reload_timer -= delta
			if reload_timer <= 0.0 and is_reloading:
				_complete_reload()
		_process_interaction(delta)
		_process_firing(delta)
		return

	if is_using_ult:
		ult_timer -= delta
		if ult_timer <= 0.0:
			_gauntlet_meteor_strike_slam()
		else:
			_update_ult_marker_position(delta)
			if Input.is_action_just_pressed("fire") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_gauntlet_meteor_strike_slam()
		if ult_marker and is_instance_valid(ult_marker):
			global_position = ult_marker.global_position + Vector3(0.0, 25.0, 0.0)
			velocity = Vector3.ZERO
		return

	if is_ult_slamming:
		velocity = Vector3.DOWN * 45.0
		move_and_slide()
		if is_on_floor() or is_on_wall():
			_execute_meteor_strike_impact()
		return

	if is_punching:
		punch_dash_timer -= delta
		if Input.is_action_just_pressed("jump") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_cancel_rocket_punch_into_jump()
		else:
			var charge = clampf(rocket_punch_charge_timer / 1.0, 0.0, 1.0)
			var p_speed = lerp(25.0, 60.0, charge)
			velocity = punch_direction * p_speed
			_check_punch_collisions(delta)
			if punch_dash_timer <= 0.0:
				is_punching = false
				velocity.x = lerp(velocity.x, 0.0, 0.2)
				velocity.z = lerp(velocity.z, 0.0, 0.2)
		move_and_slide()
		_update_character_animation(delta)
		return

	if is_slamming:
		slam_air_time += delta
		velocity.y -= gravity * delta
		
		# 1. Space jump cancel
		if Input.is_action_just_pressed("jump") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			is_slamming = false
			velocity = velocity + Vector3(0.0, JUMP_VELOCITY * 1.35, 0.0)
			_play_anim("Jump_Start", 0.1)
			play_sound("footstep00", 1.0, 1.1, 0.0)
			show_status_indicator("SLAM JUMP CANCEL", Color(1.0, 0.2, 0.6))
			return
			
		# 2. RMB charge cancel
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			is_slamming = false
			rocket_punch_charging = true
			rocket_punch_charge_timer = 0.0
			play_sound("clothBelt2", 0.7, 0.9, 1.0)
			
		move_and_slide()
		if is_on_floor() and velocity.y <= 0.0:
			_execute_seismic_slam_impact()
		return

	# Dynamic Footsteps
	if is_on_floor() and not is_sliding and not is_dashing:
		var horiz_speed = Vector2(velocity.x, velocity.z).length()
		if horiz_speed > 0.5:
			footstep_timer += delta
			var interval = FOOTSTEP_INTERVAL_SPRINT if is_currently_sprinting else FOOTSTEP_INTERVAL_WALK
			if footstep_timer >= interval:
				var rand_idx = randi() % 10
				var vol = -8.0 if is_currently_sprinting else -14.0
				play_sound("footstep0" + str(rand_idx), 0.95, 1.05, vol)
				footstep_timer = 0.0
		else:
			footstep_timer = 0.0
	else:
		footstep_timer = 0.0

	# Track speed and air mechanics
	if is_on_floor():
		air_max_speed_reached = 0.0
		hang_stored_speed = 0.0
		hang_timer = 0.0
	else:
		var horiz_vel = Vector3(velocity.x, 0.0, velocity.z)
		var current_air_speed = horiz_vel.length()
		air_max_speed_reached = maxf(air_max_speed_reached, current_air_speed)
		
	# Reset air max speed when leaving wall so next jump/flight phase begins tracking speed from launch
	if was_wall_hanging_last_frame and not is_wall_hanging:
		air_max_speed_reached = 0.0
		
	was_on_floor_last_frame = is_on_floor()
	var just_grabbed_wall = is_wall_hanging and not was_wall_hanging_last_frame
	was_wall_hanging_last_frame = is_wall_hanging
		
	if is_wall_hanging:
		if just_grabbed_wall:
			play_sound("beltHandle1", 0.95, 1.05, 2.0)
		hang_timer += delta
		# If we just latched onto the wall and haven't initialized stored speed yet:
		if hang_stored_speed <= 0.01:
			hang_stored_speed = air_max_speed_reached
			hang_momentum_converted = 0.0
			
		# Momentum conversion: convert speed to momentum only after 1.0s (speed is constant before 1.0s)
		if hang_timer > 1.0:
			if hang_stored_speed > 0.0:
				var speed_loss = 15.0 * delta # decay speed
				var actual_loss = minf(speed_loss, hang_stored_speed)
				hang_stored_speed -= actual_loss
				
				# Recover at a reduced ratio (0.6) and cap total conversion per hang at 20.0 points
				var momentum_gained = actual_loss * 0.6
				var max_allowed = maxf(0.0, 20.0 - hang_momentum_converted)
				var actual_gain = minf(momentum_gained, max_allowed)
				
				if actual_gain > 0.01 and not is_momentum_overheated:
					momentum = minf(momentum + actual_gain, max_momentum)
					hang_momentum_converted += actual_gain
				
		# If hang duration exceeds delay (1.0s constant + 0.8s decay window), speed goes to 0
		if hang_timer > (1.0 + HANG_SPEED_DECAY_DELAY):
			hang_stored_speed = 0.0

	_update_stamina_and_momentum_values(delta)
	
	if is_climbing:
		_process_climb(delta)
		return

	if is_wall_scrambling:
		_process_scramble(delta)
		return

	if is_wall_running or is_wall_hanging:
		if not Input.is_key_pressed(KEY_SPACE) or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			is_wall_running = false
			is_wall_hanging = false

	if climb_cooldown_timer > 0.0:
		climb_cooldown_timer -= delta
	if wall_jump_cooldown > 0.0:
		wall_jump_cooldown -= delta

	if is_on_floor():
		has_wall_run_this_jump = false
		has_scrambled_this_jump = false
		last_jumped_wall_normal = Vector3.ZERO

	if not is_on_floor():
		# 1. First priority: Ledge Climb / Wall Scramble (if pressing Space)
		if Input.is_key_pressed(KEY_SPACE) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_check_climb()
			if is_climbing:
				return
				
		# 2. Second priority: Wall Run / Wall Hang (if cooldowns finished)
		if climb_cooldown_timer <= 0.0 and wall_jump_cooldown <= 0.0:
			_check_wall_run(delta)
			
	if is_wall_running or is_wall_hanging:
		has_air_dashed = false
		move_and_slide()
		_update_character_animation(delta)
		# Update necessary combat timers & processes during wall actions
		if fire_timer > 0.0:
			fire_timer -= delta
		if action_anim_lock_timer > 0.0:
			action_anim_lock_timer -= delta
		if reload_timer > 0.0:
			reload_timer -= delta
			if reload_timer <= 0.0 and is_reloading:
				_complete_reload()
		_process_interaction(delta)
		_process_firing(delta)
		return

	# Update timers
	if v_tap_timer > 0.0:
		v_tap_timer -= delta
	if fire_timer > 0.0:
		fire_timer -= delta
	if action_anim_lock_timer > 0.0:
		action_anim_lock_timer -= delta
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0 and is_reloading:
			_complete_reload()
	if shift_tap_timer > 0.0:
		shift_tap_timer -= delta
	if slide_cooldown_timer > 0.0:
		slide_cooldown_timer -= delta

	# Gauntlet Ammo Regen & R/F Input Process
	var active_w = weapon_slots[current_slot]
	
	# Auto-regenerate Gauntlet ammo
	var gauntlet_data = weapons[Weapon.GAUNTLET]
	if gauntlet_data.ammo < gauntlet_data.max_ammo:
		gauntlet_regen_timer += delta
		if gauntlet_regen_timer >= 0.65:
			gauntlet_data.ammo += 1
			gauntlet_regen_timer = 0.0
			_update_hud()
	else:
		gauntlet_regen_timer = 0.0
	
	# Update gauntlet ammo indicator UI
	_update_gauntlet_ammo_indicator()
	
	# Shield decays slowly over time (2 per second)
	if gauntlet_shield > 0.0:
		gauntlet_shield = maxf(gauntlet_shield - 2.0 * delta, 0.0)
		_update_stamina_and_momentum_bars()
		
	# R key Hold Detection (Rising Uppercut vs Meteor Strike)
	if active_w == Weapon.GAUNTLET and r_timer_active:
		r_hold_timer += delta
		if r_hold_timer >= 0.5 and not has_triggered_r_ult:
			has_triggered_r_ult = true
			r_timer_active = false
			_gauntlet_meteor_strike()
			
	# F key Hold Detection (Seismic Slam vs Power Block)
	if active_w == Weapon.GAUNTLET and f_timer_active_gauntlet:
		f_hold_timer_gauntlet += delta
		if f_hold_timer_gauntlet >= 0.4 and not is_blocking:
			is_blocking = true

	# RMB Rocket Punch Charge check
	if active_w == Weapon.GAUNTLET:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_reloading and not is_blocking:
			if not rocket_punch_charging and fire_timer <= 0.0:
				rocket_punch_charging = true
				rocket_punch_charge_timer = 0.0
				play_sound("clothBelt2", 0.7, 0.9, 1.0)
			elif rocket_punch_charging:
				rocket_punch_charge_timer = minf(rocket_punch_charge_timer + delta, 1.0)
		else:
			if rocket_punch_charging:
				_gauntlet_rocket_punch_release()
				rocket_punch_charging = false
				rocket_punch_charge_timer = 0.0

	# Update active Gauntlet charge sphere FX
	if active_w == Weapon.GAUNTLET and rocket_punch_charging:
		if charge_sphere_mesh == null or not is_instance_valid(charge_sphere_mesh):
			charge_sphere_mesh = MeshInstance3D.new()
			var sph = SphereMesh.new()
			sph.radius = 1.0
			sph.height = 2.0
			charge_sphere_mesh.mesh = sph
			var mat = StandardMaterial3D.new()
			mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(1.0, 0.1, 0.6, 0.45)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.1, 0.6)
			mat.emission_energy_multiplier = 2.5
			charge_sphere_mesh.material_override = mat
			get_tree().current_scene.add_child(charge_sphere_mesh)
		
		var charge_lvl = clampf(rocket_punch_charge_timer / 1.0, 0.0, 1.0)
		var sph_scale = lerp(0.08, 0.42, charge_lvl)
		charge_sphere_mesh.scale = Vector3.ONE * sph_scale
		var hand_offset = global_transform.basis * Vector3(0.4 * camera_shoulder, 1.0, -0.6)
		charge_sphere_mesh.global_position = global_position + hand_offset
	else:
		if charge_sphere_mesh and is_instance_valid(charge_sphere_mesh):
			charge_sphere_mesh.queue_free()
			charge_sphere_mesh = null

	# Update active Gauntlet blocking shield FX
	if active_w == Weapon.GAUNTLET and is_blocking:
		if block_shield_mesh == null or not is_instance_valid(block_shield_mesh):
			block_shield_mesh = MeshInstance3D.new()
			var qd = QuadMesh.new()
			qd.size = Vector2(1.6, 1.6)
			block_shield_mesh.mesh = qd
			var mat = StandardMaterial3D.new()
			mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(1.0, 0.1, 0.6, 0.22)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.1, 0.6)
			mat.emission_energy_multiplier = 1.8
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			block_shield_mesh.material_override = mat
			get_tree().current_scene.add_child(block_shield_mesh)
		
		var shield_offset = -camera.global_transform.basis.z.normalized() * 0.75
		block_shield_mesh.global_position = camera.global_position + shield_offset
		block_shield_mesh.look_at(camera.global_position, Vector3.UP)
	else:
		if block_shield_mesh and is_instance_valid(block_shield_mesh):
			block_shield_mesh.queue_free()
			block_shield_mesh = null

	# Hold F Quick Melee check
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_key_pressed(KEY_F):
		if active_w == Weapon.GREATSWORD:
			is_blocking = true
		elif active_w == Weapon.GAUNTLET:
			pass
		else:
			if f_timer_active and not has_triggered_f_melee:
				f_hold_timer += delta
				if f_hold_timer >= 0.25:
					var can_trigger = true
					if fire_timer > 0.0:
						var w_rate = weapons[active_w].fire_rate if (active_w != -1 and weapons.has(active_w)) else 0.4
						if fire_timer > w_rate * 0.5:
							can_trigger = false
							
					if can_trigger:
						fire_timer = 0.0
						action_anim_lock_timer = 0.0
						
						var melee_w = weapon_slots[2]
						if melee_w == Weapon.GREATSWORD:
							_greatsword_attack()
						elif melee_w == Weapon.KNIFE:
							_knife_attack()
						else:
							_shove_attack()
						has_triggered_f_melee = true
	else:
		if active_w == Weapon.GREATSWORD or active_w == Weapon.GAUNTLET:
			is_blocking = false

	# Process Interactive Items
	_process_interaction(delta)

	# Apply gravity and air slide
	if not is_on_floor():
		if Input.is_key_pressed(KEY_CTRL) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_air_sliding and slide_cooldown_timer <= 0.0 and not is_blocking:
			var has_move_input = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D)
			if has_move_input:
				_start_air_slide()
		
		if is_air_sliding:
			velocity.y = -9.0
		else:
			velocity.y -= gravity * delta
			if Input.is_key_pressed(KEY_CTRL) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_blocking:
				queue_landing_slide = true
	else:
		air_dash_count = 0
		has_air_dashed = false
		if is_air_sliding:
			is_air_sliding = false
			is_sliding = true
		elif queue_landing_slide:
			queue_landing_slide = false
			var has_move_input = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D)
			var horizontal_speed = Vector2(velocity.x, velocity.z).length()
			if has_move_input or horizontal_speed > 1.0:
				_start_slide()
				velocity.x = slide_direction.x * SLIDE_SPEED
				velocity.z = slide_direction.z * SLIDE_SPEED

	# Determine movement speed and heights
	if is_grappling:
		var dir = (grapple_target_pos - global_position).normalized()
		velocity = dir * 26.0
		move_and_slide()
		if global_position.distance_to(grapple_target_pos) < 2.2:
			is_grappling = false
			velocity += Vector3.UP * 4.0
			show_status_indicator("⚡ 战术钩爪到达目标点！", Color(0.2, 0.95, 1.0))
			if abilities_node and abilities_node.has_method("_clean_grapple_visuals"):
				abilities_node._clean_grapple_visuals()
		return

	var speed = WALK_SPEED
	var target_height = 2.0
	var target_pivot_y = 1.5

	if is_sliding or is_air_sliding:
		slide_timer -= delta
		custom_inertia_speed = maxf(SLIDE_SPEED, custom_inertia_speed - delta * 4.0)
		speed = custom_inertia_speed
		target_height = 0.9
		target_pivot_y = 0.7
		if slide_timer <= 0.0:
			_end_slide()
	elif is_dashing:
		dash_timer -= delta
		var base_dash_speed = 6.0 if is_fatigued_dash else DASH_SPEED
		custom_inertia_speed = maxf(base_dash_speed, custom_inertia_speed - delta * 5.0)
		speed = custom_inertia_speed
		target_height = 2.0
		target_pivot_y = 1.5
		if dash_timer <= 0.0:
			_end_dash()
	elif is_blocking:
		speed = 1.5
		target_height = 1.8
		target_pivot_y = 1.4
	elif rocket_punch_charging:
		speed = WALK_SPEED * 0.35
		target_height = 1.9
		target_pivot_y = 1.45
		if Input.is_key_pressed(KEY_SPACE) and is_on_floor() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if stamina >= 15.0 and not is_stamina_fatigued:
				velocity.y = JUMP_VELOCITY
				stamina -= 15.0
				play_sound("cloth1", 0.95, 1.05, 0.0)
			elif is_stamina_fatigued and momentum >= 15.0 and not is_momentum_overheated:
				velocity.y = JUMP_VELOCITY
				momentum -= 15.0
				play_sound("cloth1", 0.95, 1.05, 0.0)
	else:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and is_on_floor():
			if Input.is_key_pressed(KEY_SHIFT) and Input.is_key_pressed(KEY_CTRL) and velocity.length() > 1.0 and slide_cooldown_timer <= 0.0:
				_start_slide()
		
		if not is_sliding and not is_dashing and not is_air_sliding:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				if is_prone and is_on_floor():
					speed = PRONE_SPEED
					target_height = 0.6
					target_pivot_y = 0.38
					is_crouching = true
				elif Input.is_key_pressed(KEY_SHIFT) and is_on_floor():
					if is_currently_sprinting:
						speed = SPRINT_SPEED
						is_prone = false
						is_crouching = false
					else:
						speed = WALK_SPEED
						is_crouching = false
				elif Input.is_key_pressed(KEY_CTRL):
					speed = CROUCH_SPEED
					target_height = 1.2
					target_pivot_y = 0.9
					is_prone = false
					is_crouching = true
				elif Input.is_key_pressed(KEY_ALT):
					speed = WALK_SLOW_SPEED
					is_crouching = false
				else:
					is_crouching = false

			if Input.is_key_pressed(KEY_SPACE) and is_on_floor() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				if is_prone:
					is_prone = false # 跳跃脱离卧倒
				if stamina >= 15.0 and not is_stamina_fatigued:
					velocity.y = JUMP_VELOCITY
					stamina -= 15.0
					play_sound("cloth1", 0.95, 1.05, 0.0)
				elif is_stamina_fatigued and momentum >= 15.0 and not is_momentum_overheated:
					velocity.y = JUMP_VELOCITY
					momentum -= 15.0
					play_sound("cloth1", 0.95, 1.05, 0.0)
					show_status_indicator("MOMENTUM CONVERT JUMP (动量转化跳跃)", Color(0.15, 0.65, 0.95))
				else:
					if is_stamina_fatigued:
						if is_momentum_overheated:
							show_status_indicator("FATIGUED & OVERHEATED (体能耗尽，无法跳跃)", Color(1.0, 0.4, 0.1))
						else:
							show_status_indicator("OUT OF MOMENTUM (动量不足以转化)", Color(1.0, 0.4, 0.1))
					else:
						show_status_indicator("OUT OF STAMINA (体力不足)", Color(1.0, 0.7, 0.2))

	# Smoothly interpolate heights
	var next_height = lerp(collision_shape.shape.height, target_height, delta * 12.0)
	collision_shape.shape.height = next_height
	collision_shape.position.y = next_height / 2.0
	
	camera_pivot.position.y = lerp(camera_pivot.position.y, target_pivot_y, delta * 12.0)

	# Camera posture interpolation
	var target_fov = 75.0
	var target_spring_arm_pos = Vector3(1.35 * camera_shoulder, 0.3, 0.0)
	var target_spring_length = custom_camera_distance

	if is_first_person:
		var lean_x = 0.0
		var target_lean_z = 0.0
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if Input.is_key_pressed(KEY_Q) or (Input.is_key_pressed(KEY_V) and Input.is_key_pressed(KEY_Q)):
				lean_x = -0.3
				target_lean_z = deg_to_rad(12.0)
			elif Input.is_key_pressed(KEY_E) or (Input.is_key_pressed(KEY_V) and Input.is_key_pressed(KEY_E)):
				lean_x = 0.3
				target_lean_z = deg_to_rad(-12.0)
				
		target_spring_arm_pos = Vector3(lean_x, 0.1, 0.0)
		target_spring_length = 0.0
		camera.rotation.z = lerp(camera.rotation.z, target_lean_z, delta * 10.0)
	else:
		# Automatic shoulder swap behind cover when aiming in TPS
		var is_ads = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and active_w != Weapon.GAUNTLET
		if is_ads:
			var space_state = get_world_3d().direct_space_state
			var char_forward = -global_transform.basis.z.normalized()
			var char_right = global_transform.basis.x.normalized()
			
			var left_start = global_position + Vector3(0, 1.2, 0) - char_right * 0.5
			var left_end = left_start + char_forward * 1.8
			var query_left = PhysicsRayQueryParameters3D.create(left_start, left_end, 1)
			query_left.exclude = [get_rid()]
			var result_left = space_state.intersect_ray(query_left)
			if not result_left.is_empty():
				var col = result_left.collider
				if col.is_in_group("Enemy") or (col.get_parent() and col.get_parent().is_in_group("Enemy")) or col.has_method("take_damage") or col.has_method("take_limb_damage"):
					result_left = {}
			
			var right_start = global_position + Vector3(0, 1.2, 0) + char_right * 0.5
			var right_end = right_start + char_forward * 1.8
			var query_right = PhysicsRayQueryParameters3D.create(right_start, right_end, 1)
			query_right.exclude = [get_rid()]
			var result_right = space_state.intersect_ray(query_right)
			if not result_right.is_empty():
				var col = result_right.collider
				if col.is_in_group("Enemy") or (col.get_parent() and col.get_parent().is_in_group("Enemy")) or col.has_method("take_damage") or col.has_method("take_limb_damage"):
					result_right = {}
			
			if not result_left.is_empty() and result_right.is_empty():
				camera_shoulder = 1.0
			elif not result_right.is_empty() and result_left.is_empty():
				camera_shoulder = -1.0
			else:
				camera_shoulder = preferred_camera_shoulder
		else:
			camera_shoulder = preferred_camera_shoulder

		var lean_x = 0.0
		var target_lean_z = 0.0
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if is_ads:
				# Straight clean ADS camera alignment without sideways tilt
				lean_x = 0.0
				target_lean_z = 0.0
			else:
				lean_x = 0.0
				target_lean_z = 0.0

		camera.rotation.z = lerp(camera.rotation.z, target_lean_z, delta * 10.0)
		
		# TPS Dynamic offsets
		if is_sliding or is_air_sliding:
			target_spring_arm_pos = Vector3((0.9 + lean_x) * camera_shoulder, 0.12, 0.0)
			target_spring_length = custom_camera_distance * 0.8
		elif is_blocking:
			target_spring_arm_pos = Vector3((0.6 + lean_x) * camera_shoulder, 0.25, 0.0)
			target_spring_length = custom_camera_distance * 0.65
		elif is_prone and is_on_floor(): # Prone TPS camera
			target_spring_arm_pos = Vector3((0.85 + lean_x) * camera_shoulder, 0.08, 0.0)
			target_spring_length = custom_camera_distance * 0.75
		elif Input.is_key_pressed(KEY_CTRL) and is_on_floor(): # Crouch
			target_spring_arm_pos = Vector3((1.1 + lean_x) * camera_shoulder, 0.2, 0.0)
			target_spring_length = custom_camera_distance * 0.85
		elif is_currently_sprinting and is_on_floor() and velocity.length() > 1.0: # Sprint
			target_spring_arm_pos = Vector3((1.4 + lean_x) * camera_shoulder, 0.35, 0.0)
			target_spring_length = custom_camera_distance * 1.15
			target_fov = 85.0
		else:
			target_spring_arm_pos = Vector3((1.35 + lean_x) * camera_shoulder, 0.3, 0.0)
			target_spring_length = custom_camera_distance
			
		# TPS ADS zoom (Precise straight over-the-shoulder view!)
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and active_w != Weapon.GAUNTLET:
			target_fov = 42.0
			if active_w != -1:
				target_fov = weapons[active_w].ads_fov
			target_spring_arm_pos = Vector3(0.42 * camera_shoulder, 0.32, 0.0)
			target_spring_length = 1.35

	# Doomfist-like gauntlet dynamic camera work!
	if active_w == Weapon.GAUNTLET:
		if rocket_punch_charging:
			target_fov = 85.0
			target_spring_length = custom_camera_distance * 1.15
			target_spring_arm_pos = Vector3(1.4 * camera_shoulder, 0.25, 0.0)
			camera.h_offset = randf_range(-0.015, 0.015)
			camera.v_offset = randf_range(-0.015, 0.015)
		elif is_punching:
			target_fov = 68.0
			target_spring_length = custom_camera_distance * 0.9
			target_spring_arm_pos = Vector3(1.1 * camera_shoulder, 0.35, 0.0)
		elif is_slamming:
			target_fov = 88.0
			target_spring_length = custom_camera_distance * 1.2
			target_spring_arm_pos = Vector3(1.35 * camera_shoulder, 0.1, 0.0)
		elif is_using_ult:
			target_fov = 100.0
			target_spring_length = custom_camera_distance * 1.8
			target_spring_arm_pos = Vector3(0.0, 1.2, 0.0)
			camera_pivot.rotation.x = lerp_angle(camera_pivot.rotation.x, deg_to_rad(-75.0), delta * 5.0)

		# Global Stealth Meter Calculation Across All Enemies & AI Behaviors in Scene
		var max_alert: float = 0.0
		
		# 1. Direct query on AIBehavior nodes
		var ai_nodes = get_tree().get_nodes_in_group("ai_behaviors")
		for ai in ai_nodes:
			if is_instance_valid(ai):
				if "is_alerted" in ai and ai.is_alerted:
					max_alert = 1.0
					break
				elif "detection_progress" in ai and ai.detection_progress > max_alert:
					max_alert = ai.detection_progress

		# 2. Fallback query on Enemy character bodies
		if max_alert < 1.0:
			var enemies = get_tree().get_nodes_in_group("Enemy")
			if enemies.size() == 0:
				enemies = get_tree().get_nodes_in_group("enemies")
			for e in enemies:
				if is_instance_valid(e):
					var e_alerted = e.get("is_stealth_alerted") if "is_stealth_alerted" in e else false
					if e_alerted:
						max_alert = 1.0
						break

		enemy_detection_ratio = max_alert

		# Process PlayerAbilities frame updates
		if abilities_node:
			if abilities_node.has_method("update_abilities"):
				abilities_node.update_abilities(delta)
			if abilities_node.has_method("process_grapple"):
				abilities_node.process_grapple(delta)
			if abilities_node.has_method("check_stealth_takedown"):
				abilities_node.check_stealth_takedown(delta)

		var stealth_meter = get_tree().current_scene.find_child("StealthHUDMeter", true, false) if get_tree().current_scene else null
		if stealth_meter and stealth_meter.has_method("update_stealth_state"):
			var is_crouch = Input.is_key_pressed(KEY_CTRL)
			stealth_meter.update_stealth_state(enemy_detection_ratio, is_crouch)

		# Camera FOV & Spring Arm Dynamic Perspective & 1st Person Iron Sight ADS Logic
		active_w = weapon_slots[current_slot]
		var is_aiming_right = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and active_w != Weapon.GAUNTLET
		var is_sniper_aiming = is_aiming_right and active_w == Weapon.SNIPER
		
		# Smoothly decay recoil impulses over time
		fp_recoil_z = lerp(fp_recoil_z, 0.0, delta * 18.0)
		fp_recoil_pitch = lerp(fp_recoil_pitch, 0.0, delta * 18.0)
		fp_recoil_roll = lerp(fp_recoil_roll, 0.0, delta * 18.0)

		if is_first_person:
			target_spring_arm_pos = Vector3(0.0, 1.5, 0.0)
			target_spring_length = 0.0
			
			if active_weapon_instance and is_instance_valid(active_weapon_instance):
				active_weapon_instance.visible = false
			if weapon_attachment and is_instance_valid(weapon_attachment):
				weapon_attachment.visible = false
			if model_node:
				model_node.visible = false
				
			# Calculate Viewmodel Running & Jogging Rhythmic Bobbing
			var move_speed_h = Vector2(velocity.x, velocity.z).length()
			var bob_x = 0.0
			var bob_y = 0.0
			
			if is_on_floor() and move_speed_h > 0.5:
				var speed_mult = 1.5 if is_currently_sprinting else 1.0
				fp_viewmodel_bob_time += delta * 10.0 * speed_mult
				bob_x = sin(fp_viewmodel_bob_time * 0.5) * 0.035 * speed_mult
				bob_y = abs(cos(fp_viewmodel_bob_time)) * 0.025 * speed_mult
				# Enhanced weapon rotation sway — 大幅左右翻滚+俯仰
				fp_sway_roll = sin(fp_viewmodel_bob_time * 0.5) * 6.0 * speed_mult
				fp_sway_pitch = cos(fp_viewmodel_bob_time) * 3.5 * speed_mult
				if is_currently_sprinting and velocity.length() > 3.0:
					fp_sway_pitch += 8.0  # sprint forward tilt
					fp_sway_roll *= 1.3   # sprint exaggerated roll
			else:
				fp_viewmodel_bob_time += delta * 2.0
				bob_x = sin(fp_viewmodel_bob_time) * 0.003
				bob_y = cos(fp_viewmodel_bob_time * 0.7) * 0.003
				fp_sway_roll = lerp(fp_sway_roll, sin(fp_viewmodel_bob_time * 0.3) * 0.5, delta * 4.0)
				fp_sway_pitch = lerp(fp_sway_pitch, cos(fp_viewmodel_bob_time * 0.2) * 0.3, delta * 4.0)

			if is_sniper_aiming:
				# Sniper Aiming in 1st Person: Hide 1st person gun mesh & 10° optical zoom!
				target_fov = 10.0
				if fp_weapon_instance and is_instance_valid(fp_weapon_instance):
					fp_weapon_instance.visible = false
			elif is_aiming_right:
				# Rifle/Pistol/Shotgun Iron Sight ADS in 1st Person: Slide barrel to center crosshair!
				target_fov = 55.0
				if fp_weapon_instance and is_instance_valid(fp_weapon_instance):
					fp_weapon_instance.visible = true
					# 机瞄状态下的走路晃动 (幅度较小但仍可见)
					var ads_bob_x = bob_x * 0.4
					var ads_bob_y = bob_y * 0.4
					var ads_sway_r = fp_sway_roll * 0.25
					var ads_sway_p = fp_sway_pitch * 0.25
					var target_ads_pos = Vector3(-0.16, -0.13 - fp_landing_dip * 0.3, -0.28) + Vector3(ads_bob_x, ads_bob_y, fp_recoil_z)
					fp_weapon_instance.position = fp_weapon_instance.position.lerp(target_ads_pos, delta * 18.0)
					fp_weapon_instance.rotation_degrees = Vector3(fp_recoil_pitch * 25.0 + ads_sway_p, 0.0, fp_recoil_roll * 20.0 + ads_sway_r)
			else:
				# Hipfire Mode in 1st Person
				if is_currently_sprinting and velocity.length() > 3.0:
					target_fov = 92.0
				else:
					target_fov = 85.0
				if fp_weapon_instance and is_instance_valid(fp_weapon_instance):
					fp_weapon_instance.visible = true
					if is_reloading:
						# 第一人称换弹动画: 枪身下沉+旋转
						var reload_progress = 1.0 - (reload_timer / max(weapons[weapon_slots[current_slot]].reload_time, 0.01))
						var dip = sin(reload_progress * PI) * 0.25
						var roll = sin(reload_progress * PI) * 35.0
						var reload_pos = Vector3(0.20, -0.18 - dip, -0.38 + dip * 0.3)
						fp_weapon_instance.position = fp_weapon_instance.position.lerp(reload_pos, delta * 12.0)
						fp_weapon_instance.rotation_degrees = Vector3(-dip * 60.0, roll * 0.5, roll)
					else:
						var target_hip_pos = Vector3(0.20, -0.18 - fp_landing_dip, -0.38) + Vector3(bob_x, bob_y, fp_recoil_z)
						if is_prone:
							# 第一人称匍匐趴下倾斜
							target_hip_pos = Vector3(0.18, -0.25 - fp_landing_dip, -0.34) + Vector3(bob_x * 0.5, bob_y * 0.5, fp_recoil_z)
						fp_weapon_instance.position = fp_weapon_instance.position.lerp(target_hip_pos, delta * 15.0)
						fp_weapon_instance.rotation_degrees = Vector3(fp_recoil_pitch * 45.0 + fp_sway_pitch, fp_sway_roll * 0.3, fp_recoil_roll * 40.0 + fp_sway_roll)
		else:
			if fp_weapon_instance and is_instance_valid(fp_weapon_instance):
				fp_weapon_instance.visible = false
			if active_weapon_instance and is_instance_valid(active_weapon_instance):
				active_weapon_instance.visible = not is_sniper_aiming
				active_weapon_instance.position = active_weapon_instance.position.lerp(Vector3(0.0, -0.04, 0.04), delta * 18.0)
			if weapon_attachment and is_instance_valid(weapon_attachment):
				weapon_attachment.visible = not is_sniper_aiming
			if model_node:
				model_node.visible = not is_sniper_aiming
				
			if is_sniper_aiming:
				target_fov = 10.0
				target_spring_arm_pos = Vector3(0.0, 1.5, 0.0)
				target_spring_length = 0.0
			elif is_aiming_right:
				target_spring_arm_pos = Vector3(0.65, 1.5, 0.0)
				target_spring_length = 1.4
				target_fov = 65.0
			else:
				target_spring_arm_pos = Vector3(0.55, 1.5, 0.0)
				target_spring_length = custom_camera_distance
				target_fov = 75.0

		camera.fov = lerp(camera.fov, target_fov, delta * 10.0)
	spring_arm.position = lerp(spring_arm.position, target_spring_arm_pos, delta * 12.0)
	spring_arm.spring_length = lerp(spring_arm.spring_length, target_spring_length, delta * 12.0)

	# Procedural ADS weapon sway/bob when aiming and moving
	var is_ads = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if is_ads and velocity.length() > 0.5 and is_on_floor() and action_anim_lock_timer <= 0.0:
		var move_speed = clampf(velocity.length() / 6.0, 0.3, 1.0)
		ads_sway_timer += delta * 8.0 * move_speed
		var bob_h = sin(ads_sway_timer) * 0.012 * move_speed
		var bob_v = sin(ads_sway_timer * 2.0) * 0.008 * move_speed
		camera.h_offset = lerp(camera.h_offset, bob_h, delta * 10.0)
		camera.v_offset = lerp(camera.v_offset, bob_v, delta * 10.0)
	elif is_ads:
		# Aiming but standing still: subtle idle breathing sway
		ads_sway_timer += delta * 1.5
		var breath_h = sin(ads_sway_timer) * 0.003
		var breath_v = sin(ads_sway_timer * 0.7) * 0.002
		camera.h_offset = lerp(camera.h_offset, breath_h, delta * 6.0)
		camera.v_offset = lerp(camera.v_offset, breath_v, delta * 6.0)
	else:
		ads_sway_timer = 0.0
		camera.h_offset = lerp(camera.h_offset, 0.0, delta * 10.0)
		camera.v_offset = lerp(camera.v_offset, 0.0, delta * 10.0)

	# Handle Sniper Scope UI and player model visibility
	var is_aiming_sniper = false
	if active_w == Weapon.SNIPER and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		is_aiming_sniper = true
		
	var main_scene = get_tree().current_scene
	if main_scene and main_scene.has_method("toggle_sniper_scope"):
		main_scene.toggle_sniper_scope(is_aiming_sniper)
		
	_update_model_visibility()

	# Apply movement velocity with INERTIA (Source Engine / Titanfall 2 Style)
	if is_sliding or is_air_sliding:
		velocity.x = slide_direction.x * speed
		velocity.z = slide_direction.z * speed
	elif is_dashing:
		velocity.x = dash_direction.x * speed
		velocity.z = dash_direction.z * speed
	else:
		var input_dir = Vector2.ZERO
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
				input_dir.y -= 1
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				input_dir.y += 1
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
				input_dir.x -= 1
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
				input_dir.x += 1
		
		input_dir = input_dir.normalized()
		var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		
		if is_on_floor():
			has_air_dashed = false
			if direction:
				velocity.x = lerp(velocity.x, direction.x * speed, delta * 8.0)
				velocity.z = lerp(velocity.z, direction.z * speed, delta * 8.0)
			else:
				velocity.x = lerp(velocity.x, 0.0, delta * 8.0)
				velocity.z = lerp(velocity.z, 0.0, delta * 8.0)
		else:
			var current_horiz_vel = Vector3(velocity.x, 0.0, velocity.z)
			var current_speed = current_horiz_vel.length()
			
			if direction:
				if current_speed > speed:
					var target_vel = direction * current_speed
					var steer_speed = 1.8 * delta
					var new_vel = current_horiz_vel.lerp(target_vel, steer_speed)
					new_vel *= (1.0 - 0.4 * delta)
					velocity.x = new_vel.x
					velocity.z = new_vel.z
				else:
					velocity.x = lerp(velocity.x, direction.x * speed, delta * 2.5)
					velocity.z = lerp(velocity.z, direction.z * speed, delta * 2.5)
			else:
				var decay = 0.5 * delta
				velocity.x *= (1.0 - decay)
				velocity.z *= (1.0 - decay)

	move_and_slide()

	# Dynamic Model Rotation: Face movement direction when not aiming, lock to forward when aiming
	if model_node and velocity.length() > 0.1:
		var is_aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		var is_locked = is_aiming or is_blocking or (action_anim_lock_timer > 0.0 and not is_sliding and not is_dashing and not is_air_sliding)
		
		if is_locked:
			# Smoothly rotate model back to facing standard forward (PI)
			model_node.rotation.y = lerp_angle(model_node.rotation.y, PI, delta * 15.0)
		else:
			# Smoothly rotate model to face movement direction
			var move_dir_horizontal = Vector3(velocity.x, 0, velocity.z).normalized()
			if move_dir_horizontal.length() > 0.05:
				var local_dir = global_transform.basis.inverse() * move_dir_horizontal
				var target_angle = atan2(local_dir.x, local_dir.z)
				model_node.rotation.y = lerp_angle(model_node.rotation.y, target_angle, delta * 12.0)
	elif model_node:
		# When standing still, smoothly return to default forward orientation (PI)
		model_node.rotation.y = lerp_angle(model_node.rotation.y, PI, delta * 10.0)

	_process_hover_detection()
	_process_firing(delta)
	_process_auto_pickup(delta)
	_update_character_animation(delta)
	_update_gauntlet_charge_bar()
	_process_tac_device_hud(delta)

	# ========== 投掷物 3D 抛物线预览 ==========
	if current_slot == 3:
		if trajectory_node == null or not is_instance_valid(trajectory_node):
			var TrajectoryScript = load("res://player/trajectory_line.gd")
			if TrajectoryScript:
				trajectory_node = Node3D.new()
				trajectory_node.set_script(TrajectoryScript)
				get_tree().current_scene.call_deferred("add_child", trajectory_node)
				
		if trajectory_node and is_instance_valid(trajectory_node):
			if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or is_throwing:
				var charge_ratio = clampf(throw_charge_timer / MAX_THROW_CHARGE, 0.0, 1.0)
				var throw_force = lerp(MIN_THROW_FORCE, MAX_THROW_FORCE, charge_ratio) if is_throwing else 16.0
				var throw_dir = -camera.global_transform.basis.z.normalized()
				throw_dir.y += 0.25
				throw_dir = throw_dir.normalized()
				var start_p = camera.global_transform.origin + throw_dir * 0.8
				trajectory_node.update_trajectory(start_p, throw_dir, throw_force, gravity, get_world_3d().direct_space_state)
			else:
				trajectory_node.hide_trajectory()
	elif trajectory_node and is_instance_valid(trajectory_node):
		trajectory_node.hide_trajectory()

	# Procedural skeletal leaning (Q/E) + pitch-driven spine aiming calculations
	if skeleton and spine_bone_idx != -1:
		var target_lean_angle = 0.0
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if Input.is_key_pressed(KEY_Q):
				target_lean_angle = 0.22
			elif Input.is_key_pressed(KEY_E):
				target_lean_angle = -0.22
		
		current_lean_angle = lerp(current_lean_angle, target_lean_angle, delta * 10.0)
		
		var is_ads_aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		var target_pitch = 0.0
		if is_ads_aiming:
			target_pitch = camera_pivot.rotation.x * 0.7
			
		current_pitch_angle = lerp(current_pitch_angle, target_pitch, delta * 15.0)

func _process(delta):
	if skeleton and spine_bone_idx != -1:
		var lean_q = Quaternion(Vector3(0, 0, 1), current_lean_angle)
		var pitch_q = Quaternion(Vector3(1, 0, 0), current_pitch_angle)
		skeleton.set_bone_pose_rotation(spine_bone_idx, pitch_q * lean_q)
		

func _process_interaction(delta):
	var current_hovered_interactable: Node3D = null
	
	if ray_cast.is_colliding():
		var hit_pos = ray_cast.get_collision_point()
		var dist = global_transform.origin.distance_to(hit_pos)
		if dist <= 3.0:
			var hit_obj = ray_cast.get_collider()
			if hit_obj and hit_obj.is_in_group("Interactable"):
				current_hovered_interactable = hit_obj
				
	if current_hovered_interactable != last_hovered_interactable:
		if last_hovered_interactable and is_instance_valid(last_hovered_interactable):
			if last_hovered_interactable.has_method("set_hovered"):
				last_hovered_interactable.set_hovered(false)
		if current_hovered_interactable:
			if current_hovered_interactable.has_method("set_hovered"):
				current_hovered_interactable.set_hovered(true)
		last_hovered_interactable = current_hovered_interactable

	var main = get_tree().current_scene
	if last_hovered_interactable and is_instance_valid(last_hovered_interactable):
		var item_name = last_hovered_interactable.weapon_name if "weapon_name" in last_hovered_interactable else "Item"
		
		if main and main.has_method("update_interaction_prompt"):
			main.update_interaction_prompt(item_name, true)
			
		if Input.is_key_pressed(KEY_E) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			hold_e_timer += delta
			var progress = clampf(hold_e_timer / HOLD_E_REQUIRED, 0.0, 1.0)
			if main and main.has_method("update_interaction_progress"):
				main.update_interaction_progress(progress)
				
			if hold_e_timer >= HOLD_E_REQUIRED:
				hold_e_timer = 0.0
				if main and main.has_method("update_interaction_progress"):
					main.update_interaction_progress(0.0)
				
				if last_hovered_interactable.get("is_ammo_box") == true:
					_refill_all_weapons_ammo()
				elif last_hovered_interactable.get("is_chair") == true:
					sit_on_chair(last_hovered_interactable)
				else:
					_swap_weapon_with_pickup(last_hovered_interactable)
		else:
			hold_e_timer = 0.0
			if main and main.has_method("update_interaction_progress"):
				main.update_interaction_progress(0.0)
	else:
		hold_e_timer = 0.0
		if main and main.has_method("update_interaction_prompt"):
			main.update_interaction_prompt("", false)

func _swap_weapon_with_pickup(pickup: Node3D):
	var pickup_type = pickup.weapon_type
	var pickup_ammo = pickup.ammo
	var pickup_reserve = pickup.reserve_ammo
	
	var slot_index = 0
	if pickup_type in [Weapon.RIFLE, Weapon.SNIPER, Weapon.SHOTGUN, Weapon.GREATSWORD, Weapon.GAUNTLET]:
		slot_index = 0
	elif pickup_type == Weapon.PISTOL:
		slot_index = 1
	elif pickup_type == Weapon.KNIFE:
		slot_index = 2

	var old_w = weapon_slots[slot_index]
	if old_w != -1:
		_spawn_pickup_for_weapon(old_w)

	weapon_slots[slot_index] = pickup_type
	weapons[pickup_type].ammo = pickup_ammo
	weapons[pickup_type].reserve_ammo = pickup_reserve
	
	current_slot = slot_index
	is_reloading = false
	reload_timer = 0.0
	
	pickup.queue_free()
	last_hovered_interactable = null
	_update_hud()
	_update_weapon_mesh()

func _drop_current_weapon():
	var active_w = weapon_slots[current_slot]
	if active_w == -1:
		return
		
	_spawn_pickup_for_weapon(active_w)
	weapon_slots[current_slot] = -1
	is_reloading = false
	reload_timer = 0.0
	_update_hud()
	_update_weapon_mesh()

func _spawn_pickup_for_weapon(w_type: Weapon):
	var w_data = weapons[w_type]
	var pickup_scene = load("res://weapon/weapon_pickup.tscn")
	var pickup = pickup_scene.instantiate()
	
	pickup.weapon_type = w_type
	pickup.ammo = w_data.ammo
	pickup.reserve_ammo = w_data.reserve_ammo
	pickup.weapon_name = w_data.name
	
	pickup.global_position = global_position + (-global_transform.basis.z * 1.2) + Vector3(0, 0.5, 0)
	get_tree().current_scene.add_child(pickup)
	
	var push_force = (-global_transform.basis.z * 5.0) + Vector3(0, 2.0, 0)
	pickup.apply_impulse(push_force)

func _process_firing(delta):
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or is_sliding or is_dashing or is_air_sliding or is_reloading or is_blocking or is_controlling_tac_device:
		return
	
	# ========== 投掷道具蓄力抛出 Throwable Charge & Release ==========
	if current_slot == 3:
		var t_data = throwables[current_throwable]
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			if t_data.count <= 0:
				if not is_throwing:
					show_status_indicator("⚠️ " + t_data.name + " 已用完！", Color(1.0, 0.4, 0.2))
					is_throwing = true  # prevent spam
				return
			if not is_throwing:
				is_throwing = true
				throw_charge_timer = 0.0
				play_sound("clothBelt2", 0.8, 1.0, 1.0)
			throw_charge_timer = minf(throw_charge_timer + delta, MAX_THROW_CHARGE)
		else:
			if is_throwing and throw_charge_timer > 0.0:
				# 松开 = 抛出 Release = throw
				_throw_projectile()
			is_throwing = false
			throw_charge_timer = 0.0
		return
	
	# ========== 战术设备手持抛出 Tactical Device Deploy ==========
	if current_slot == 4 and tac_device_held:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and trigger_released:
			trigger_released = false
			_deploy_tactical_device()
		elif not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			trigger_released = true
		return
		
	var active_w = weapon_slots[current_slot]
	if active_w == -1:
		return
		
	var w_data = weapons[active_w]
	
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if active_w == Weapon.GAUNTLET:
			if trigger_released and fire_timer <= 0.0:
				_shoot_gauntlet_hand_cannon()
				trigger_released = false
		elif active_w in [Weapon.KNIFE, Weapon.GREATSWORD]:
			if fire_timer <= 0.0:
				if active_w == Weapon.GREATSWORD:
					_greatsword_attack()
				else:
					_knife_attack()
		elif w_data.is_auto:
			if fire_timer <= 0.0:
				_shoot()
		else:
			if trigger_released and fire_timer <= 0.0:
				_shoot()
				trigger_released = false
	else:
		trigger_released = true

func _switch_slot(slot_index: int):
	if is_reloading or slot_index == current_slot:
		return
	is_throwing = false
	throw_charge_timer = 0.0
	tac_device_held = false
	current_slot = slot_index
	_update_hud()
	_update_weapon_mesh()

func _cycle_slot(direction: int):
	if is_reloading:
		return
	# 只在前3个武器槽位之间循环（滚轮不切换到投掷/战术）
	var new_slot = (current_slot + direction) % 3
	if new_slot < 0:
		new_slot = 2
	_switch_slot(new_slot)

func _cycle_throwable():
	# 在4种投掷道具之间轮换 Cycle between throwable types
	var types = [Throwable.GRENADE, Throwable.FLASHBANG, Throwable.INCENDIARY, Throwable.SMOKE]
	var idx = types.find(current_throwable)
	idx = (idx + 1) % types.size()
	current_throwable = types[idx]
	var t_data = throwables[current_throwable]
	show_status_indicator("🔄 投掷物切换: " + t_data.name + " x" + str(t_data.count), Color(0.9, 0.8, 0.2))
	_update_hud()
	_update_weapon_mesh()

func _cycle_tac_gear():
	if is_controlling_tac_device:
		return
	var gears = [TacGear.DRONE, TacGear.RECON_CAR, TacGear.I_FIELD_SHIELD]
	var idx = gears.find(current_tac_gear)
	idx = (idx + 1) % gears.size()
	current_tac_gear = gears[idx]
	var tg_data = tac_gear_data[current_tac_gear]
	
	if current_tac_gear == TacGear.I_FIELD_SHIELD:
		tac_device_held = false
		show_status_indicator("🔄 战术装备切换: " + tg_data.name + " (按 H 直接激活/关闭护盾)", Color(0.2, 0.8, 1.0))
	else:
		tac_device_held = true
		show_status_indicator("🔄 战术装备切换: " + tg_data.name + " (按 5 手持/切换，按左键抛出，按 H 操控)", Color(0.2, 0.95, 1.0))
	
	_update_hud()
	_update_weapon_mesh()

func _start_reload():
	var active_w = weapon_slots[current_slot]
	if active_w == -1:
		return
		
	var w_data = weapons[active_w]
	if w_data.max_ammo == 0 or w_data.ammo == w_data.max_ammo or w_data.reserve_ammo <= 0:
		return
		
	is_reloading = true
	reload_timer = w_data.reload_time
	
	play_sound("metalLatch", 0.95, 1.05, 0.0)
	
	if active_w in [Weapon.RIFLE, Weapon.PISTOL, Weapon.SNIPER, Weapon.SHOTGUN]:
		_play_action_anim("Pistol_Reload", w_data.reload_time, 0.15, 1.0)
 
func _complete_reload():
	var active_w = weapon_slots[current_slot]
	if active_w != -1:
		var w_data = weapons[active_w]
		var needed = w_data.max_ammo - w_data.ammo
		var transfer = min(needed, w_data.reserve_ammo)
		
		w_data.ammo += transfer
		w_data.reserve_ammo -= transfer
	is_reloading = false
	play_sound("metalClick", 0.95, 1.05, 0.0)
	_update_hud()
 
func _start_slide():
	play_sound("clothBelt", 0.9, 1.1, 2.0)
	is_sliding = true
	slide_timer = slide_duration
	slide_cooldown_timer = slide_cooldown
	action_anim_lock_timer = 0.7
	
	var input_dir = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1
	
	var dir = Vector3.ZERO
	if input_dir != Vector2.ZERO:
		input_dir = input_dir.normalized()
		dir = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	else:
		dir = -transform.basis.z
		
	slide_direction = dir
	custom_inertia_speed = maxf(Vector2(velocity.x, velocity.z).length(), SLIDE_SPEED)
	
	var tilt_tween = create_tween()
	tilt_tween.tween_property(camera, "rotation:z", deg_to_rad(-6.0 * camera_shoulder), 0.15)

func _start_air_slide():
	is_air_sliding = true
	slide_timer = slide_duration
	slide_cooldown_timer = slide_cooldown
	action_anim_lock_timer = 0.7
	
	var input_dir = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1
	
	var dir = Vector3.ZERO
	if input_dir != Vector2.ZERO:
		input_dir = input_dir.normalized()
		dir = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	else:
		dir = -transform.basis.z
		
	slide_direction = dir
	
	var tilt_tween = create_tween()
	tilt_tween.tween_property(camera, "rotation:z", deg_to_rad(-6.0 * camera_shoulder), 0.15)

func _end_slide():
	is_sliding = false
	is_air_sliding = false
	var tilt_tween = create_tween()
	tilt_tween.tween_property(camera, "rotation:z", 0.0, 0.15)

func _start_dash():
	play_sound("clothBelt2", 0.9, 1.1, 2.0)
	if is_stamina_fatigued:
		if momentum >= 20.0 and not is_momentum_overheated:
			momentum -= 20.0
			is_dashing = true
			is_fatigued_dash = false
			dash_timer = dash_duration
			slide_cooldown_timer = slide_cooldown
			action_anim_lock_timer = 0.7
			show_status_indicator("MOMENTUM CONVERT ROLL (动量转化滑步)", Color(0.15, 0.65, 0.95))
		else:
			is_dashing = true
			is_fatigued_dash = true
			dash_timer = dash_duration
			slide_cooldown_timer = 1.3
			action_anim_lock_timer = 1.2
			show_status_indicator("FATIGUED ROLL (疲劳翻滚-迟钝后摇)", Color(0.9, 0.45, 0.15))
	else:
		if stamina < 20.0:
			show_status_indicator("OUT OF STAMINA (体力不足)", Color(1.0, 0.7, 0.2))
			return
		stamina -= 20.0
		is_dashing = true
		is_fatigued_dash = false
		dash_timer = dash_duration
		slide_cooldown_timer = slide_cooldown
		action_anim_lock_timer = 0.7
	
	var input_dir = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1
		
	var dir = Vector3.ZERO
	if input_dir != Vector2.ZERO:
		input_dir = input_dir.normalized()
		dir = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	else:
		dir = -transform.basis.z
	dash_direction = dir
	custom_inertia_speed = maxf(Vector2(velocity.x, velocity.z).length(), DASH_SPEED)
	
	var tilt_tween = create_tween()
	tilt_tween.tween_property(camera, "rotation:z", deg_to_rad(-4.0 * camera_shoulder), 0.1)

func _end_dash():
	is_dashing = false
	var tilt_tween = create_tween()
	tilt_tween.tween_property(camera, "rotation:z", 0.0, 0.1)

func _melee_attack():
	# F key hold/tap branch is handled in _physics_process and _unhandled_input
	# This function is triggered as hold F quick melee
	var melee_w = weapon_slots[2]
	if melee_w == Weapon.GREATSWORD:
		_greatsword_attack()
	elif melee_w == Weapon.KNIFE:
		_knife_attack()
	else:
		_shove_attack()

func _knife_attack():
	play_sound("knifeSlice", 0.95, 1.05, 0.0)
	var w_data = weapons[Weapon.KNIFE]
	fire_timer = w_data.fire_rate
	_play_action_anim("Sword_Attack", 0.4, 0.1, 1.0)
	
	var shake = create_tween()
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	shake.tween_property(camera, "h_offset", 0.08 * camera_shoulder, 0.04)
	shake.parallel().tween_property(camera, "v_offset", -0.06, 0.04)
	shake.chain().tween_property(camera, "h_offset", -0.05 * camera_shoulder, 0.04)
	shake.parallel().tween_property(camera, "v_offset", 0.05, 0.04)
	shake.chain().tween_property(camera, "h_offset", 0.0, 0.04)
	shake.parallel().tween_property(camera, "v_offset", 0.0, 0.04)
	
	var swipe_start = global_transform.origin + global_transform.basis * Vector3(-0.5 * camera_shoulder, 0.9, -0.7)
	var swipe_end = global_transform.origin + global_transform.basis * Vector3(0.5 * camera_shoulder, 0.9, -0.7)
	create_melee_swipe_trail(swipe_start, swipe_end, 0.05)
	
	_perform_melee_hit_check(w_data.damage, 2.8, 9.0)

func _knife_quick_attack():
	play_sound("knifeSlice2", 0.95, 1.05, 0.0)
	fire_timer = 0.22
	_play_action_anim("Sword_Attack", 0.22, 0.05, 1.4)
	
	var shake = create_tween()
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	shake.tween_property(camera, "v_offset", -0.08, 0.04)
	shake.chain().tween_property(camera, "v_offset", 0.0, 0.06)
	
	var swipe_start = global_transform.origin + global_transform.basis * Vector3(-0.25 * camera_shoulder, 0.95, -0.6)
	var swipe_end = global_transform.origin + global_transform.basis * Vector3(0.25 * camera_shoulder, 0.95, -0.6)
	create_melee_swipe_trail(swipe_start, swipe_end, 0.03)
	
	_perform_melee_hit_check(4.0, 2.5, 3.0)

func _greatsword_attack():
	play_sound("chop", 0.85, 1.05, 3.0)
	var w_data = weapons[Weapon.GREATSWORD]
	fire_timer = w_data.fire_rate
	_play_action_anim("Sword_Attack", 0.8, 0.15, 1.0)
	
	var shake = create_tween()
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	shake.tween_property(camera, "h_offset", 0.18 * camera_shoulder, 0.06)
	shake.parallel().tween_property(camera, "v_offset", -0.15, 0.06)
	shake.chain().tween_property(camera, "h_offset", -0.12 * camera_shoulder, 0.06)
	shake.parallel().tween_property(camera, "v_offset", 0.12, 0.06)
	shake.chain().tween_property(camera, "h_offset", 0.0, 0.06)
	shake.parallel().tween_property(camera, "v_offset", 0.0, 0.06)
	
	var swipe_start = global_transform.origin + global_transform.basis * Vector3(-1.0 * camera_shoulder, 1.0, -1.0)
	var swipe_end = global_transform.origin + global_transform.basis * Vector3(1.0 * camera_shoulder, 1.0, -1.0)
	create_melee_swipe_trail(swipe_start, swipe_end, 0.08)
	
	var enemies = get_tree().get_nodes_in_group("Enemy")
	for enemy in enemies:
		if is_instance_valid(enemy):
			var dir_to_enemy = (enemy.global_position - global_position).normalized()
			var dist = global_position.distance_to(enemy.global_position)
			var forward = -global_transform.basis.z
			var dot = forward.dot(dir_to_enemy)
			var angle = rad_to_deg(acos(clampf(dot, -1.0, 1.0)))
			
			if dist <= 3.8 and angle <= 70.0:
				enemy.take_damage(w_data.damage, "body", self)
				
				# Equal health recovery on Greatsword damage:
				health = min(health + w_data.damage, max_health)
				_update_stamina_and_momentum_bars()
				
				var knock = dir_to_enemy * 10.0
				knock.y = 0.15
				var push_tween = enemy.create_tween()
				push_tween.tween_property(enemy, "global_position", enemy.global_position + knock * 0.25, 0.15)

func _shove_attack():
	fire_timer = 0.4
	_play_action_anim("Push", 0.3, 0.1, 2.2)
	
	var shake = create_tween()
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	shake.tween_property(camera, "h_offset", 0.0, 0.03)
	shake.parallel().tween_property(camera, "v_offset", -0.05, 0.03)
	shake.chain().tween_property(camera, "v_offset", 0.0, 0.03)
	
	var swipe_start = global_transform.origin + global_transform.basis * Vector3(-0.3 * camera_shoulder, 1.0, -0.6)
	var swipe_end = global_transform.origin + global_transform.basis * Vector3(0.3 * camera_shoulder, 1.0, -0.6)
	create_melee_swipe_trail(swipe_start, swipe_end, 0.03)
	
	_perform_melee_hit_check(0.2, 2.8, 6.0)

func _perform_melee_hit_check(dmg: float, max_dist: float, knock: float):
	if ray_cast.is_colliding():
		var hit_pos = ray_cast.get_collision_point()
		var dist = global_transform.origin.distance_to(hit_pos)
		if dist <= max_dist:
			var target = ray_cast.get_collider()
			if target and target.has_method("take_damage"):
				target.take_damage(dmg, "body", self)
				
				var enemy_body = target if target is CharacterBody3D else target.get_parent()
				if enemy_body is CharacterBody3D:
					var knock_dir = (enemy_body.global_position - global_position).normalized()
					knock_dir.y = 0.15
					var knockback = knock_dir.normalized() * knock
					
					if enemy_body.has_method("shove"):
						enemy_body.shove(knock_dir.normalized(), knock)
					else:
						var push_tween = enemy_body.create_tween()
						push_tween.tween_property(enemy_body, "global_position", enemy_body.global_position + knockback * 0.25, 0.15)

func create_melee_swipe_trail(from_pos: Vector3, to_pos: Vector3, thickness: float = 0.05):
	var trail = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	var length = from_pos.distance_to(to_pos)
	
	box_mesh.size = Vector3(thickness, thickness, length)
	trail.mesh = box_mesh
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail.material_override = mat
	
	get_tree().current_scene.add_child(trail)
	
	trail.global_position = from_pos.lerp(to_pos, 0.5)
	trail.look_at(to_pos, Vector3.UP)
	
	var tween = create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.08)
	tween.parallel().tween_property(trail, "scale:x", 0.0, 0.08)
	tween.parallel().tween_property(trail, "scale:y", 0.0, 0.08)
	tween.tween_callback(trail.queue_free)

func _process_hover_detection():
	var current_hovered_enemy: Node3D = null
	
	if ray_cast.is_colliding():
		var hit_obj = ray_cast.get_collider()
		if hit_obj and hit_obj.has_method("set_hovered"):
			current_hovered_enemy = hit_obj
			
	if current_hovered_enemy != last_hovered_enemy:
		if last_hovered_enemy and is_instance_valid(last_hovered_enemy):
			last_hovered_enemy.set_hovered(false)
		if current_hovered_enemy:
			current_hovered_enemy.set_hovered(true)
		last_hovered_enemy = current_hovered_enemy

func _shoot():
	var active_w = weapon_slots[current_slot]
	var w_data = weapons[active_w]
	
	if w_data.max_ammo > 0 and w_data.ammo <= 0:
		play_sound("metalClick", 1.0, 1.0, -10.0)
		show_status_indicator("OUT OF AMMO! (没有子弹了)", Color(1.0, 0.2, 0.2))
		fire_timer = 0.35
		return
		
	w_data.ammo -= 1
	fire_timer = w_data.fire_rate
	_update_hud()

	# Gunfire Noise Propagation (28.0m radius alerts all nearby enemies!)
	var noise_enemies = get_tree().get_nodes_in_group("Enemy")
	if noise_enemies.size() == 0:
		noise_enemies = get_tree().get_nodes_in_group("enemies")
	for e in noise_enemies:
		if is_instance_valid(e) and global_position.distance_to(e.global_position) <= 28.0:
			if "is_stealth_alerted" in e:
				e.is_stealth_alerted = true
			var ai_node = e.get_node_or_null("AIBehavior")
			if ai_node and "is_alerted" in ai_node:
				ai_node.is_alerted = true
				ai_node.detection_progress = 1.0
	
	match active_w:
		Weapon.RIFLE:
			play_sound("metalClick", 2.2, 2.5, 3.0)
		Weapon.PISTOL:
			play_sound("metalClick", 1.8, 2.0, 3.0)
		Weapon.SNIPER:
			play_sound("metalClick", 0.7, 0.9, 6.0)
		Weapon.SHOTGUN:
			play_sound("metalClick", 1.2, 1.4, 6.0)
	
	if active_w in [Weapon.RIFLE, Weapon.PISTOL, Weapon.SNIPER, Weapon.SHOTGUN]:
		_play_action_anim("Pistol_Shoot", 0.15, 0.05, 1.2)
	
	add_fp_recoil_impulse(0.08, 0.05)
	
	camera_pivot.rotation.x += w_data.recoil_pitch
	rotate_y(randf_range(-w_data.recoil_yaw, w_data.recoil_yaw))
	
	var start_pos: Vector3
	if is_first_person:
		start_pos = camera.global_transform.origin + camera.global_transform.basis * Vector3(0.2, -0.25, -0.4)
	else:
		var current_muzzle_height = collision_shape.shape.height * 0.5
		start_pos = global_transform.origin + global_transform.basis * Vector3(0.4 * camera_shoulder, current_muzzle_height, -0.5)

	if active_w == Weapon.SHOTGUN:
		for i in range(6):
			var spread = 0.06
			var spread_offset = Vector3(randf_range(-spread, spread), randf_range(-spread, spread), 0)
			var target_dir = (camera.global_transform.basis * (Vector3(0, 0, -100) + spread_offset * 100)).normalized()
			
			var space_state = get_world_3d().direct_space_state
			var query = PhysicsRayQueryParameters3D.create(camera.global_transform.origin, camera.global_transform.origin + target_dir * 100)
			query.exclude = [self.get_rid()]
			var result = space_state.intersect_ray(query)
			
			var end_pos = camera.global_transform.origin + target_dir * 30.0
			if result:
				end_pos = result.position
				var target = result.collider
				if target:
					if "limb_name" in target or target.name == "Head":
						target.take_damage(w_data.damage, "body", self)
					elif target.has_method("take_damage") and target.has_method("take_limb_damage"):
						var enemy = target
						var local_hit = enemy.global_transform.inverse() * end_pos
						if local_hit.y >= 0.9 and local_hit.y <= 1.4:
							enemy.take_limb_damage("arms", w_data.damage, self)
						elif local_hit.y >= 0.0 and local_hit.y < 0.6:
							enemy.take_limb_damage("legs", w_data.damage, self)
						elif local_hit.y > 1.4:
							enemy.take_damage(int(w_data.damage * 3.0), "body", self)
							show_critical_hit_indicator()
						else:
							enemy.take_damage(w_data.damage, "body", self)
					elif target.has_method("take_damage"):
						target.take_damage(w_data.damage, "body", self)
					
			create_bullet_trail(start_pos, end_pos)
	else:
		var end_pos = ray_cast.global_transform * ray_cast.target_position
		if ray_cast.is_colliding():
			end_pos = ray_cast.get_collision_point()
			var target = ray_cast.get_collider()
			if target:
				if "limb_name" in target or target.name == "Head":
					target.take_damage(w_data.damage, "body", self)
				elif target.has_method("take_damage") and target.has_method("take_limb_damage"):
					var enemy = target
					var local_hit = enemy.global_transform.inverse() * end_pos
					if local_hit.y >= 0.9 and local_hit.y <= 1.4:
						enemy.take_limb_damage("arms", w_data.damage, self)
					elif local_hit.y >= 0.0 and local_hit.y < 0.6:
						enemy.take_limb_damage("legs", w_data.damage, self)
					elif local_hit.y > 1.4:
						enemy.take_damage(int(w_data.damage * 3.0), "body", self)
						show_critical_hit_indicator()
					else:
						enemy.take_damage(w_data.damage, "body", self)
				elif target.has_method("take_damage"):
					target.take_damage(w_data.damage, "body", self)
				
		create_bullet_trail(start_pos, end_pos)
		
	if w_data.ammo <= 0 and w_data.reserve_ammo > 0:
		_start_reload()

func create_bullet_trail(from_pos: Vector3, to_pos: Vector3):
	var length = from_pos.distance_to(to_pos)
	if length < 0.1:
		return
		
	var trail = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	
	box_mesh.size = Vector3(0.02, 0.02, length)
	trail.mesh = box_mesh
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.7, 0.1, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail.material_override = mat
	
	get_tree().current_scene.add_child(trail)
	
	trail.global_position = from_pos.lerp(to_pos, 0.5)
	trail.look_at(to_pos, Vector3.UP)
	
	var tween = create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.1)
	tween.parallel().tween_property(trail, "scale:x", 0.0, 0.1)
	tween.parallel().tween_property(trail, "scale:y", 0.0, 0.1)
	tween.tween_callback(trail.queue_free)

func take_damage(amount):
	if is_god_mode:
		return
	if is_blocking:
		amount = int(amount * 0.2) # 80% damage reduction when blocking with Greatsword
		
	if gauntlet_shield > 0.0:
		if amount <= gauntlet_shield:
			gauntlet_shield -= amount
			amount = 0
		else:
			amount -= int(gauntlet_shield)
			gauntlet_shield = 0.0
			
	if amount > 0:
		health = clamp(health - amount, 0, max_health)
	
	var shake = create_tween()
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	shake.tween_property(camera, "h_offset", randf_range(-0.15, 0.15), 0.05)
	shake.parallel().tween_property(camera, "v_offset", randf_range(-0.15, 0.15), 0.05)
	shake.chain().tween_property(camera, "h_offset", 0.0, 0.05)
	shake.parallel().tween_property(camera, "v_offset", 0.0, 0.05)
	
	var flash = ColorRect.new()
	flash.color = Color(1.0, 0.0, 0.0, 0.35)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var main = get_tree().current_scene
	if main:
		var ui = main.get_node_or_null("UI")
		if ui:
			ui.add_child(flash)
			var flash_tween = create_tween()
			flash_tween.tween_property(flash, "color:a", 0.0, 0.25)
			flash_tween.tween_callback(flash.queue_free)
			
		if main.has_method("update_hp"):
			main.update_hp(health)
	_update_stamina_and_momentum_bars()
	_trigger_glitch_damage_effect()

func _trigger_glitch_damage_effect():
	var main = get_tree().current_scene
	if not main:
		return
	var ui = main.get_node_or_null("UI")
	if not ui:
		return
		
	var glitch_rect = ColorRect.new()
	glitch_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	glitch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var glitch_shader = load("res://shader/glitch_post_process.gdshader")
	if glitch_shader:
		var mat = ShaderMaterial.new()
		mat.shader = glitch_shader
		mat.set_shader_parameter("glitch_amount", 0.85)
		mat.set_shader_parameter("rgb_aberration", 0.02)
		glitch_rect.material = mat
		ui.add_child(glitch_rect)
		
		var tween = create_tween()
		tween.tween_method(func(v): mat.set_shader_parameter("glitch_amount", v), 0.85, 0.0, 0.35)
		tween.tween_callback(glitch_rect.queue_free)
			
	if health <= 0 and not is_dead:
		is_dead = true
		_play_anim("Death01", 0.1)
		var timer = get_tree().create_timer(2.0)
		timer.connect("timeout", func(): get_tree().reload_current_scene())

func _spawn_heat_distortion_sphere(pos: Vector3, max_scale: float = 2.5):
	var sphere = MeshInstance3D.new()
	var s_mesh = SphereMesh.new()
	s_mesh.radius = 0.5
	s_mesh.height = 1.0
	sphere.mesh = s_mesh
	
	var heat_shader = load("res://shader/heat_distortion.gdshader")
	if heat_shader:
		var mat = ShaderMaterial.new()
		mat.shader = heat_shader
		mat.set_shader_parameter("distortion_strength", 0.08)
		sphere.material_override = mat
		get_tree().current_scene.add_child(sphere)
		sphere.global_position = pos
		
		var tween = create_tween()
		tween.tween_property(sphere, "scale", Vector3.ONE * max_scale, 0.25)
		tween.tween_method(func(v): mat.set_shader_parameter("distortion_strength", v), 0.08, 0.0, 0.25)
		tween.tween_callback(sphere.queue_free)

func show_critical_hit_indicator():
	var crit_label = Label.new()
	crit_label.text = "CRITICAL HIT!"
	crit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	crit_label.anchors_preset = Control.PRESET_CENTER
	crit_label.anchor_left = 0.5
	crit_label.anchor_top = 0.45
	crit_label.anchor_right = 0.5
	crit_label.anchor_bottom = 0.45
	crit_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	crit_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	var settings = LabelSettings.new()
	settings.font_size = 26
	settings.font_color = Color(1.0, 0.85, 0.0)
	settings.outline_size = 6
	settings.outline_color = Color(0.0, 0.0, 0.0)
	crit_label.label_settings = settings
	
	var main = get_tree().current_scene
	if main:
		var ui = main.get_node_or_null("UI")
		if ui:
			ui.add_child(crit_label)
			
			var tween = create_tween()
			tween.tween_property(settings, "font_color:a", 0.0, 0.4)
			tween.parallel().tween_property(crit_label, "position:y", crit_label.position.y - 50.0, 0.4)
			tween.tween_callback(crit_label.queue_free)

var stamina_warning_cooldown_timer: float = 0.0
var target_spring_arm_pos: Vector3 = Vector3(0.55, 1.5, 0.0)
var target_spring_length: float = 2.4
var fp_weapon_instance: Node3D = null

var fp_recoil_z: float = 0.0
var fp_recoil_pitch: float = 0.0
var fp_recoil_roll: float = 0.0
var fp_viewmodel_bob_time: float = 0.0

# Enhanced Weapon Walk Sway System
var fp_sway_roll: float = 0.0
var fp_sway_pitch: float = 0.0
var fp_landing_dip: float = 0.0

# Sonar Pulse Scan System (Z Key)
var sonar_cooldown: float = 0.0
const SONAR_COOLDOWN_TIME: float = 8.0
const SONAR_RANGE: float = 35.0
const SONAR_REVEAL_DURATION: float = 5.0
var sonar_revealed_enemies: Array = []
var sonar_pulse_active: bool = false
var sonar_pulse_radius: float = 0.0
var sonar_pulse_mesh: MeshInstance3D = null

func add_fp_recoil_impulse(z_kick: float = 0.08, pitch_kick: float = 0.05):
	fp_recoil_z += z_kick
	fp_recoil_pitch += pitch_kick
	fp_recoil_roll += randf_range(-0.02, 0.02)

func toggle_camera_perspective():
	is_first_person = not is_first_person
	if is_first_person:
		target_spring_length = 0.0
		target_spring_arm_pos = Vector3(0.18, 1.46, -0.22)
		preferred_camera_shoulder = 0.0
		if model_node:
			model_node.visible = true
		show_status_indicator("👁️ 视角切换: 第一人称战术沉浸 (按右键机瞄 / 可见枪械手臂与动作)", Color(0.2, 0.95, 1.0))
	else:
		target_spring_length = 2.4
		target_spring_arm_pos = Vector3(0.55, 1.5, 0.0)
		preferred_camera_shoulder = 1.0
		if model_node:
			model_node.visible = true
		show_status_indicator("👁️ 视角切换: 第三人称越肩战术视角", Color(0.2, 0.95, 1.0))
	_update_weapon_mesh()

var flashlight_spotlight: SpotLight3D = null
var is_flashlight_on: bool = false

func toggle_flashlight():
	if flashlight_spotlight == null or not is_instance_valid(flashlight_spotlight):
		flashlight_spotlight = SpotLight3D.new()
		flashlight_spotlight.name = "TacticalFlashlight"
		flashlight_spotlight.spot_range = 20.0
		flashlight_spotlight.spot_angle = 35.0
		flashlight_spotlight.spot_attenuation = 0.7
		flashlight_spotlight.light_energy = 1.5
		flashlight_spotlight.light_color = Color(0.90, 0.85, 0.65)
		flashlight_spotlight.shadow_enabled = true
		
		# 🎯 挂载于摄像机正前方镜头处 (0, 0, -0.4)，避免被第一人称枪模阴影遮挡！
		if camera:
			camera.add_child(flashlight_spotlight)
		else:
			camera_pivot.add_child(flashlight_spotlight)
		flashlight_spotlight.position = Vector3(0.0, 0.0, -0.4)
	
	is_flashlight_on = not is_flashlight_on
	flashlight_spotlight.visible = is_flashlight_on
	play_sound("metalClick", 1.2, 1.5, -2.0)
	if is_flashlight_on:
		show_status_indicator("🔦 战术聚光手电筒: 已开启 (按 X 关闭)", Color(0.95, 0.95, 0.8))
	else:
		show_status_indicator("🔦 战术聚光手电筒: 已关闭 (按 X 开启)", Color(0.7, 0.7, 0.7))

func show_status_indicator(status_text: String, text_color: Color = Color(0.2, 0.95, 1.0)):
	var is_resource_warning = ("体力" in status_text) or ("STAMINA" in status_text) or ("动能" in status_text) or ("MOMENTUM" in status_text)
	
	if is_resource_warning:
		if stamina_warning_cooldown_timer > 0.0:
			var console = get_tree().current_scene.get_node_or_null("DevConsoleUI") if get_tree() and get_tree().current_scene else null
			if console and console.has_method("add_log"):
				console.add_log(status_text, text_color)
			return
		stamina_warning_cooldown_timer = 1.0

		# 🎯 仅限【体力值】与【动能值】相关提示渲染至屏幕中央浮动 HUD！
		var main = get_tree().current_scene
		if main:
			var ui = main.get_node_or_null("UI")
			if ui:
				var label = Label.new()
				label.text = status_text
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				label.set_anchors_preset(Control.PRESET_TOP_WIDE)
				label.position.y = 95.0
				label.mouse_filter = Control.MOUSE_FILTER_IGNORE
				
				var settings = LabelSettings.new()
				settings.font_size = 26
				settings.font_color = text_color
				settings.outline_size = 8
				settings.outline_color = Color(0.0, 0.0, 0.0, 0.95)
				label.label_settings = settings
				
				ui.add_child(label)
				
				var tween = create_tween()
				tween.tween_property(settings, "font_color:a", 0.0, 1.4)
				tween.parallel().tween_property(label, "position:y", 65.0, 1.4)
				tween.tween_callback(label.queue_free)

	# 所有常规/战术提示无条件记录至开发者控制台 Log
	var dev_console = get_tree().current_scene.get_node_or_null("DevConsoleUI") if get_tree() and get_tree().current_scene else null
	if dev_console and dev_console.has_method("add_log"):
		dev_console.add_log(status_text, text_color)

func pick_up_weapon(w_type: int, pickup_ammo: int, pickup_reserve: int, pickup_name: String):
	var slot_index = 0
	if w_type in [Weapon.RIFLE, Weapon.SNIPER, Weapon.SHOTGUN, Weapon.GREATSWORD, Weapon.GAUNTLET]:
		slot_index = 0
	elif w_type == Weapon.PISTOL:
		slot_index = 1
	elif w_type == Weapon.KNIFE:
		slot_index = 2
		
	weapon_slots[slot_index] = w_type
	weapons[w_type].ammo = pickup_ammo
	weapons[w_type].reserve_ammo = pickup_reserve
	
	current_slot = slot_index
	is_reloading = false
	reload_timer = 0.0
	_update_hud()
	_update_weapon_mesh()

func _update_weapon_mesh():
	if not skeleton:
		return
		
	var hand_idx = -1
	for bone_name in ["mixamorig:RightHand", "RightHand", "Right_Hand", "Hand.R", "hand.r", "Right_hand"]:
		var idx = skeleton.find_bone(bone_name)
		if idx != -1:
			hand_idx = idx
			break
			
	if hand_idx == -1:
		for i in range(skeleton.get_bone_count()):
			var b_name = skeleton.get_bone_name(i).to_lower()
			if "righthand" in b_name or "hand_r" in b_name or "hand.r" in b_name:
				hand_idx = i
				break
			
	if hand_idx == -1:
		return
		
	if weapon_attachment == null or not is_instance_valid(weapon_attachment):
		weapon_attachment = BoneAttachment3D.new()
		weapon_attachment.name = "WeaponBoneAttachment"
		skeleton.add_child(weapon_attachment)

	weapon_attachment.bone_name = skeleton.get_bone_name(hand_idx)
	weapon_attachment.bone_idx = hand_idx
		
	for child in weapon_attachment.get_children():
		child.queue_free()
		
	active_weapon_instance = null
	
	# Clean old camera 1st-person weapon viewmodel
	if fp_weapon_instance and is_instance_valid(fp_weapon_instance):
		fp_weapon_instance.queue_free()
		fp_weapon_instance = null
	
	# ========== 投掷道具槽位 Throwable Slot: Procedural sphere model ==========
	if current_slot == 3:
		var throwable_colors = {
			Throwable.GRENADE: Color(0.2, 0.4, 0.15),
			Throwable.FLASHBANG: Color(0.95, 0.95, 0.9),
			Throwable.INCENDIARY: Color(0.9, 0.3, 0.1),
			Throwable.SMOKE: Color(0.5, 0.5, 0.5),
		}
		var mesh_node = MeshInstance3D.new()
		var sph = SphereMesh.new()
		sph.radius = 0.06
		sph.height = 0.12
		mesh_node.mesh = sph
		var mat = StandardMaterial3D.new()
		mat.albedo_color = throwable_colors.get(current_throwable, Color(0.5, 0.5, 0.5))
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 0.3
		mesh_node.material_override = mat
		weapon_attachment.add_child(mesh_node)
		active_weapon_instance = mesh_node
		weapon_attachment.visible = not is_first_person
		
		# 第一人称模型
		if camera:
			var fp_mesh = MeshInstance3D.new()
			fp_mesh.mesh = sph
			fp_mesh.material_override = mat
			camera.add_child(fp_mesh)
			fp_mesh.position = Vector3(0.18, -0.16, -0.35)
			fp_mesh.scale = Vector3(1.2, 1.2, 1.2)
			fp_mesh.visible = is_first_person
			fp_weapon_instance = fp_mesh
		return
	
	# ========== 战术装备槽位 Tactical Slot: Procedural box model ==========
	if current_slot == 4 and tac_device_held:
		var mesh_node = MeshInstance3D.new()
		var box = BoxMesh.new()
		box.size = Vector3(0.12, 0.08, 0.15)
		mesh_node.mesh = box
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.3, 0.3, 0.35)
		mat.metallic = 0.5
		mesh_node.material_override = mat
		weapon_attachment.add_child(mesh_node)
		active_weapon_instance = mesh_node
		weapon_attachment.visible = not is_first_person
		
		if camera:
			var fp_mesh = MeshInstance3D.new()
			fp_mesh.mesh = box
			fp_mesh.material_override = mat
			camera.add_child(fp_mesh)
			fp_mesh.position = Vector3(0.18, -0.16, -0.35)
			fp_mesh.scale = Vector3(1.5, 1.5, 1.5)
			fp_mesh.visible = is_first_person
			fp_weapon_instance = fp_mesh
		return
	
	var active_w = weapon_slots[current_slot]
	if active_w == -1:
		return
		
	var model_path = ""
	match active_w:
		Weapon.RIFLE:
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-d.glb"
		Weapon.PISTOL:
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-a.glb"
		Weapon.SNIPER:
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-g.glb"
		Weapon.SHOTGUN:
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-j.glb"
		Weapon.GREATSWORD, Weapon.KNIFE:
			model_path = "res://external_assets/kenney_blaster-kit_2.1/Models/GLB format/blaster-e.glb"

	if ResourceLoader.exists(model_path):
		var scene = load(model_path)
		if scene:
			active_weapon_instance = scene.instantiate()
			weapon_attachment.add_child(active_weapon_instance)
			active_weapon_instance.position = Vector3(0.0, -0.04, 0.04)
			# Align gun barrel to point forward horizontally towards enemy target
			active_weapon_instance.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			active_weapon_instance.scale = Vector3(0.75, 0.75, 0.75)
			
			weapon_attachment.visible = not is_first_person
			active_weapon_instance.visible = not is_first_person
			
			if camera:
				fp_weapon_instance = scene.instantiate()
				camera.add_child(fp_weapon_instance)
				fp_weapon_instance.position = Vector3(0.20, -0.18, -0.38)
				fp_weapon_instance.rotation_degrees = Vector3(0.0, 0.0, 0.0)
				fp_weapon_instance.scale = Vector3(0.65, 0.65, 0.65)
				fp_weapon_instance.visible = is_first_person

func _update_hud():
	var main = get_tree().current_scene
	var w_title = ""
	var ammo_str = ""
	
	if current_slot == 3:
		var t_data = throwables[current_throwable]
		w_title = "💣 " + t_data.name
		ammo_str = str(t_data.count) + " 枚"
	elif current_slot == 4:
		var tg_data = tac_gear_data[current_tac_gear]
		w_title = "📡 " + tg_data.name
		ammo_str = str(tg_data.count) + " 次"
		if current_tac_gear == TacGear.I_FIELD_SHIELD and i_field_shield_node and is_instance_valid(i_field_shield_node):
			var current_hp = int(i_field_shield_node.shield_hp)
			ammo_str = str(current_hp) + " HP"
	else:
		var active_w = weapon_slots[current_slot]
		if active_w == -1:
			w_title = "👊 空手 (UNARMED)"
			ammo_str = "-- / --"
		else:
			var w_data = weapons[active_w]
			w_title = "🔫 " + w_data.name
			if w_data.max_ammo > 0:
				ammo_str = str(w_data.ammo) + " / " + str(w_data.reserve_ammo)
			else:
				ammo_str = "∞ 无限"
				
	# 跨地图通用 WeaponHUDCard 更新
	if main:
		var ui = main.get_node_or_null("UI")
		if ui:
			var w_name = ui.find_child("HUDWeaponName", true, false)
			if w_name:
				w_name.text = w_title
			var ammo_lbl = ui.find_child("HUDAmmoText", true, false)
			if ammo_lbl:
				ammo_lbl.text = ammo_str
				
			var slots_lbl = ui.find_child("HUDSlotsText", true, false)
			if slots_lbl:
				var s_names = ["1:主", "2:副", "3:近", "4:投", "5:具"]
				var slot_str = ""
				for i in range(5):
					if i == current_slot:
						slot_str += "【" + s_names[i] + "】 "
					else:
						slot_str += s_names[i] + " "
				slots_lbl.text = slot_str
				
		if main.has_method("update_weapon_ui"):
			var active_w = weapon_slots[current_slot]
			if active_w != -1 and weapons.has(active_w):
				var w_data = weapons[active_w]
				main.update_weapon_ui(w_data.name, w_data.ammo, w_data.reserve_ammo)

func _update_gauntlet_charge_bar():
	var main = get_tree().current_scene
	if not main:
		return
	var ui = main.get_node_or_null("UI")
	if not ui:
		return
		
	if gauntlet_charge_bar == null or not is_instance_valid(gauntlet_charge_bar):
		gauntlet_charge_bar = ProgressBar.new()
		gauntlet_charge_bar.show_percentage = false
		
		var sb_bg = StyleBoxFlat.new()
		sb_bg.bg_color = Color(0.1, 0.1, 0.1, 0.6)
		sb_bg.corner_radius_top_left = 4
		sb_bg.corner_radius_top_right = 4
		sb_bg.corner_radius_bottom_left = 4
		sb_bg.corner_radius_bottom_right = 4
		
		var sb_fg = StyleBoxFlat.new()
		sb_fg.bg_color = Color(0.68, 0.25, 0.95)
		sb_fg.corner_radius_top_left = 4
		sb_fg.corner_radius_top_right = 4
		sb_fg.corner_radius_bottom_left = 4
		sb_fg.corner_radius_bottom_right = 4
		
		gauntlet_charge_bar.add_theme_stylebox_override("background", sb_bg)
		gauntlet_charge_bar.add_theme_stylebox_override("fill", sb_fg)
		
		gauntlet_charge_bar.anchors_preset = Control.PRESET_CENTER
		gauntlet_charge_bar.anchor_left = 0.42
		gauntlet_charge_bar.anchor_right = 0.58
		gauntlet_charge_bar.anchor_top = 0.57
		gauntlet_charge_bar.anchor_bottom = 0.585
		gauntlet_charge_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
		gauntlet_charge_bar.grow_vertical = Control.GROW_DIRECTION_BOTH
		
		ui.add_child(gauntlet_charge_bar)
		
	var active_w = weapon_slots[current_slot]
	if active_w == Weapon.GAUNTLET and rocket_punch_charging:
		gauntlet_charge_bar.visible = true
		var progress = clampf(rocket_punch_charge_timer / 1.0, 0.0, 1.0)
		gauntlet_charge_bar.value = progress * 100.0
		
		var fill_style = gauntlet_charge_bar.get_theme_stylebox("fill")
		if fill_style is StyleBoxFlat:
			if progress >= 1.0:
				fill_style.bg_color = Color(1.0, 0.1, 0.6)
			else:
				fill_style.bg_color = Color(0.68, 0.25, 0.95)
	else:
		gauntlet_charge_bar.visible = false

func _update_stamina_and_momentum_bars():
	var main = get_tree().current_scene
	if not main:
		return
	var ui = main.get_node_or_null("UI")
	if not ui:
		return
		
	if hp_bar == null or not is_instance_valid(hp_bar):
		hp_bar = ProgressBar.new()
		hp_bar.show_percentage = false
		hp_bar.max_value = max_health
		
		var sb_bg = StyleBoxFlat.new()
		sb_bg.bg_color = Color(0.1, 0.1, 0.1, 0.6)
		sb_bg.corner_radius_top_left = 3
		sb_bg.corner_radius_top_right = 3
		sb_bg.corner_radius_bottom_left = 3
		sb_bg.corner_radius_bottom_right = 3
		
		var sb_fg = StyleBoxFlat.new()
		sb_fg.bg_color = Color(0.85, 0.15, 0.15)
		sb_fg.corner_radius_top_left = 3
		sb_fg.corner_radius_top_right = 3
		sb_fg.corner_radius_bottom_left = 3
		sb_fg.corner_radius_bottom_right = 3
		
		hp_bar.add_theme_stylebox_override("background", sb_bg)
		hp_bar.add_theme_stylebox_override("fill", sb_fg)
		
		hp_bar.anchors_preset = Control.PRESET_BOTTOM_LEFT
		hp_bar.anchor_left = 0.05
		hp_bar.anchor_right = 0.22
		hp_bar.anchor_top = 0.83
		hp_bar.anchor_bottom = 0.845
		hp_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
		hp_bar.grow_vertical = Control.GROW_DIRECTION_BOTH
		
		var label = Label.new()
		label.name = "HPLabelNode"
		label.text = "HP (生命值): 100 / 100"
		label.add_theme_font_size_override("font_size", 12)
		label.position = Vector2(0, -18)
		hp_bar.add_child(label)
		
		ui.add_child(hp_bar)

	if shield_bar == null or not is_instance_valid(shield_bar):
		shield_bar = ProgressBar.new()
		shield_bar.show_percentage = false
		shield_bar.max_value = 75.0
		shield_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
		
		var sb_bg = StyleBoxEmpty.new()
		
		var sb_fg = StyleBoxFlat.new()
		sb_fg.bg_color = Color(0.95, 0.85, 0.1)
		sb_fg.corner_radius_top_left = 3
		sb_fg.corner_radius_top_right = 3
		sb_fg.corner_radius_bottom_left = 3
		sb_fg.corner_radius_bottom_right = 3
		
		shield_bar.add_theme_stylebox_override("background", sb_bg)
		shield_bar.add_theme_stylebox_override("fill", sb_fg)
		
		shield_bar.anchors_preset = Control.PRESET_BOTTOM_LEFT
		shield_bar.anchor_left = 0.05
		shield_bar.anchor_right = 0.22
		shield_bar.anchor_top = 0.83
		shield_bar.anchor_bottom = 0.845
		shield_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
		shield_bar.grow_vertical = Control.GROW_DIRECTION_BOTH
		
		ui.add_child(shield_bar)
		
	if stamina_bar == null or not is_instance_valid(stamina_bar):
		stamina_bar = ProgressBar.new()
		stamina_bar.show_percentage = false
		
		var sb_bg = StyleBoxFlat.new()
		sb_bg.bg_color = Color(0.1, 0.1, 0.1, 0.6)
		sb_bg.corner_radius_top_left = 3
		sb_bg.corner_radius_top_right = 3
		sb_bg.corner_radius_bottom_left = 3
		sb_bg.corner_radius_bottom_right = 3
		
		var sb_fg = StyleBoxFlat.new()
		sb_fg.bg_color = Color(0.2, 0.8, 0.3)
		sb_fg.corner_radius_top_left = 3
		sb_fg.corner_radius_top_right = 3
		sb_fg.corner_radius_bottom_left = 3
		sb_fg.corner_radius_bottom_right = 3
		
		stamina_bar.add_theme_stylebox_override("background", sb_bg)
		stamina_bar.add_theme_stylebox_override("fill", sb_fg)
		
		stamina_bar.anchors_preset = Control.PRESET_BOTTOM_LEFT
		stamina_bar.anchor_left = 0.05
		stamina_bar.anchor_right = 0.22
		stamina_bar.anchor_top = 0.88
		stamina_bar.anchor_bottom = 0.895
		stamina_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
		stamina_bar.grow_vertical = Control.GROW_DIRECTION_BOTH
		
		var label = Label.new()
		label.text = "STAMINA (体力)"
		label.add_theme_font_size_override("font_size", 12)
		label.position = Vector2(0, -18)
		stamina_bar.add_child(label)
		
		ui.add_child(stamina_bar)
		
	if momentum_bar == null or not is_instance_valid(momentum_bar):
		momentum_bar = ProgressBar.new()
		momentum_bar.show_percentage = false
		
		var sb_bg = StyleBoxFlat.new()
		sb_bg.bg_color = Color(0.1, 0.1, 0.1, 0.6)
		sb_bg.corner_radius_top_left = 3
		sb_bg.corner_radius_top_right = 3
		sb_bg.corner_radius_bottom_left = 3
		sb_bg.corner_radius_bottom_right = 3
		
		var sb_fg = StyleBoxFlat.new()
		sb_fg.bg_color = Color(0.15, 0.65, 0.95)
		sb_fg.corner_radius_top_left = 3
		sb_fg.corner_radius_top_right = 3
		sb_fg.corner_radius_bottom_left = 3
		sb_fg.corner_radius_bottom_right = 3
		
		momentum_bar.add_theme_stylebox_override("background", sb_bg)
		momentum_bar.add_theme_stylebox_override("fill", sb_fg)
		
		momentum_bar.anchors_preset = Control.PRESET_BOTTOM_LEFT
		momentum_bar.anchor_left = 0.05
		momentum_bar.anchor_right = 0.22
		momentum_bar.anchor_top = 0.93
		momentum_bar.anchor_bottom = 0.945
		momentum_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
		momentum_bar.grow_vertical = Control.GROW_DIRECTION_BOTH
		
		var label = Label.new()
		label.text = "MOMENTUM (动量)"
		label.add_theme_font_size_override("font_size", 12)
		label.position = Vector2(0, -18)
		momentum_bar.add_child(label)
		
		ui.add_child(momentum_bar)
		
	if speed_label == null or not is_instance_valid(speed_label):
		speed_label = Label.new()
		speed_label.name = "SpeedLabelNode"
		speed_label.anchors_preset = Control.PRESET_BOTTOM_LEFT
		speed_label.anchor_left = 0.05
		speed_label.anchor_right = 0.22
		speed_label.anchor_top = 0.965
		speed_label.anchor_bottom = 0.985
		speed_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		speed_label.grow_vertical = Control.GROW_DIRECTION_BOTH
		speed_label.add_theme_font_size_override("font_size", 13)
		speed_label.add_theme_color_override("font_color", Color(0.0, 1.0, 0.8))
		ui.add_child(speed_label)
		
	if shield_bar and is_instance_valid(shield_bar):
		shield_bar.value = gauntlet_shield
	hp_bar.value = health
	var hp_lbl = hp_bar.get_node_or_null("HPLabelNode")
	if hp_lbl:
		if gauntlet_shield > 0.1:
			hp_lbl.text = "HP (生命值): %d (+%d SHIELD) / %d" % [health, int(gauntlet_shield), max_health]
		else:
			hp_lbl.text = "HP (生命值): %d / %d" % [health, max_health]
		
	stamina_bar.value = stamina
	momentum_bar.value = momentum
	
	if speed_label:
		var current_speed = Vector2(velocity.x, velocity.z).length()
		if is_wall_hanging:
			current_speed = hang_stored_speed
		speed_label.text = "SPEED (移速): %.1f m/s" % current_speed
	
	if stamina_bar:
		var sb_fg = StyleBoxFlat.new()
		sb_fg.corner_radius_top_left = 3
		sb_fg.corner_radius_top_right = 3
		sb_fg.corner_radius_bottom_left = 3
		sb_fg.corner_radius_bottom_right = 3
		if is_stamina_fatigued:
			sb_fg.bg_color = Color(0.45, 0.45, 0.47)
		else:
			sb_fg.bg_color = Color(0.2, 0.8, 0.3)
		stamina_bar.add_theme_stylebox_override("fill", sb_fg)
		
	if momentum_bar:
		var sb_fg = StyleBoxFlat.new()
		sb_fg.corner_radius_top_left = 3
		sb_fg.corner_radius_top_right = 3
		sb_fg.corner_radius_bottom_left = 3
		sb_fg.corner_radius_bottom_right = 3
		if is_momentum_overheated:
			sb_fg.bg_color = Color(0.45, 0.45, 0.47)
		else:
			sb_fg.bg_color = Color(0.15, 0.65, 0.95)
		momentum_bar.add_theme_stylebox_override("fill", sb_fg)

func heal(amount: int):
	health = clamp(health + amount, 0, max_health)
	var main = get_tree().current_scene
	if main and main.has_method("update_hp"):
		main.update_hp(health)
	_update_hud()
	show_status_indicator("生命值恢复 +%d" % amount, Color(0.2, 1.0, 0.4))
	_spawn_floating_text(global_position + Vector3(0, 1.8, 0), amount, 4)

func _refill_all_weapons_ammo():
	for slot in weapon_slots:
		if slot != -1 and weapons.has(slot):
			var w_data = weapons[slot]
			w_data.ammo = w_data.max_ammo
			w_data.reserve_ammo = w_data.max_ammo * 3
	_update_hud()
	show_status_indicator("AMMO REFILLED! (弹药补充完毕)", Color(0.2, 0.9, 0.5))

func reward_headshot():
	stamina = minf(stamina + 15.0, max_stamina)
	momentum = minf(momentum + 15.0, max_momentum)
	heal(10)
	show_status_indicator("+HEADSHOT REWARD (爆头奖励: 回能并回血)", Color(0.2, 0.9, 0.5))

func _find_downed_target() -> Node3D:
	if ray_cast.is_colliding():
		var hit_obj = ray_cast.get_collider()
		if hit_obj:
			var parent = hit_obj if hit_obj.is_in_group("Enemy") else hit_obj.get_parent()
			if parent and parent.is_in_group("Enemy") and parent.get("is_downed") == true:
				var d = global_position.distance_to(parent.global_position)
				if d <= 4.5:
					return parent
					
	var enemies = get_tree().get_nodes_in_group("Enemy")
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.get("is_downed") == true:
			var d = global_position.distance_to(enemy.global_position)
			if d <= 4.5:
				var to_enemy = (enemy.global_position - global_position).normalized()
				var look_dir = -camera.global_transform.basis.z.normalized()
				var dot = to_enemy.dot(look_dir)
				if dot > 0.7:
					return enemy
	return null

func _try_execute_downed_enemy() -> bool:
	var initial_target = _find_downed_target()
	if not initial_target:
		return false
		
	_run_chain_execution(initial_target)
	return true

func _run_chain_execution(first_enemy):
	var targets = []
	targets.append(first_enemy)
	
	var enemies = get_tree().get_nodes_in_group("Enemy")
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy != first_enemy and enemy.get("is_downed") == true:
			var d = first_enemy.global_position.distance_to(enemy.global_position)
			if d <= 10.0:
				targets.append(enemy)
				
	for i in range(targets.size()):
		var target = targets[i]
		if not is_instance_valid(target) or target.get("is_downed") != true:
			continue
			
		var look_dir = (target.global_position - global_position).normalized()
		global_position = target.global_position - look_dir * 1.2
		camera_pivot.rotation.x = 0.0
		
		if model_node:
			var local_dir = global_transform.basis.inverse() * look_dir
			model_node.rotation.y = atan2(local_dir.x, local_dir.z)
			
		_play_action_anim("Punch_Jab" if weapon_slots[current_slot] == -1 else "Sword_Idle", 0.15, 0.02, 2.0)
		
		stamina = max_stamina
		momentum = max_momentum
		is_stamina_fatigued = false
		is_momentum_overheated = false
		is_fatigued_dash = false
		heal(35)
		
		# Siphon ammo directly from execution & grant Style Points!
		_reward_execution_ammo()
		var rpg_mgr = get_node_or_null("/root/RpgManager")
		if rpg_mgr and rpg_mgr.has_method("add_style_points"):
			rpg_mgr.add_style_points(150.0, "glory_finisher")
		
		camera.fov = 100.0
		var fov_tween = create_tween()
		fov_tween.tween_property(camera, "fov", 75.0, 0.15)
		
		target.execute_kill()
		
		if targets.size() > 1:
			show_status_indicator("⚡ 阿尔法连斩处决！[Style %s] (进度: %d/%d)" % [rpg_mgr.style_rank if rpg_mgr else "D", i + 1, targets.size()], Color(0.2, 0.95, 0.5))
		else:
			show_status_indicator("⚡ 荣耀击倒处决！[Style %s] 体能充满 + 弹药掠夺！" % (rpg_mgr.style_rank if rpg_mgr else "D"), Color(0.2, 0.95, 0.5))
			
		if i < targets.size() - 1:
			await get_tree().create_timer(0.18).timeout

func toggle_map_menu():
	var main = get_tree().current_scene
	if not main:
		return
	var ui = main.get_node_or_null("UI")
	if not ui:
		return
		
	if map_menu_instance and is_instance_valid(map_menu_instance):
		map_menu_instance.queue_free()
		map_menu_instance = null
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
		
	var panel = Panel.new()
	panel.name = "MapSelectorMenu"
	panel.custom_minimum_size = Vector2(320, 290)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.12, 0.95)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.0, 0.7, 1.0, 0.8)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", style)
	
	var title = Label.new()
	title.text = "选择测试地图 (Map Selector)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 15)
	title.custom_minimum_size = Vector2(320, 30)
	var title_settings = LabelSettings.new()
	title_settings.font_size = 18
	title_settings.font_color = Color(1.0, 0.9, 0.1)
	title.label_settings = title_settings
	panel.add_child(title)
	
	var btn_training = Button.new()
	btn_training.text = "常规练习场 (Training Room)"
	btn_training.position = Vector2(40, 60)
	btn_training.custom_minimum_size = Vector2(240, 40)
	btn_training.pressed.connect(func():
		panel.queue_free()
		get_tree().change_scene_to_file("res://main/main.tscn")
	)
	panel.add_child(btn_training)
	
	var btn_cyber = Button.new()
	btn_cyber.text = "赛博跑酷测试场 (Cyberpunk Map)"
	btn_cyber.position = Vector2(40, 115)
	btn_cyber.custom_minimum_size = Vector2(240, 40)
	btn_cyber.pressed.connect(func():
		panel.queue_free()
		get_tree().change_scene_to_file("res://main/test_parkour_map.tscn")
	)
	panel.add_child(btn_cyber)
	
	var btn_suburban = Button.new()
	btn_suburban.text = "郊区城市地图 (Suburban Map)"
	btn_suburban.position = Vector2(40, 170)
	btn_suburban.custom_minimum_size = Vector2(240, 40)
	btn_suburban.pressed.connect(func():
		panel.queue_free()
		get_tree().change_scene_to_file("res://main/suburban_parkour_map.tscn")
	)
	panel.add_child(btn_suburban)
	
	var btn_close = Button.new()
	btn_close.text = "返回游戏 (Back to Game)"
	btn_close.position = Vector2(40, 230)
	btn_close.custom_minimum_size = Vector2(240, 35)
	btn_close.pressed.connect(func():
		panel.queue_free()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	panel.add_child(btn_close)
	
	ui.add_child(panel)
	map_menu_instance = panel
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process_auto_pickup(delta):
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
		
	var pickups = get_tree().get_nodes_in_group("Interactable")
	for pickup in pickups:
		if is_instance_valid(pickup) and "weapon_type" in pickup:
			var dist = global_position.distance_to(pickup.global_position)
			if dist <= 1.8:
				var w_type = pickup.weapon_type
				var slot_idx = 0
				if w_type in [Weapon.RIFLE, Weapon.SNIPER, Weapon.SHOTGUN, Weapon.GREATSWORD, Weapon.GAUNTLET]:
					slot_idx = 0
				elif w_type == Weapon.PISTOL:
					slot_idx = 1
				elif w_type == Weapon.KNIFE:
					slot_idx = 2
					
				# If corresponding slot is empty (-1) and cooldown finished, pick up automatically!
				if weapon_slots[slot_idx] == -1 and ("pickup_cooldown" not in pickup or pickup.pickup_cooldown <= 0.0):
					pick_up_weapon(w_type, pickup.ammo, pickup.reserve_ammo, pickup.weapon_name)
					
					# Clean up hover reference if this was hovered
					if last_hovered_interactable == pickup:
						last_hovered_interactable = null
						var main = get_tree().current_scene
						if main and main.has_method("update_interaction_prompt"):
							main.update_interaction_prompt("", false)
							
					pickup.queue_free()

func _play_anim(anim_name: String, blend_time: float = 0.25, speed: float = 1.0):
	CharacterAssetUtils.play_animation(animation_player, anim_name, blend_time, speed)

func _play_action_anim(anim_name: String, lock_time: float, blend_time: float = 0.1, speed: float = 1.0):
	_play_anim(anim_name, blend_time, speed)
	var clip_duration := CharacterAssetUtils.get_animation_duration(animation_player, anim_name)
	if clip_duration > 0.0:
		lock_time = maxf(lock_time, clip_duration / maxf(absf(speed), 0.01))
	action_anim_lock_timer = lock_time

func _update_character_animation(delta):
	if not animation_player:
		return
		
	if is_sitting:
		var curr = animation_player.current_animation
		if curr != "Sitting_Enter" or not animation_player.is_playing():
			_play_anim("Sitting_Idle", 0.3)
		return

	if is_swimming:
		var horiz_speed = Vector2(velocity.x, velocity.z).length()
		if horiz_speed > 0.3:
			_play_anim("Swim_Fwd", 0.3)
		else:
			_play_anim("Swim_Idle", 0.3)
		return

	if is_wall_running or is_wall_hanging:
		return
		
	if health <= 0:
		_play_anim("Death01", 0.1)
		return
		
	if is_sliding or is_air_sliding or is_dashing:
		_play_anim("Roll", 0.15, 1.1)
		return

	# High priority Instant ADS Aiming stance: continuous spine-driven pitch following
	var active_w = weapon_slots[current_slot]
	var is_aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if is_aiming and active_w in [Weapon.RIFLE, Weapon.PISTOL, Weapon.SNIPER, Weapon.SHOTGUN]:
		_play_anim("Pistol_Aim_Neutral", 0.1)
		return
		
	if action_anim_lock_timer > 0.0:
		return
	
	# Gauntlet: rocket punch charging animation
	if active_w == Weapon.GAUNTLET:
		if rocket_punch_charging and rocket_punch_charge_timer > 0.1:
			_play_anim("Spell_Simple_Idle", 0.15)
			return
	
	if is_blocking:
		_play_anim("Sword_Idle", 0.3)
		return
		
	if not is_on_floor():
		if velocity.y > 0.0:
			if not CharacterAssetUtils.is_current_animation(animation_player, "Jump_Start"):
				_play_anim("Jump_Start", 0.15)
			elif not animation_player.is_playing():
				_play_anim("Jump", 0.2)
		else:
			_play_anim("Jump", 0.2)
		return
		
	# On floor
	if velocity.length() > 0.1:
		var movement_dir_local = transform.basis.inverse() * velocity.normalized()
		var is_moving_backward = movement_dir_local.z > 0.2
		var anim_speed = -1.0 if is_moving_backward else 1.0
		
		if is_currently_sprinting and velocity.length() > 3.0:
			_play_anim("Sprint", 0.3, 1.2 * anim_speed)
		elif Input.is_key_pressed(KEY_CTRL):
			_play_anim("Crouch_Fwd", 0.25, anim_speed)
		elif Input.is_key_pressed(KEY_ALT):
			_play_anim("Walk_Formal", 0.3, anim_speed)
		else:
			_play_anim("Jog_Fwd", 0.3, anim_speed)
	else:
		# Idle states
		if Input.is_key_pressed(KEY_CTRL):
			_play_anim("Crouch_Idle", 0.25)
		else:
			if active_w == Weapon.GREATSWORD:
				_play_anim("Sword_Idle", 0.3)
			elif active_w == Weapon.KNIFE:
				_play_anim("Sword_Idle", 0.3)
			elif active_w == Weapon.GAUNTLET:
				_play_anim("Spell_Simple_Idle", 0.3)
			elif active_w in [Weapon.RIFLE, Weapon.PISTOL, Weapon.SNIPER, Weapon.SHOTGUN]:
				_play_anim("Pistol_Idle", 0.3)
			else:
				_play_anim("Idle", 0.3)

func sit_on_chair(chair_node: Node3D):
	is_sitting = true
	current_chair = chair_node
	
	# Place player exactly on the chair with small height offset
	# Align player's rotation to face the same way as the chair's forward basis
	global_position = chair_node.global_position + Vector3(0.0, 0.45, 0.0)
	global_rotation.y = chair_node.global_rotation.y
	
	# Rotate model to match
	if model_node:
		model_node.rotation.y = PI
		
	# Play Sitting_Enter animation
	_play_anim("Sitting_Enter", 0.15)

func stand_up_from_chair():
	if not is_sitting:
		return
	is_sitting = false
	_play_anim("Sitting_Exit", 0.15)
	
	# Step off the chair forward slightly so we don't immediately sit back down
	var exit_offset = -global_transform.basis.z * 0.8
	var exit_pos = global_position + exit_offset
	# Snap to ground level
	exit_pos.y = 0.5
	
	var t = create_tween()
	t.tween_property(self, "global_position", exit_pos, 0.3)
	current_chair = null

func _check_climb():
	if is_climbing:
		return
		
	# Get player forward vector from model direction or transform basis
	var char_forward = Vector3.ZERO
	if model_node:
		char_forward = model_node.global_transform.basis.z.normalized()
	else:
		char_forward = -global_transform.basis.z.normalized()
		
	var space_state = get_world_3d().direct_space_state
	
	# Ray 1: Chest height forward check
	var chest_start = global_position + Vector3(0, 1.0, 0)
	var chest_end = chest_start + char_forward * 1.0
	
	var query_forward = PhysicsRayQueryParameters3D.create(chest_start, chest_end, 1) # Layer 1
	query_forward.exclude = [get_rid()]
	var result_forward = space_state.intersect_ray(query_forward)
	
	if result_forward.is_empty():
		return # No wall in front
		
	# Ray 2: Top-down check to find the ledge top
	var down_start = global_position + char_forward * 0.8 + Vector3(0, 2.2, 0)
	var down_end = down_start + Vector3(0, -1.5, 0)
	
	var query_down = PhysicsRayQueryParameters3D.create(down_start, down_end, 1)
	query_down.exclude = [get_rid()]
	var result_down = space_state.intersect_ray(query_down)
	
	var can_climb_ledge = false
	if not result_down.is_empty():
		var ledge_top_y = result_down.position.y
		var ledge_height = ledge_top_y - global_position.y
		
		if ledge_height >= 1.0 and ledge_height <= 2.2:
			var cost = 20.0
			var using_momentum = false
			if stamina >= cost and not is_stamina_fatigued:
				can_climb_ledge = true
			elif is_stamina_fatigued and momentum >= cost and not is_momentum_overheated:
				can_climb_ledge = true
				using_momentum = true
				
			if can_climb_ledge:
				is_climbing = true
				climb_timer = 0.0
				climb_start_pos = global_position
				climb_target_pos = result_down.position + char_forward * 0.4
				velocity = Vector3.ZERO
				hang_stored_speed = 0.0
				if using_momentum:
					momentum -= cost
					show_status_indicator("MOMENTUM CONVERT CLIMB (动量转化攀爬)", Color(0.15, 0.65, 0.95))
				else:
					stamina -= cost
				_play_action_anim("Fixing_Kneeling", climb_duration, 0.1, 1.5)
			else:
				if is_stamina_fatigued:
					if is_momentum_overheated:
						show_status_indicator("FATIGUED & OVERHEATED (体能耗尽，无法攀爬)", Color(1.0, 0.4, 0.1))
					else:
						show_status_indicator("OUT OF MOMENTUM (动量不足以转化)", Color(1.0, 0.4, 0.1))
				else:
					show_status_indicator("OUT OF STAMINA (体力不足)", Color(1.0, 0.7, 0.2))
				return
			
	if not can_climb_ledge and not has_scrambled_this_jump:
		var cost = 20.0
		var can_scramble = false
		var using_momentum = false
		if stamina >= cost and not is_stamina_fatigued:
			can_scramble = true
		elif is_stamina_fatigued and momentum >= cost and not is_momentum_overheated:
			can_scramble = true
			using_momentum = true
			
		if can_scramble:
			is_wall_scrambling = true
			has_scrambled_this_jump = true
			scramble_timer = 0.0
			scramble_start_pos = global_position
			scramble_target_pos = global_position + Vector3(0, 1.6, 0) + char_forward * 0.1
			velocity = Vector3.ZERO
			hang_stored_speed = 0.0
			if using_momentum:
				momentum -= cost
				show_status_indicator("MOMENTUM CONVERT SCRAMBLE (动量转化蹬跃)", Color(0.15, 0.65, 0.95))
			else:
				stamina -= cost
			_play_action_anim("Fixing_Kneeling", scramble_duration, 0.1, 1.5)
		else:
			if is_stamina_fatigued:
				if is_momentum_overheated:
					show_status_indicator("FATIGUED & OVERHEATED (体能耗尽，无法蹬墙)", Color(1.0, 0.4, 0.1))
				else:
					show_status_indicator("OUT OF MOMENTUM (动量不足以转化)", Color(1.0, 0.4, 0.1))
			else:
				show_status_indicator("OUT OF STAMINA (体力不足)", Color(1.0, 0.7, 0.2))

func _process_climb(delta):
	climb_timer += delta
	var t = clampf(climb_timer / climb_duration, 0.0, 1.0)
	
	# Smoothly interpolate position: first vertical, then horizontal
	if t < 0.5:
		var vt = t / 0.5
		vt = ease(vt, -2.0)
		var target_y = lerp(climb_start_pos.y, climb_target_pos.y, vt)
		global_position = Vector3(climb_start_pos.x, target_y, climb_start_pos.z)
	else:
		var ht = (t - 0.5) / 0.5
		ht = ease(ht, -2.0)
		var target_xz = lerp(Vector3(climb_start_pos.x, climb_target_pos.y, climb_start_pos.z), climb_target_pos, ht)
		global_position = target_xz
		
	if t >= 1.0:
		is_climbing = false
		velocity = Vector3.ZERO
		climb_cooldown_timer = 0.3


func _check_wall_run(delta):
	if is_momentum_overheated:
		is_wall_running = false
		is_wall_hanging = false
		return
		
	if is_on_floor() or is_climbing:
		is_wall_running = false
		is_wall_hanging = false
		return

	# If they let go of Space, they drop off
	if not Input.is_key_pressed(KEY_SPACE) or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		is_wall_running = false
		is_wall_hanging = false
		return

	var space_state = get_world_3d().direct_space_state
	var detect_dist = 1.35
	
	# Get camera pivot horizontal forward vector
	var cam_basis = camera_pivot.global_transform.basis
	var forward = -cam_basis.z
	forward.y = 0
	forward = forward.normalized()
	
	# Generate 8 directions horizontal sweep relative to look direction
	var directions = []
	for i in range(8):
		var angle = i * (PI / 4.0)
		var dir = forward.rotated(Vector3.UP, angle)
		directions.append(dir.normalized())
	
	var closest_hit = {}
	var min_dist = 999.0
	
	for dir in directions:
		var start = global_position + Vector3(0, 1.0, 0)
		var end = start + dir * detect_dist
		var query = PhysicsRayQueryParameters3D.create(start, end, 1) # Layer 1
		query.exclude = [get_rid()]
		var result = space_state.intersect_ray(query)
		if not result.is_empty():
			var d = start.distance_to(result.position)
			if d < min_dist:
				min_dist = d
				closest_hit = result
				
	if closest_hit.is_empty():
		# No wall nearby, drop off
		is_wall_running = false
		is_wall_hanging = false
		return
		
	var new_normal = closest_hit.normal
	
	# Smoothly blend normal to guide player around corners
	if is_wall_running or is_wall_hanging:
		current_wall_normal = current_wall_normal.lerp(new_normal, delta * 15.0).normalized()
	else:
		current_wall_normal = new_normal
	
	# Determine movement input
	var move_dir = Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move_dir -= global_transform.basis.z
	if Input.is_key_pressed(KEY_S):
		move_dir += global_transform.basis.z
	if Input.is_key_pressed(KEY_A):
		move_dir -= global_transform.basis.x
	if Input.is_key_pressed(KEY_D):
		move_dir += global_transform.basis.x
	move_dir = move_dir.normalized()
	
	# Trigger Wall Run: Shift + Space + movement key, and haven't run yet this jump
	var want_wall_run = Input.is_key_pressed(KEY_SHIFT) and move_dir.length() > 0.1
	
	if want_wall_run and not has_wall_run_this_jump and not is_wall_running:
		is_wall_running = true
		is_wall_hanging = false
		has_wall_run_this_jump = true
		wall_run_speed = 11.0 # Rapid running speed!
		
	# If we are wall running:
	if is_wall_running:
		# Slow down very gradually over 5 seconds (1.6 m/s2)
		wall_run_speed = max(0.0, wall_run_speed - delta * 1.6)
		
		# Slide direction is projection of move_dir onto wall plane
		var slide_dir = move_dir - current_wall_normal * move_dir.dot(current_wall_normal)
		if slide_dir.length() > 0.1:
			slide_dir = slide_dir.normalized()
			velocity = slide_dir * wall_run_speed
		else:
			# If no active move key is pressed, slide in current look direction
			var look_forward = -global_transform.basis.z
			var auto_slide = look_forward - current_wall_normal * look_forward.dot(current_wall_normal)
			velocity = auto_slide.normalized() * wall_run_speed
			
		velocity.y = 0.0
		
		# Rotate model to face slide direction
		if velocity.length() > 0.1 and model_node:
			var local_vel = global_transform.basis.inverse() * velocity.normalized()
			var target_angle = atan2(local_vel.x, local_vel.z)
			model_node.rotation.y = lerp_angle(model_node.rotation.y, target_angle, delta * 12.0)
		
		# Play rapid sprint animation matching the wall running speed
		var anim_speed = max(0.6, wall_run_speed / 7.0)
		_play_anim("Sprint", 0.15, anim_speed)
		
		# If speed reached 0, transition to hang if they keep holding Space
		if wall_run_speed <= 0.0:
			is_wall_running = false
			is_wall_hanging = true
			
	# If we are hanging:
	elif is_wall_hanging:
		velocity = Vector3.ZERO # Complete freeze on the wall
		_play_anim("Crouch_Idle", 0.25)
	else:
		# Just wall hang by default if Space is held near wall but not running
		is_wall_hanging = true
		velocity = Vector3.ZERO
		_play_anim("Crouch_Idle", 0.25)

func _process_scramble(delta):
	scramble_timer += delta
	var t = clampf(scramble_timer / scramble_duration, 0.0, 1.0)
	
	var vt = ease(t, -2.0)
	global_position = lerp(scramble_start_pos, scramble_target_pos, vt)
	
	if t >= 1.0:
		is_wall_scrambling = false
		velocity = Vector3.ZERO
		climb_cooldown_timer = 0.3
		
		if Input.is_key_pressed(KEY_SPACE) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			is_wall_hanging = true
			
			var space_state = get_world_3d().direct_space_state
			var char_forward = Vector3.ZERO
			if model_node:
				char_forward = model_node.global_transform.basis.z.normalized()
			else:
				char_forward = -global_transform.basis.z.normalized()
				
			var query = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), global_position + Vector3(0, 1.0, 0) + char_forward * 1.5, 1)
			query.exclude = [get_rid()]
			var result = space_state.intersect_ray(query)
			if not result.is_empty():
				current_wall_normal = result.normal
			else:
				current_wall_normal = -char_forward

func play_sound(sound_name: String, pitch_min: float = 0.9, pitch_max: float = 1.1, volume_db: float = 0.0) -> AudioStreamPlayer:
	var stream_path = "res://Audio/" + sound_name + ".ogg"
	if not ResourceLoader.exists(stream_path):
		return null
	var sfx_player = AudioStreamPlayer.new()
	sfx_player.stream = load(stream_path)
	sfx_player.pitch_scale = randf_range(pitch_min, pitch_max)
	sfx_player.volume_db = volume_db
	add_child(sfx_player)
	sfx_player.play()
	sfx_player.finished.connect(func(): sfx_player.queue_free())
	return sfx_player

# Reserved for future Mixamo animation loading (currently unused — original mannequin active)
#func _load_mixamo_animations():
#	pass

func _update_model_visibility():
	var is_aiming_sniper = false
	var active_w = weapon_slots[current_slot]
	if active_w == Weapon.SNIPER and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		is_aiming_sniper = true
		
	var show_mesh = not is_first_person and not is_aiming_sniper
	CharacterAssetUtils.set_meshes_visible(mesh_instances, show_mesh)
	
	if model_node:
		model_node.visible = show_mesh
	if weapon_attachment and is_instance_valid(weapon_attachment):
		weapon_attachment.visible = show_mesh
	if active_weapon_instance and is_instance_valid(active_weapon_instance):
		active_weapon_instance.visible = show_mesh
	if fp_weapon_instance and is_instance_valid(fp_weapon_instance):
		fp_weapon_instance.visible = is_first_person and not is_aiming_sniper

# ==========================================
# DOOMFIST-LIKE GAUNTLET ABILITIES & HELPER METHODS
# ==========================================

func _spawn_gauntlet_laser_trail(from_pos: Vector3, to_pos: Vector3):
	var trail = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	var length = from_pos.distance_to(to_pos)
	if length <= 0.05:
		return
	box_mesh.size = Vector3(0.04, 0.04, length)
	trail.mesh = box_mesh
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.1, 0.6, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.1, 0.6)
	mat.emission_energy_multiplier = 2.0
	trail.material_override = mat
	
	get_tree().current_scene.add_child(trail)
	trail.global_position = from_pos.lerp(to_pos, 0.5)
	trail.look_at(to_pos, Vector3.UP)
	
	var tween = create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.15)
	tween.parallel().tween_property(trail, "scale:x", 0.0, 0.15)
	tween.parallel().tween_property(trail, "scale:y", 0.0, 0.15)
	tween.tween_callback(trail.queue_free)

func _shoot_gauntlet_hand_cannon():
	var w_data = weapons[Weapon.GAUNTLET]
	if w_data.ammo <= 0:
		play_sound("click", 1.0, 1.0, 0.0)
		return
		
	w_data.ammo -= 1
	_update_hud()
	fire_timer = w_data.fire_rate
	
	# Play cross punch animation
	_play_action_anim("Punch_Cross", 0.25, 0.05, 1.3)
	play_sound("zap1", 0.95, 1.05, 2.0)
	
	# Trigger heat wave distortion sphere VFX
	_spawn_heat_distortion_sphere(camera.global_position + (-camera.global_transform.basis.z.normalized()) * 1.5, 3.2)
	
	# Shotgun style: 5 pellets
	var camera_forward = -camera.global_transform.basis.z.normalized()
	var camera_right = camera.global_transform.basis.x.normalized()
	var camera_up = camera.global_transform.basis.y.normalized()
	
	var space_state = get_world_3d().direct_space_state
	var pellets = 5
	var spread = 0.08
	
	for i in range(pellets):
		var offset_x = randf_range(-spread, spread)
		var offset_y = randf_range(-spread, spread)
		var shoot_dir = (camera_forward + camera_right * offset_x + camera_up * offset_y).normalized()
		
		var start_pos = camera.global_position
		var end_pos = start_pos + shoot_dir * 18.0
		
		var query = PhysicsRayQueryParameters3D.create(start_pos, end_pos, 1 | 2)
		query.exclude = [get_rid()]
		var result = space_state.intersect_ray(query)
		
		var final_hit = end_pos
		if not result.is_empty():
			final_hit = result.position
			var hit_obj = result.collider
			if hit_obj:
				if hit_obj.has_method("take_damage"):
					hit_obj.take_damage(w_data.damage, "body", self)
				elif hit_obj.get_parent() and hit_obj.get_parent().has_method("take_damage"):
					hit_obj.get_parent().take_damage(w_data.damage, "body", self)
					
		_spawn_gauntlet_laser_trail(global_position + Vector3(0, 1.0, 0) - global_transform.basis.z * 0.5, final_hit)

func _gauntlet_rocket_punch_release():
	var charge = clampf(rocket_punch_charge_timer / 1.0, 0.0, 1.0)
	if charge < 0.1:
		return
	
	is_punching = true
	punch_dash_timer = lerp(0.18, 0.42, charge)
	hit_enemies_this_punch.clear()
	
	# Spawn visual release ring at player's feet
	_spawn_expanding_ring(global_position + Vector3(0.0, 0.1, 0.0), Vector3.UP, Color(1.0, 0.1, 0.6), 0.5, 3.5, 0.25)
	
	var cam_forward = -camera.global_transform.basis.z.normalized()
	cam_forward.y = 0.0
	punch_direction = cam_forward.normalized()
	
	var shake = create_tween()
	shake.tween_property(camera, "v_offset", -0.15, 0.04)
	shake.chain().tween_property(camera, "v_offset", 0.0, 0.08)
	
	_play_action_anim("Punch_Cross", 0.35, 0.05, 1.4)
	play_sound("clothBelt2", 0.8, 1.0, 4.0)

func _cancel_rocket_punch_into_jump():
	is_punching = false
	var charge = clampf(rocket_punch_charge_timer / 1.0, 0.0, 1.0)
	var carry_speed = lerp(12.0, 24.0, charge)
	velocity = punch_direction * carry_speed + Vector3(0.0, JUMP_VELOCITY * 1.35, 0.0)
	
	_play_anim("Jump_Start", 0.1)
	play_sound("footstep00", 1.0, 1.1, 0.0)
	show_status_indicator("PUNCH JUMP CANCEL", Color(1.0, 0.2, 0.6))

func _check_punch_collisions(delta):
	var charge = clampf(rocket_punch_charge_timer / 1.0, 0.0, 1.0)
	var punch_damage = lerp(8.0, 18.0, charge)
	var knockback_force = lerp(8.0, 48.0, charge)
	
	var hit_enemy: Node3D = null
	for enemy in get_tree().get_nodes_in_group("Enemy"):
		if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var dist = (enemy.global_position - global_position).length()
		if dist <= 2.3:
			hit_enemy = enemy
			break
			
	if hit_enemy:
		is_punching = false
		velocity = punch_direction * 4.0
		
		var impact_origin = global_position
		var aoe_radius = 4.8
		_spawn_expanding_sphere(impact_origin, Color(1.0, 0.1, 0.6), 0.5, aoe_radius, 0.28)
		_spawn_expanding_ring(impact_origin + Vector3(0.0, 0.1, 0.0), Vector3.UP, Color(1.0, 0.1, 0.6), 0.5, aoe_radius, 0.28)
		for enemy in get_tree().get_nodes_in_group("Enemy"):
			if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
				continue
			var to_enemy = enemy.global_position - impact_origin
			var dist = to_enemy.length()
			if dist <= aoe_radius:
				enemy.take_damage(punch_damage, "body", self)
				_gauntlet_skill_lifesteal(punch_damage)
				
				var enemy_body = enemy if enemy is CharacterBody3D else enemy.get_parent()
				if enemy_body is CharacterBody3D:
					var knock_dir = to_enemy.normalized()
					knock_dir.y = lerp(0.12, 0.48, charge)
					if "stagger_timer" in enemy_body:
						enemy_body.stagger_timer = lerp(0.6, 2.0, charge)
					enemy_body.velocity = knock_dir * knockback_force
						
		play_sound("impactBody_heavy", 0.9, 1.1, 2.0)
		show_status_indicator("PUNCH IMPACT!", Color(1.0, 0.1, 0.6))

func _gauntlet_rising_uppercut():
	if fire_timer > 0.0:
		return
		
	fire_timer = 0.6
	_play_action_anim("Punch_Jab", 0.4, 0.05, 1.3)
	play_sound("swipe", 0.9, 1.1, 2.0)
	
	velocity.y = 13.5
	var fwd = -global_transform.basis.z.normalized()
	velocity.x = fwd.x * 3.5
	velocity.z = fwd.z * 3.5
	
	# Spawn visual uppercut cylinder and ground ring FX
	_spawn_expanding_cylinder(global_position, Color(1.0, 0.2, 0.6), 1.2, 3.2, 4.0, 0.25)
	_spawn_expanding_ring(global_position + Vector3(0.0, 0.1, 0.0), Vector3.UP, Color(1.0, 0.2, 0.6), 0.5, 3.8, 0.25)
	
	for enemy in get_tree().get_nodes_in_group("Enemy"):
		if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var dist = global_position.distance_to(enemy.global_position)
		if dist <= 3.8:
			enemy.take_damage(12, "body", self)
			_gauntlet_skill_lifesteal(12.0)
			var enemy_body = enemy if enemy is CharacterBody3D else enemy.get_parent()
			if enemy_body is CharacterBody3D:
				if "stagger_timer" in enemy_body:
					enemy_body.stagger_timer = 1.5
				# Match player's upward velocity so enemy flies WITH player
				enemy_body.velocity.y = 14.0
				# Pull enemy toward player so they stay in front
				var to_player = (global_position - enemy_body.global_position)
				to_player.y = 0.0
				if to_player.length() > 0.3:
					var pull = to_player.normalized() * 3.0
					enemy_body.velocity.x = pull.x + fwd.x * 2.0
					enemy_body.velocity.z = pull.z + fwd.z * 2.0
				else:
					enemy_body.velocity.x = fwd.x * 2.0
					enemy_body.velocity.z = fwd.z * 2.0
			play_sound("impactBody_heavy", 1.0, 1.1, 1.0)
			
	show_status_indicator("RISING UPPERCUT", Color(1.0, 0.2, 0.6))

func _gauntlet_seismic_slam():
	if fire_timer > 0.0:
		return
		
	fire_timer = 0.8
	is_slamming = true
	slam_air_time = 0.0
	
	var look_dir = -camera.global_transform.basis.z.normalized()
	velocity = look_dir * 23.0
	
	_play_anim("Jump_Start", 0.08)
	play_sound("swipe", 0.8, 1.0, 1.0)
	show_status_indicator("SEISMIC SLAM LEAP", Color(0.9, 0.5, 0.1))

func _execute_seismic_slam_impact():
	is_slamming = false
	_play_action_anim("Jump_Land", 0.4, 0.05, 1.2)
	play_sound("impactMining", 0.9, 1.1, 3.0)
	
	# Spawn visual slam orange ring FX on the ground
	_spawn_expanding_ring(global_position + Vector3(0.0, 0.1, 0.0), Vector3.UP, Color(0.9, 0.5, 0.1), 0.5, 6.5, 0.3)
	
	var shake = create_tween()
	shake.tween_property(camera, "v_offset", -0.2, 0.05)
	shake.chain().tween_property(camera, "v_offset", 0.0, 0.1)
	
	var base_damage = 8.0
	var scaling = minf(slam_air_time * 12.0, 15.0)
	var final_damage = int(base_damage + scaling)
	
	var origin = global_position
	var forward = -global_transform.basis.z.normalized()
	
	for enemy in get_tree().get_nodes_in_group("Enemy"):
		if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		
		var to_enemy = enemy.global_position - origin
		var dist = to_enemy.length()
		if dist <= 6.5:
			var dot = forward.dot(to_enemy.normalized())
			if dot > 0.4:
				enemy.take_damage(final_damage, "body", self)
				_gauntlet_skill_lifesteal(final_damage)
				var pull_dir = -to_enemy.normalized()
				pull_dir.y = 0.15
				
				var enemy_body = enemy if enemy is CharacterBody3D else enemy.get_parent()
				if enemy_body is CharacterBody3D:
					if "stagger_timer" in enemy_body:
						enemy_body.stagger_timer = 0.8
					enemy_body.velocity = pull_dir * 9.0
				play_sound("impactBody_heavy", 1.0, 1.2, 0.0)
				
	show_status_indicator("SLAM IMPACT: " + str(final_damage) + " DAMAGE", Color(0.9, 0.5, 0.1))

func _gauntlet_meteor_strike():
	if fire_timer > 0.0 or is_using_ult:
		return
		
	is_using_ult = true
	var active_w = weapon_slots[current_slot]
	weapons[active_w].ammo = weapons[active_w].max_ammo # instantly refill hand cannon
	_update_hud()
	
	ult_timer = 4.0
	has_triggered_r_ult = true
	ult_target_pos = global_position
	
	play_sound("clothBelt2", 0.6, 0.8, 5.0)
	if model_node:
		model_node.visible = false
	collision_shape.disabled = true
	global_position.y += 35.0
	
	if ult_marker:
		ult_marker.queue_free()
		
	ult_marker = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 5.0
	cyl.bottom_radius = 5.0
	cyl.height = 0.1
	ult_marker.mesh = cyl
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.1, 0.2, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.1, 0.2)
	mat.emission_energy_multiplier = 1.5
	ult_marker.material_override = mat
	
	get_tree().current_scene.add_child(ult_marker)
	_update_ult_marker_position(0.0)
	show_status_indicator("METEOR STRIKE ACTIVATED", Color(1.0, 0.1, 0.2))

func _update_ult_marker_position(delta):
	if not ult_marker or not is_instance_valid(ult_marker):
		return
		
	var input_dir = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1
		
	input_dir = input_dir.normalized()
	
	# Move relative to camera yaw
	var cam_fwd = -camera_pivot.global_transform.basis.z
	cam_fwd.y = 0.0
	if cam_fwd.length() > 0.01:
		cam_fwd = cam_fwd.normalized()
	else:
		cam_fwd = -global_transform.basis.z.normalized()
	
	var cam_right = camera_pivot.global_transform.basis.x
	cam_right.y = 0.0
	if cam_right.length() > 0.01:
		cam_right = cam_right.normalized()
	else:
		cam_right = global_transform.basis.x.normalized()
	
	var move_dir = cam_fwd * input_dir.y + cam_right * input_dir.x
	if move_dir.length() > 0.1:
		move_dir = move_dir.normalized()
		ult_target_pos += move_dir * 25.0 * delta # 25m/s movement speed
		
	# Raycast from ult_target_pos high up to snap to ground
	var space_state = get_world_3d().direct_space_state
	var start_snap = Vector3(ult_target_pos.x, ult_target_pos.y + 15.0, ult_target_pos.z)
	var end_snap = Vector3(ult_target_pos.x, ult_target_pos.y - 30.0, ult_target_pos.z)
	var query = PhysicsRayQueryParameters3D.create(start_snap, end_snap, 1)
	var result = space_state.intersect_ray(query)
	
	if not result.is_empty():
		ult_target_pos.y = result.position.y
	else:
		# Fallback to snap using player original ground height
		var down_query = PhysicsRayQueryParameters3D.create(ult_target_pos + Vector3(0.0, 10.0, 0.0), ult_target_pos + Vector3(0.0, -80.0, 0.0), 1)
		var down_result = space_state.intersect_ray(down_query)
		if not down_result.is_empty():
			ult_target_pos.y = down_result.position.y
		
	ult_marker.global_position = ult_target_pos

func _gauntlet_meteor_strike_slam():
	if not is_using_ult or is_ult_slamming:
		return
		
	is_ult_slamming = true
	is_using_ult = false
	ult_landing_y = ult_target_pos.y
	
	# Enable collision BEFORE falling so we can block on floors
	collision_shape.disabled = false
	if model_node:
		model_node.visible = true
		
	if ult_marker:
		global_position.x = ult_marker.global_position.x
		global_position.z = ult_marker.global_position.z
		global_position.y = ult_landing_y + 25.0
		ult_marker.queue_free()
		ult_marker = null
		
	velocity = Vector3.DOWN * 45.0
	play_sound("swipe", 0.6, 0.8, 5.0)

func _execute_meteor_strike_impact():
	is_ult_slamming = false
	is_using_ult = false
	has_triggered_r_ult = false
	
	collision_shape.disabled = false
	if model_node:
		model_node.visible = true
		
	var shake = create_tween()
	shake.tween_property(camera, "v_offset", -0.4, 0.05)
	shake.chain().tween_property(camera, "v_offset", 0.1, 0.1)
	shake.chain().tween_property(camera, "v_offset", 0.0, 0.15)
	
	play_sound("impactMining", 0.7, 0.9, 6.0)
	
	# Spawn visual ultimate giant explosion dome and ground ring FX
	var origin = global_position
	_spawn_expanding_sphere(origin, Color(1.0, 0.1, 0.2), 1.0, 9.0, 0.35)
	_spawn_expanding_ring(origin + Vector3(0.0, 0.1, 0.0), Vector3.UP, Color(1.0, 0.1, 0.2), 0.5, 9.0, 0.4)
	
	var explosion_radius = 8.0
	
	for enemy in get_tree().get_nodes_in_group("Enemy"):
		if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue 
		
		var to_enemy = enemy.global_position - origin
		var dist = to_enemy.length()
		if dist <= explosion_radius:
			var ratio = clampf(1.0 - (dist / explosion_radius), 0.0, 1.0)
			var dmg = int(lerp(15.0, 80.0, ratio))
			enemy.take_damage(int(dmg), "body", self)
			
			var enemy_body = enemy if enemy is CharacterBody3D else enemy.get_parent()
			if enemy_body is CharacterBody3D:
				var knock_dir = to_enemy.normalized()
				knock_dir.y = 0.45
				var force = lerp(20.0, 55.0, ratio)
				if "stagger_timer" in enemy_body:
					enemy_body.stagger_timer = lerp(1.2, 3.0, ratio)
				enemy_body.velocity = knock_dir * force
				
			_gauntlet_skill_lifesteal(dmg)
					
	show_status_indicator("METEOR IMPACT CRASH!", Color(1.0, 0.1, 0.2))

# ==========================================================
# GAUNTLET SKILL LIFESTEAL & AMMO UI
# ==========================================================


func _gauntlet_skill_lifesteal(damage_dealt: float):
	var heal_amount = damage_dealt * 0.30
	if health < max_health:
		var missing = max_health - health
		if heal_amount <= missing:
			health += int(heal_amount)
			heal_amount = 0.0
		else:
			health = max_health
			heal_amount -= missing
	if heal_amount > 0.0:
		gauntlet_shield = minf(gauntlet_shield + heal_amount, 75.0)
	_update_stamina_and_momentum_bars()

var gauntlet_ammo_container: HBoxContainer = null
var gauntlet_ammo_rects: Array = []

func _update_gauntlet_ammo_indicator():
	var main = get_tree().current_scene
	if not main:
		return
	var ui = main.get_node_or_null("UI")
	if not ui:
		return
	
	var active_w = weapon_slots[current_slot]
	
	if active_w != Weapon.GAUNTLET:
		if gauntlet_ammo_container and is_instance_valid(gauntlet_ammo_container):
			gauntlet_ammo_container.visible = false
		return
	
	if gauntlet_ammo_container == null or not is_instance_valid(gauntlet_ammo_container):
		gauntlet_ammo_container = HBoxContainer.new()
		gauntlet_ammo_container.set_anchors_preset(Control.PRESET_CENTER)
		gauntlet_ammo_container.grow_horizontal = Control.GROW_DIRECTION_BOTH
		gauntlet_ammo_container.grow_vertical = Control.GROW_DIRECTION_BOTH
		gauntlet_ammo_container.offset_top = 30
		gauntlet_ammo_container.offset_bottom = 52
		gauntlet_ammo_container.add_theme_constant_override("separation", 5)
		gauntlet_ammo_container.alignment = BoxContainer.ALIGNMENT_CENTER
		gauntlet_ammo_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
		gauntlet_ammo_rects.clear()
		for i in range(4):
			var rect = ColorRect.new()
			rect.custom_minimum_size = Vector2(8, 22)
			rect.color = Color(0.25, 0.65, 1.0, 0.85)
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gauntlet_ammo_container.add_child(rect)
			gauntlet_ammo_rects.append(rect)
		
		ui.add_child(gauntlet_ammo_container)
	
	gauntlet_ammo_container.visible = true
	
	var w_data = weapons[Weapon.GAUNTLET]
	var current_ammo = w_data.ammo
	
	# Rects are laid out left-to-right: index 0=leftmost, 3=rightmost
	# Consume from right to left: rightmost (index 3) is consumed first
	for i in range(4):
		var ammo_slot = i + 1  # slot 1,2,3,4
		if ammo_slot <= current_ammo:
			gauntlet_ammo_rects[i].color = Color(0.25, 0.65, 1.0, 0.85)
		else:
			gauntlet_ammo_rects[i].color = Color(0.3, 0.3, 0.3, 0.5)

# ==========================================================
# VISUAL FX SPANNING HELPER METHODS
# ==========================================================

func _spawn_expanding_sphere(pos: Vector3, color: Color, start_size: float, end_size: float, duration: float):
	var mesh_inst = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	mesh_inst.mesh = sphere
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b)
	mat.emission_energy_multiplier = 2.5
	mesh_inst.material_override = mat
	
	get_tree().current_scene.add_child(mesh_inst)
	mesh_inst.global_position = pos
	mesh_inst.scale = Vector3.ONE * start_size
	
	var tween = create_tween()
	tween.tween_property(mesh_inst, "scale", Vector3.ONE * end_size, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.tween_callback(mesh_inst.queue_free)

func _spawn_expanding_ring(pos: Vector3, normal: Vector3, color: Color, start_radius: float, end_radius: float, duration: float):
	var mesh_inst = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	mesh_inst.mesh = torus
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b)
	mat.emission_energy_multiplier = 3.5
	mesh_inst.material_override = mat
	
	get_tree().current_scene.add_child(mesh_inst)
	mesh_inst.global_position = pos
	
	if normal.dot(Vector3.UP) < 0.99:
		mesh_inst.look_at(pos + normal, Vector3.UP)
		
	mesh_inst.scale = Vector3(start_radius, 1.0, start_radius)
	
	var tween = create_tween()
	tween.tween_property(mesh_inst, "scale", Vector3(end_radius, 1.0, end_radius), duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.tween_callback(mesh_inst.queue_free)

func _spawn_expanding_cylinder(pos: Vector3, color: Color, start_rad: float, end_rad: float, height: float, duration: float):
	var mesh_inst = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = height
	mesh_inst.mesh = cyl
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b)
	mat.emission_energy_multiplier = 2.2
	mesh_inst.material_override = mat
	
	get_tree().current_scene.add_child(mesh_inst)
	mesh_inst.global_position = pos + Vector3(0.0, height / 2.0, 0.0)
	mesh_inst.scale = Vector3(start_rad, 1.0, start_rad)
	
	var tween = create_tween()
	tween.tween_property(mesh_inst, "scale", Vector3(end_rad, 1.0, end_rad), duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.tween_callback(mesh_inst.queue_free)

# ==========================================
# 投掷道具抛出系统 THROWABLE PROJECTILE LAUNCH
# ==========================================

func _throw_projectile():
	var t_data = throwables[current_throwable]
	if t_data.count <= 0:
		show_status_indicator("⚠️ " + t_data.name + " 已用完！", Color(1.0, 0.4, 0.2))
		return
	
	t_data.count -= 1
	_update_hud()
	
	# 计算抛出力度 Calculate throw force based on charge
	var charge_ratio = clampf(throw_charge_timer / MAX_THROW_CHARGE, 0.0, 1.0)
	var throw_force = lerp(MIN_THROW_FORCE, MAX_THROW_FORCE, charge_ratio)
	
	# 抛出方向 = 摄像机朝向 + 略微上扬 Throw direction = camera forward + slight upward arc
	var throw_dir = -camera.global_transform.basis.z.normalized()
	throw_dir.y += 0.25  # 略微上抛
	throw_dir = throw_dir.normalized()
	
	# 生成投掷物实体 Spawn throwable projectile
	var ThrowableScript = load("res://player/throwable_projectile.gd")
	if ThrowableScript:
		var projectile = RigidBody3D.new()
		projectile.set_script(ThrowableScript)
		get_tree().current_scene.add_child(projectile)
		
		# 起始位置在玩家面前 Spawn in front of player
		var spawn_pos = camera.global_transform.origin + throw_dir * 0.8
		projectile.global_position = spawn_pos
		
		# 初始化投掷物 Setup throwable with type and impulse
		if projectile.has_method("setup"):
			projectile.setup(current_throwable, throw_dir, throw_force)
	
	# 播放投掷动画和音效 Play throw animation & sound
	_play_action_anim("Punch_Cross", 0.3, 0.05, 1.2)
	play_sound("clothBelt", 0.9, 1.1, 2.0)
	
	show_status_indicator("💣 " + t_data.name + " 已投掷！ (剩余: " + str(t_data.count) + ")", Color(0.9, 0.8, 0.2))

# ==========================================
# 战术装备部署与操控 TACTICAL EQUIPMENT DEPLOY & CONTROL
# ==========================================

func _deploy_tactical_device():
	var tg_data = tac_gear_data[current_tac_gear]
	if tg_data.count <= 0:
		show_status_indicator("⚠️ " + tg_data.name + " 已用完！", Color(1.0, 0.4, 0.2))
		return
	
	# 抛出方向 Throw direction
	var throw_dir = -camera.global_transform.basis.z.normalized()
	throw_dir.y += 0.15
	throw_dir = throw_dir.normalized()
	var spawn_pos = camera.global_transform.origin + throw_dir * 1.2
	
	if current_tac_gear == TacGear.DRONE:
		if deployed_drone and is_instance_valid(deployed_drone):
			deployed_drone.queue_free()
			deployed_drone = null
			
		var DroneScript = load("res://player/tactical_drone.gd")
		if DroneScript:
			var drone = CharacterBody3D.new()
			drone.set_script(DroneScript)
			get_tree().current_scene.add_child(drone)
			drone.global_position = spawn_pos
			if drone.has_method("setup"):
				drone.setup(self)
			deployed_drone = drone
			
			# 连接信号 Connect signals
			if drone.has_signal("drone_destroyed"):
				drone.drone_destroyed.connect(_on_drone_destroyed)
			if drone.has_signal("distance_warning"):
				drone.distance_warning.connect(_on_tac_device_dist_warning)
			if drone.has_signal("distance_critical"):
				drone.distance_critical.connect(_on_tac_device_dist_critical)
	
	elif current_tac_gear == TacGear.RECON_CAR:
		if deployed_car and is_instance_valid(deployed_car):
			deployed_car.queue_free()
			deployed_car = null
			
		var CarScript = load("res://player/recon_car.gd")
		if CarScript:
			var car = CharacterBody3D.new()
			car.set_script(CarScript)
			get_tree().current_scene.add_child(car)
			car.global_position = spawn_pos
			if car.has_method("setup"):
				car.setup(self)
			deployed_car = car
			
			# 连接信号
			if car.has_signal("car_destroyed"):
				car.car_destroyed.connect(_on_car_destroyed)
			if car.has_signal("distance_warning"):
				car.distance_warning.connect(_on_tac_device_dist_warning)
			if car.has_signal("distance_critical"):
				car.distance_critical.connect(_on_tac_device_dist_critical)
	
	tac_device_held = false
	_play_action_anim("Punch_Cross", 0.3, 0.05, 1.2)
	play_sound("clothBelt", 0.9, 1.1, 2.0)
	show_status_indicator("📡 " + tg_data.name + " 已部署！按 5 选定该装备并按 H 操控", Color(0.2, 0.95, 1.0))
	_update_hud()

func _use_tactical_equipment():
	if is_controlling_tac_device:
		# 退出当前设备操控 Return to player view
		_exit_tac_device_control()
		return
		
	# 根据当前 5号位选中的战术装备进入相应设备或切换护盾
	if current_tac_gear == TacGear.DRONE:
		if deployed_drone and is_instance_valid(deployed_drone):
			active_tac_device = deployed_drone
			_enter_tac_device_control()
		else:
			show_status_indicator("⚠️ 战术无人机尚未部署！先按 5 选中无人机再按左键抛出", Color(1.0, 0.5, 0.2))
	elif current_tac_gear == TacGear.RECON_CAR:
		if deployed_car and is_instance_valid(deployed_car):
			active_tac_device = deployed_car
			_enter_tac_device_control()
		else:
			show_status_indicator("⚠️ 探测小车尚未部署！先按 5 选中小车再按左键抛出", Color(1.0, 0.5, 0.2))
	elif current_tac_gear == TacGear.I_FIELD_SHIELD:
		_press_i_field_shield()

func _enter_tac_device_control():
	if not active_tac_device or not is_instance_valid(active_tac_device):
		return
	
	is_controlling_tac_device = true
	tac_device_distance_timer = 0.0
	
	# 激活设备操控 Activate device control
	if active_tac_device.has_method("start_control"):
		active_tac_device.start_control()
	
	# 保持玩家 3D 人物身体模型可见！ Keep player body mesh visible in world!
	if model_node:
		model_node.visible = true
	CharacterAssetUtils.set_meshes_visible(mesh_instances, true)
	if fp_weapon_instance and is_instance_valid(fp_weapon_instance):
		fp_weapon_instance.visible = false
	
	# 创建战术设备操控 HUD Create tactical device HUD
	_create_tac_device_hud()
	
	show_status_indicator("📡 进入 " + tac_gear_data[current_tac_gear].name + " 操控模式 (按 H 返回)", Color(0.2, 0.95, 1.0))

func _exit_tac_device_control():
	is_controlling_tac_device = false
	tac_device_distance_timer = 0.0
	
	# 停止设备操控 Stop device control
	if active_tac_device and is_instance_valid(active_tac_device) and active_tac_device.has_method("stop_control"):
		active_tac_device.stop_control()
	
	# 恢复玩家摄像机 Restore player camera
	if camera:
		camera.current = true
	
	# 恢复模型可见性 Restore model visibility
	_update_model_visibility()
	
	# 移除战术设备 HUD Remove tactical HUD
	_remove_tac_device_hud()
	
	show_status_indicator("👤 已返回玩家操控", Color(0.2, 0.95, 1.0))

func _press_i_field_shield():
	if i_field_shield_node == null or not is_instance_valid(i_field_shield_node):
		var ShieldScript = load("res://player/i_field_shield.gd")
		if ShieldScript:
			i_field_shield_node = Node3D.new()
			i_field_shield_node.set_script(ShieldScript)
			get_tree().current_scene.add_child(i_field_shield_node)
			if i_field_shield_node.has_method("setup"):
				i_field_shield_node.setup(self)
			if i_field_shield_node.has_signal("shield_broken"):
				i_field_shield_node.shield_broken.connect(_on_i_field_broken)
			if i_field_shield_node.has_signal("shield_deactivated"):
				i_field_shield_node.shield_deactivated.connect(_on_i_field_deactivated)
	
	if i_field_shield_node and is_instance_valid(i_field_shield_node):
		if "is_shield_broken" in i_field_shield_node and i_field_shield_node.is_shield_broken:
			var ratio = int((i_field_shield_node.shield_hp / i_field_shield_node.max_shield_hp) * 100)
			show_status_indicator("⚠️ 护盾充能过载中！必须充能满100%后解锁 (目前: " + str(ratio) + "%)", Color(1.0, 0.3, 0.2))
		elif i_field_shield_node.has_method("activate"):
			if i_field_shield_node.activate():
				i_field_active = true
				show_status_indicator("🛡️ I立场护盾 正在展开 (按住 H 维持)", Color(0.2, 0.85, 1.0))
			else:
				show_status_indicator("⚠️ 护盾充能不足！", Color(1.0, 0.4, 0.2))
	_update_hud()

func _release_i_field_shield():
	if i_field_shield_node and is_instance_valid(i_field_shield_node) and i_field_shield_node.has_method("deactivate"):
		i_field_shield_node.deactivate()
	i_field_active = false
	show_status_indicator("🛡️ I立场护盾 已收回 (充能持续恢复)", Color(0.5, 0.8, 1.0))
	_update_hud()

func _on_i_field_broken():
	i_field_active = false
	show_status_indicator("💥 I立场护盾 被击碎过载！恢复至 100% 前无法展开！", Color(1.0, 0.3, 0.2))
	_update_hud()

func _on_i_field_deactivated():
	i_field_active = false
	show_status_indicator("🛡️ I立场护盾 持续时间结束", Color(0.5, 0.8, 1.0))
	_update_hud()

# ==========================================
# 战术设备距离信号回调 Tactical Device Distance Callbacks
# ==========================================

func _on_tac_device_dist_warning(distance: float):
	if is_controlling_tac_device and tac_hud:
		_update_tac_hud_distance(distance, false)

func _on_tac_device_dist_critical(distance: float):
	if is_controlling_tac_device:
		tac_device_distance_timer += get_physics_process_delta_time()
		if tac_hud:
			_update_tac_hud_distance(distance, true)
		
		if tac_device_distance_timer >= TAC_DEVICE_OVERDIST_TIMEOUT:
			# 超时强制销毁 Force destroy on timeout
			show_status_indicator("⚠️ 设备超出最大操控范围，已销毁！", Color(1.0, 0.3, 0.2))
			_force_destroy_tac_device()

func _on_drone_destroyed():
	if is_controlling_tac_device and active_tac_device == deployed_drone:
		_exit_tac_device_control()
	deployed_drone = null
	show_status_indicator("💥 战术无人机 已被摧毁！", Color(1.0, 0.3, 0.2))
	_update_hud()

func _on_car_destroyed():
	if is_controlling_tac_device and active_tac_device == deployed_car:
		_exit_tac_device_control()
	deployed_car = null
	show_status_indicator("💥 探测小车 已被摧毁！", Color(1.0, 0.3, 0.2))
	_update_hud()

func _force_destroy_tac_device():
	_exit_tac_device_control()
	if active_tac_device and is_instance_valid(active_tac_device):
		if active_tac_device == deployed_drone:
			deployed_drone = null
		elif active_tac_device == deployed_car:
			deployed_car = null
		active_tac_device.queue_free()
	active_tac_device = null
	_update_hud()

# ==========================================
# 通用 E 键交互与战术载具控制 Universal E Interaction & Vehicle System
# ==========================================

func _try_universal_interaction() -> bool:
	# 1. 优先靠近载具上车 Drive vehicle
	if is_instance_valid(nearby_drivable_vehicle):
		_board_vehicle(nearby_drivable_vehicle)
		return true
		
	# 2. 靠近 NPC 对话 / 控制台交互 Talk to NPC / Control Terminal
	if is_instance_valid(current_interactable_npc):
		if current_interactable_npc.has_method("interact"):
			current_interactable_npc.interact(self)
			return true
		elif current_interactable_npc.has_method("trigger_dialogue"):
			current_interactable_npc.trigger_dialogue()
			return true
		
	# 3. 拾取地面掉落物品 Pick up hovered item
	if is_instance_valid(last_hovered_interactable):
		# 让 _unhandled_input / Hold E 逻辑响应
		return true
		
	# 4. RayCast 准心瞄准的可交互节点 Raycast object
	if ray_cast and ray_cast.is_colliding():
		var col = ray_cast.get_collider()
		if col and col.has_method("interact"):
			col.interact(self)
			return true
			
	return false

func _board_vehicle(vehicle: Node3D):
	if not is_instance_valid(vehicle):
		return
	is_driving_vehicle = true
	current_driven_vehicle = vehicle
	
	if model_node:
		model_node.visible = false
	CharacterAssetUtils.set_meshes_visible(mesh_instances, false)
	if fp_weapon_instance and is_instance_valid(fp_weapon_instance):
		fp_weapon_instance.visible = false
	if weapon_attachment and is_instance_valid(weapon_attachment):
		weapon_attachment.visible = false
		
	if vehicle.has_method("board"):
		vehicle.board(self)
	show_status_indicator("🏎️ 已进入战术战车！(WASD 驾驶 | V 切换视角 | L 大灯 | E 下车)", Color(0.2, 0.95, 1.0))

func _unboard_vehicle():
	if not is_driving_vehicle or not is_instance_valid(current_driven_vehicle):
		return
	is_driving_vehicle = false
	
	var exit_pos = global_position
	if current_driven_vehicle.has_method("unboard"):
		exit_pos = current_driven_vehicle.unboard()
	current_driven_vehicle = null
	
	global_position = exit_pos
	_update_model_visibility()
	_update_weapon_mesh()
	if camera:
		camera.make_current()
		
	show_status_indicator("👤 已安全下车", Color(0.2, 0.95, 1.0))

# ==========================================
# 战术设备操控 HUD TACTICAL DEVICE CONTROL HUD
# ==========================================

func _create_tac_device_hud():
	_remove_tac_device_hud()
	
	var main = get_tree().current_scene
	if not main:
		return
	var ui = main.get_node_or_null("UI")
	if not ui:
		return
	
	tac_hud = Control.new()
	tac_hud.name = "TacDeviceHUD"
	tac_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(tac_hud)
	
	# 设备名称标签 Device name label (top-left)
	var name_label = Label.new()
	name_label.name = "DeviceName"
	name_label.text = "📡 " + tac_gear_data[current_tac_gear].name + " 操控模式"
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.8))
	name_label.position = Vector2(20, 20)
	tac_hud.add_child(name_label)
	
	# 距离显示 Distance display (top-center)
	var dist_label = Label.new()
	dist_label.name = "DistanceLabel"
	dist_label.text = "距离: 0.0m"
	dist_label.add_theme_font_size_override("font_size", 22)
	dist_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	dist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dist_label.anchors_preset = Control.PRESET_CENTER_TOP
	dist_label.anchor_left = 0.35
	dist_label.anchor_right = 0.65
	dist_label.anchor_top = 0.02
	dist_label.anchor_bottom = 0.06
	tac_hud.add_child(dist_label)
	
	# 警告标签 Warning label (below distance)
	var warn_label = Label.new()
	warn_label.name = "WarningLabel"
	warn_label.text = ""
	warn_label.add_theme_font_size_override("font_size", 18)
	warn_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.2))
	warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn_label.anchors_preset = Control.PRESET_CENTER_TOP
	warn_label.anchor_left = 0.3
	warn_label.anchor_right = 0.7
	warn_label.anchor_top = 0.06
	warn_label.anchor_bottom = 0.10
	tac_hud.add_child(warn_label)
	
	# 操作提示 Control hint (bottom-center)
	var hint_label = Label.new()
	hint_label.name = "HintLabel"
	hint_label.text = "WASD 移动 | 鼠标 视角 | Space 上升 | Ctrl 下降 | H 返回玩家"
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.anchors_preset = Control.PRESET_CENTER_BOTTOM
	hint_label.anchor_left = 0.2
	hint_label.anchor_right = 0.8
	hint_label.anchor_top = 0.92
	hint_label.anchor_bottom = 0.96
	tac_hud.add_child(hint_label)
	
	# 速度显示 Speed display (bottom-left)
	var speed_label = Label.new()
	speed_label.name = "SpeedLabel"
	speed_label.text = "速度: 0.0 m/s"
	speed_label.add_theme_font_size_override("font_size", 16)
	speed_label.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0))
	speed_label.position = Vector2(20, -60)
	speed_label.anchors_preset = Control.PRESET_BOTTOM_LEFT
	speed_label.anchor_top = 0.88
	speed_label.anchor_bottom = 0.92
	tac_hud.add_child(speed_label)
	
	# 绿色扫描线边框效果 Green scan line border effect
	var border = ColorRect.new()
	border.name = "ScanBorder"
	border.color = Color(0.1, 0.9, 0.4, 0.08)
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tac_hud.add_child(border)
	tac_hud.move_child(border, 0)  # 放在最底层
	
	# 水平扫描线 VFX (科技感横条纹叠加)
	for i in range(0, 12):
		var scan_line = ColorRect.new()
		scan_line.color = Color(0.08, 0.95, 0.55, 0.04)
		scan_line.set_anchors_preset(Control.PRESET_FULL_RECT)
		scan_line.anchor_top = float(i) / 12.0
		scan_line.anchor_bottom = float(i) / 12.0 + 0.002
		scan_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tac_hud.add_child(scan_line)

func _remove_tac_device_hud():
	if tac_hud and is_instance_valid(tac_hud):
		tac_hud.queue_free()
		tac_hud = null

func _update_tac_hud_distance(distance: float, is_critical: bool):
	if not tac_hud or not is_instance_valid(tac_hud):
		return
	
	var dist_label = tac_hud.get_node_or_null("DistanceLabel")
	if dist_label:
		dist_label.text = "距离: " + str(snapped(distance, 0.1)) + "m"
		if is_critical:
			dist_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
		elif distance > tac_gear_data[current_tac_gear].range * 0.73:
			dist_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
		else:
			dist_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	
	var warn_label = tac_hud.get_node_or_null("WarningLabel")
	if warn_label:
		if is_critical:
			var remaining = TAC_DEVICE_OVERDIST_TIMEOUT - tac_device_distance_timer
			warn_label.text = "⚠️ 超出最大范围！自动销毁倒计时: " + str(int(remaining)) + "s"
			warn_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
		elif distance > tac_gear_data[current_tac_gear].range * 0.73:
			warn_label.text = "⚠️ 接近最大操控范围！"
			warn_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
		else:
			warn_label.text = ""

func _process_tac_device_hud(delta):
	# 每帧更新战术设备 HUD Update tactical device HUD every frame
	if not is_controlling_tac_device or not tac_hud or not is_instance_valid(tac_hud):
		return
	
	if active_tac_device and is_instance_valid(active_tac_device):
		# 更新速度 Update speed
		var speed_label = tac_hud.get_node_or_null("SpeedLabel")
		if speed_label and active_tac_device is CharacterBody3D:
			var spd = active_tac_device.velocity.length()
			speed_label.text = "速度: " + str(snapped(spd, 0.1)) + " m/s"
		
		# 更新距离（非信号触发时） Update distance for non-signal cases
		if "distance_to_owner" in active_tac_device:
			var dist = active_tac_device.distance_to_owner
			var max_range = tac_gear_data[current_tac_gear].range if tac_gear_data.has(current_tac_gear) else 30.0
			var is_crit = dist > max_range
			_update_tac_hud_distance(dist, is_crit)
			
			if not is_crit:
				tac_device_distance_timer = 0.0  # 回到范围内重置倒计时

# ==========================================
# 战术测试地图选择界面 Tactical Map Selector Menu
# ==========================================

func open_map_selector_ui():
	var existing = get_tree().current_scene.get_node_or_null("MapSelectorUI")
	if existing:
		existing.queue_free()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
		
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var ui = Control.new()
	ui.name = "MapSelectorUI"
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().current_scene.add_child(ui)
	
	var panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -230
	panel.offset_top = -180
	panel.offset_right = 230
	panel.offset_bottom = 180
	
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.12, 0.95)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.2, 0.9, 1.0, 0.8)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	panel.add_theme_stylebox_override("panel", sb)
	ui.add_child(panel)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)
	
	var lbl = Label.new()
	lbl.text = "🗺️ 战术测试地图选择"
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.2, 0.95, 1.0))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(lbl)
	
	var maps = [
		{"name": "🚀 太空舱管道迷宫室内场 (Space Station Pipe Maze)", "scene": "res://main/space_station_map.tscn"},
		{"name": "🌐 赛博黑客矩阵深渊试炼场 (Matrix Abyss Void Arena)", "scene": "res://main/matrix_abyss_map.tscn"},
		{"name": "🏙️ 默认主靶场地图 (Main Test Site)", "scene": "res://main/main.tscn"},
		{"name": "🏎️ 晴空山地高速赛道 (Mountain Highway Circuit)", "scene": "res://main/mountain_racing_map.tscn"},
		{"name": "🌆 郊区废土跑酷关卡 (Suburban Parkour Map)", "scene": "res://main/suburban_parkour_map.tscn"},
		{"name": "🏗️ 战术障碍跑酷测试场 (Test Parkour Map)", "scene": "res://main/test_parkour_map.tscn"}
	]
	
	for m in maps:
		var btn = Button.new()
		btn.text = m.name
		btn.custom_minimum_size = Vector2(0, 42)
		var sc_path = m.scene
		btn.pressed.connect(func():
			if is_driving_vehicle:
				_unboard_vehicle()
			ui.queue_free()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_tree().change_scene_to_file(sc_path)
		)
		vbox.add_child(btn)

func open_squad_command_ui():
	var main_sc = get_tree().current_scene
	if not main_sc:
		return
	var ui_canvas = main_sc.get_node_or_null("UI")
	if ui_canvas:
		var squad_ui = ui_canvas.get_node_or_null("SquadCommandUI")
		if not squad_ui:
			var SquadScript = load("res://ui/squad_command_ui.gd")
			if SquadScript:
				squad_ui = CanvasLayer.new()
				squad_ui.name = "SquadCommandUI"
				squad_ui.set_script(SquadScript)
				ui_canvas.add_child(squad_ui)
		if squad_ui and squad_ui.has_method("show_menu"):
			squad_ui.show_menu()

func _toggle_sniper_scope_ui(show_scope: bool):
	var main_sc = get_tree().current_scene
	if not main_sc:
		return
	var ui_canvas = main_sc.get_node_or_null("UI")
	if ui_canvas:
		var scope_node = ui_canvas.get_node_or_null("SniperScope")
		if scope_node:
			scope_node.visible = show_scope

func _process_first_person_ads(delta: float):
	if not camera or not is_instance_valid(camera):
		return
		
	var is_aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var active_w = weapon_slots[current_slot]
	
	# 判定当前武器是否支持机瞄 ADS（仅枪械类支持）
	var is_gun = active_w in [Weapon.RIFLE, Weapon.PISTOL, Weapon.SNIPER, Weapon.SHOTGUN]
	var is_melee = active_w in [Weapon.KNIFE, Weapon.GREATSWORD, Weapon.GAUNTLET]
	var is_throwable_slot = (current_slot == 3)
	var is_tac_slot = (current_slot == 4)
	
	# 手雷类右键：显示投掷轨道预览弧线（不触发机瞄）
	if is_throwable_slot:
		_toggle_sniper_scope_ui(false)
		if is_first_person and fp_weapon_instance and is_instance_valid(fp_weapon_instance):
			fp_weapon_instance.position = fp_weapon_instance.position.lerp(Vector3(0.18, -0.16, -0.35), delta * 18.0)
		if is_aiming:
			_draw_throwable_trajectory_arc()
		else:
			_clear_throwable_trajectory_arc()
		camera.fov = lerpf(camera.fov, 75.0, delta * 16.0)
		return
		
	# 近战 / 战术装备：不触发任何机瞄，FOV 保持默认
	if is_melee or is_tac_slot or not is_gun:
		_toggle_sniper_scope_ui(false)
		if is_first_person and fp_weapon_instance and is_instance_valid(fp_weapon_instance):
			fp_weapon_instance.position = fp_weapon_instance.position.lerp(Vector3(0.20, -0.18, -0.38), delta * 18.0)
		camera.fov = lerpf(camera.fov, 75.0, delta * 16.0)
		return
	
	# 枪械类：第一人称右键 ADS 机瞄平滑居中
	if is_first_person and fp_weapon_instance and is_instance_valid(fp_weapon_instance):
		fp_weapon_instance.visible = true
		
		var target_fp_pos = Vector3(0.20, -0.18, -0.38)
		var target_fov = 75.0
		
		if is_aiming:
			target_fp_pos = Vector3(0.0, -0.128, -0.26)
			match active_w:
				Weapon.SNIPER:
					target_fov = 12.0
				Weapon.RIFLE:
					target_fov = 48.0
				Weapon.PISTOL:
					target_fov = 55.0
				Weapon.SHOTGUN:
					target_fov = 52.0
			
			if active_w == Weapon.SNIPER:
				var dist_to_center = fp_weapon_instance.position.distance_to(target_fp_pos)
				if dist_to_center < 0.05:
					_toggle_sniper_scope_ui(true)
				else:
					_toggle_sniper_scope_ui(false)
			else:
				_toggle_sniper_scope_ui(false)
		else:
			_toggle_sniper_scope_ui(false)
			
		fp_weapon_instance.position = fp_weapon_instance.position.lerp(target_fp_pos, delta * 18.0)
		camera.fov = lerpf(camera.fov, target_fov, delta * 16.0)
	elif not is_first_person:
		_toggle_sniper_scope_ui(is_aiming and active_w == Weapon.SNIPER)
		camera.fov = lerpf(camera.fov, 75.0, delta * 16.0)

# ==========================================
# 手雷投掷轨道弧线预览 Throwable Trajectory Arc Preview
# ==========================================
var _trajectory_arc_nodes: Array = []

func _draw_throwable_trajectory_arc():
	_clear_throwable_trajectory_arc()
	
	var cam = camera if camera else get_viewport().get_camera_3d()
	if not cam:
		return
	var start = cam.global_position + cam.global_transform.basis * Vector3(0.0, -0.1, -0.5)
	var forward = -cam.global_transform.basis.z
	var throw_speed = 16.0
	var vel = forward * throw_speed + Vector3.UP * 4.0
	var grav = 9.8
	var steps = 30
	var dt = 0.05
	
	for i in range(steps):
		var t = i * dt
		var pos = start + vel * t + Vector3(0, -0.5 * grav * t * t, 0)
		
		var dot = MeshInstance3D.new()
		var sph = SphereMesh.new()
		sph.radius = 0.04
		sph.height = 0.08
		dot.mesh = sph
		var mat = StandardMaterial3D.new()
		mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.5, 0.15, 0.8 - float(i) / float(steps) * 0.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dot.material_override = mat
		get_tree().current_scene.add_child(dot)
		dot.global_position = pos
		_trajectory_arc_nodes.append(dot)

func _clear_throwable_trajectory_arc():
	for n in _trajectory_arc_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_trajectory_arc_nodes.clear()

func _enable_default_toon_shader():
	var main_sc = get_tree().current_scene
	if not main_sc:
		return
		
	var toon_shader = load("res://shader/toon.gdshader")
	var edge_shader = load("res://shader/edge_outline.gdshader")
	if toon_shader:
		var all_nodes = _get_all_children_recursive(main_sc)
		for n in all_nodes:
			if n is MeshInstance3D and n.mesh:
				var existing_mat = n.get_surface_override_material(0)
				if not existing_mat:
					existing_mat = n.mesh.surface_get_material(0) if n.mesh.get_surface_count() > 0 else null
				if existing_mat and existing_mat is StandardMaterial3D:
					var old_mat: StandardMaterial3D = existing_mat
					var new_mat = ShaderMaterial.new()
					new_mat.shader = toon_shader
					new_mat.set_shader_parameter("base_tex", old_mat.albedo_texture)
					new_mat.set_shader_parameter("albedo_tint", Color(old_mat.albedo_color.r, old_mat.albedo_color.g, old_mat.albedo_color.b, 1.0))
					n.material_override = new_mat

func _get_all_children_recursive(in_node: Node, children_acc = []):
	children_acc.push_back(in_node)
	for child in in_node.get_children():
		children_acc = _get_all_children_recursive(child, children_acc)
	return children_acc

func _is_dev_console_open() -> bool:
	var main_sc = get_tree().current_scene
	if main_sc:
		var console = main_sc.find_child("DevConsoleUI", true, false)
		if console and console.visible and console.get("is_console_open"):
			return true
	return false

# ==========================================
# 超声波扫描脉冲系统 Sonar Pulse Scan System (Z Key)
# ==========================================

func activate_sonar_pulse():
	if sonar_cooldown > 0.0:
		show_status_indicator("⚡ 超声波扫描冷却中... %.1fs" % sonar_cooldown, Color(0.5, 0.5, 0.5))
		return
	
	sonar_cooldown = SONAR_COOLDOWN_TIME
	sonar_pulse_active = true
	sonar_pulse_radius = 0.0
	
	# Create expanding pulse sphere visual
	if sonar_pulse_mesh and is_instance_valid(sonar_pulse_mesh):
		sonar_pulse_mesh.queue_free()
	sonar_pulse_mesh = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	sonar_pulse_mesh.mesh = sphere
	sonar_pulse_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pulse_mat = StandardMaterial3D.new()
	pulse_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pulse_mat.albedo_color = Color(0.0, 0.8, 1.0, 0.12)
	pulse_mat.emission_enabled = true
	pulse_mat.emission = Color(0.0, 0.9, 1.0)
	pulse_mat.emission_energy_multiplier = 2.5
	pulse_mat.no_depth_test = true
	pulse_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pulse_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	sonar_pulse_mesh.material_override = pulse_mat
	sonar_pulse_mesh.position = Vector3.ZERO
	add_child(sonar_pulse_mesh)
	
	play_sound("impactGlass_heavy_003", 0.8, 2.0, 5.0)
	show_status_indicator("⚡ 超声波脉冲扫描发射！", Color(0.0, 0.9, 1.0))
	
	# Cyan screen flash effect
	var flash = ColorRect.new()
	flash.color = Color(0.0, 0.7, 1.0, 0.2)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var main_sc = get_tree().current_scene
	if main_sc:
		var ui = main_sc.get_node_or_null("UI")
		if ui:
			ui.add_child(flash)
			var tw = create_tween()
			tw.tween_property(flash, "color:a", 0.0, 0.4)
			tw.tween_callback(flash.queue_free)

func _process_sonar_pulse(delta: float):
	# Cooldown tick
	if sonar_cooldown > 0.0:
		sonar_cooldown -= delta
		if sonar_cooldown < 0.0:
			sonar_cooldown = 0.0
	
	# Expanding pulse wave
	if sonar_pulse_active:
		sonar_pulse_radius += delta * 45.0  # expand speed m/s
		if sonar_pulse_mesh and is_instance_valid(sonar_pulse_mesh):
			sonar_pulse_mesh.scale = Vector3.ONE * sonar_pulse_radius
			var mat = sonar_pulse_mesh.material_override
			if mat:
				var alpha = lerp(0.12, 0.0, sonar_pulse_radius / SONAR_RANGE)
				mat.albedo_color.a = alpha
		
		# Detect enemies within expanding radius
		var enemies = get_tree().get_nodes_in_group("Enemy")
		for enemy in enemies:
			if not is_instance_valid(enemy):
				continue
			var dist = global_position.distance_to(enemy.global_position)
			if dist <= sonar_pulse_radius and enemy not in sonar_revealed_enemies:
				sonar_revealed_enemies.append(enemy)
				_apply_sonar_outline(enemy)
				play_sound("impactGlass_light_000", 1.2, 1.8, 2.0)
		
		if sonar_pulse_radius >= SONAR_RANGE:
			sonar_pulse_active = false
			if sonar_pulse_mesh and is_instance_valid(sonar_pulse_mesh):
				sonar_pulse_mesh.queue_free()
				sonar_pulse_mesh = null
			
			# Schedule removal of outlines after reveal duration
			if sonar_revealed_enemies.size() > 0:
				var timer = get_tree().create_timer(SONAR_REVEAL_DURATION)
				timer.timeout.connect(_clear_sonar_outlines)
				show_status_indicator("⚡ 扫描到 %d 个敌人！轮廓显示 %.0fs" % [sonar_revealed_enemies.size(), SONAR_REVEAL_DURATION], Color(0.0, 1.0, 0.8))

func _apply_sonar_outline(enemy: Node3D):
	# Find all MeshInstance3D children and add glowing outline overlay
	var meshes = _find_mesh_instances_recursive(enemy)
	for mi in meshes:
		if mi.has_meta("sonar_outline"):
			continue  # already has outline
		var outline_mat = StandardMaterial3D.new()
		outline_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		outline_mat.albedo_color = Color(0.0, 1.0, 0.8, 0.45)
		outline_mat.emission_enabled = true
		outline_mat.emission = Color(0.0, 1.0, 0.85)
		outline_mat.emission_energy_multiplier = 5.0
		outline_mat.no_depth_test = true
		outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		outline_mat.grow = true
		outline_mat.grow_amount = 0.06
		
		# Store original material and apply outline as next_pass
		var existing = mi.material_override if mi.material_override else (mi.mesh.surface_get_material(0) if mi.mesh and mi.mesh.get_surface_count() > 0 else null)
		mi.set_meta("sonar_outline", true)
		mi.set_meta("sonar_original_mat", mi.material_override)
		if existing:
			var mat_copy = existing.duplicate()
			mat_copy.next_pass = outline_mat
			mi.material_override = mat_copy
		else:
			mi.material_override = outline_mat

func _clear_sonar_outlines():
	for enemy in sonar_revealed_enemies:
		if not is_instance_valid(enemy):
			continue
		var meshes = _find_mesh_instances_recursive(enemy)
		for mi in meshes:
			if mi.has_meta("sonar_outline"):
				var original = mi.get_meta("sonar_original_mat")
				mi.material_override = original
				mi.remove_meta("sonar_outline")
				mi.remove_meta("sonar_original_mat")
	sonar_revealed_enemies.clear()

func _find_mesh_instances_recursive(node: Node) -> Array:
	var result = []
	if node is MeshInstance3D:
		result.append(node)
	for child in node.get_children():
		result.append_array(_find_mesh_instances_recursive(child))
	return result
