extends Control

var main_panel: PanelContainer = null
var card_container: HBoxContainer = null
var rpg_mgr: Node = null
var is_active: bool = false

# Track unique mechanism cards picked during this run so they never repeat!
var picked_unique_perks: Array = []

# Rogue-lite Perk Card Pool (Mechanism Cards + Stackable Stat Cards)
var perk_pool: Array = [
	# --- 唯一·核心机制卡 (Unique Mechanism Cards - Picked once per run) ---
	{
		"id": "grapple_arc",
		"is_unique": true,
		"icon": "⚡",
		"title": "电弧脉冲钩爪",
		"rarity": "LEGENDARY 机制",
		"color": Color(0.2, 0.85, 1.0),
		"desc": "【唯一机制】战术钩爪锁敌射程 +10m，拉拽附带 45 点电弧重创，并额外解锁【拉拽强效击倒处决】能力！"
	},
	{
		"id": "explosive_crit",
		"is_unique": true,
		"icon": "💥",
		"title": "高能高爆弹药",
		"rarity": "EPIC 机制",
		"color": Color(1.0, 0.4, 0.1),
		"desc": "【唯一机制】暴击率直接 +15%！所有枪械爆头暴击时引发 3.5 米高爆冲击波！"
	},
	{
		"id": "nano_shield_overload",
		"is_unique": true,
		"icon": "🛡️",
		"title": "纳米装甲过载",
		"rarity": "RARE 机制",
		"color": Color(0.3, 0.9, 0.5),
		"desc": "【唯一机制】生命上限 +30，击杀敌人时立即自动补充 +35 点战术护盾电池！"
	},
	{
		"id": "windwalker_jets",
		"is_unique": true,
		"icon": "💨",
		"title": "风行者喷气悬停",
		"rarity": "EPIC 机制",
		"color": Color(0.85, 0.3, 1.0),
		"desc": "【唯一机制】战术冲刺速度 +30%，体力恢复 +40%，并解锁【空中二段冲刺】能力！"
	},
	{
		"id": "vampire_nanobots",
		"is_unique": true,
		"icon": "💊",
		"title": "纳米嗜血集群",
		"rarity": "RARE 机制",
		"color": Color(1.0, 0.2, 0.4),
		"desc": "【唯一机制】击中敌人伤害的 25% 转化为自愈，且医疗包恢复效果翻倍！"
	},
	{
		"id": "style_overdrive",
		"is_unique": true,
		"icon": "🔥",
		"title": "鬼泣评价超频",
		"rarity": "LEGENDARY 机制",
		"color": Color(1.0, 0.85, 0.1),
		"desc": "【唯一机制】全武器全自动射速 +35%，且枪械后坐力压枪降低 50%！"
	},

	# --- 可无限叠加·基础数值卡 (Stackable Stat Cards) ---
	{
		"id": "stat_damage",
		"is_unique": false,
		"icon": "⚔️",
		"title": "战术火力过载",
		"rarity": "COMMON 数值",
		"color": Color(0.95, 0.3, 0.3),
		"desc": "【可无限叠加】全武器与近战攻击伤害直接 +15%！"
	},
	{
		"id": "stat_health",
		"is_unique": false,
		"icon": "❤️",
		"title": "基因重构强效",
		"rarity": "COMMON 数值",
		"color": Color(0.2, 0.95, 0.4),
		"desc": "【可无限叠加】生命值上限 +25 点，并立即恢复 25 点生命值！"
	},
	{
		"id": "stat_crit",
		"is_unique": false,
		"icon": "🎯",
		"title": "高精光学瞄具",
		"rarity": "UNCOMMON 数值",
		"color": Color(1.0, 0.75, 0.1),
		"desc": "【可无限叠加】暴击率 +8%，且暴击伤害倍率 +25%！"
	},
	{
		"id": "stat_speed",
		"is_unique": false,
		"icon": "🏃",
		"title": "轻量化外骨骼",
		"rarity": "COMMON 数值",
		"color": Color(0.15, 0.75, 1.0),
		"desc": "【可无限叠加】基础移动与疾跑速度 +12%！"
	},
	{
		"id": "stat_shield",
		"is_unique": false,
		"icon": "🔋",
		"title": "高密电容阵列",
		"rarity": "UNCOMMON 数值",
		"color": Color(0.4, 0.8, 1.0),
		"desc": "【可无限叠加】拳套战术护盾电池上限 +20 点！"
	},
	{
		"id": "stat_stamina",
		"is_unique": false,
		"icon": "⚡",
		"title": "战术肾上腺素",
		"rarity": "COMMON 数值",
		"color": Color(0.9, 0.8, 0.2),
		"desc": "【可无限叠加】体力上限 +30 点，且体力恢复速度 +25%！"
	},
	{
		"id": "stat_reload",
		"is_unique": false,
		"icon": "🔄",
		"title": "快速换弹机械臂",
		"rarity": "UNCOMMON 数值",
		"color": Color(0.7, 0.4, 1.0),
		"desc": "【可无限叠加】枪械换弹速度与拉栓速度 +20%！"
	}
]

func _ready():
	visible = false
	_build_ui()
	call_deferred("_connect_rpg")

func _process(_delta):
	if is_active:
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _connect_rpg():
	rpg_mgr = get_node_or_null("/root/RpgManager")
	if rpg_mgr and rpg_mgr.has_signal("level_up"):
		rpg_mgr.level_up.connect(func(new_lvl, pts):
			pop_perk_selection(new_lvl)
		)

func pop_perk_selection(new_level: int):
	if is_active:
		return
		
	# 🛡️ 肉鸽卡牌三选一系统仅限在【废土跑酷大地图 (suburban_parkour_map.gd)】作为地图特色生效！
	var main = get_tree().current_scene
	if not main:
		return
	var is_wasteland = main.is_in_group("suburban_parkour_map") or main.get_script() == load("res://main/suburban_parkour_map.gd") or main.scene_file_path.contains("suburban")
	if not is_wasteland:
		return

	is_active = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	for child in card_container.get_children():
		child.queue_free()
		
	# Filter candidates: exclude already-picked UNIQUE mechanism perks!
	var valid_pool: Array = []
	for perk in perk_pool:
		if perk.get("is_unique", false) and picked_unique_perks.has(perk["id"]):
			continue
		valid_pool.append(perk)
		
	valid_pool.shuffle()
	var selected_perks = valid_pool.slice(0, min(3, valid_pool.size()))
	
	for perk in selected_perks:
		_create_perk_card(perk)

func _create_perk_card(perk: Dictionary):
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(240, 340)
	
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.95)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = perk["color"]
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	card.add_theme_stylebox_override("panel", sb)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	
	var icon_label = Label.new()
	icon_label.text = perk["icon"]
	icon_label.add_theme_font_size_override("font_size", 44)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(icon_label)
	
	var title_label = Label.new()
	title_label.text = perk["title"]
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.modulate = perk["color"]
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title_label)
	
	var rarity_label = Label.new()
	rarity_label.text = "✦ " + perk["rarity"]
	rarity_label.add_theme_font_size_override("font_size", 12)
	rarity_label.modulate = Color(0.75, 0.75, 0.75)
	rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(rarity_label)
	
	var desc_label = Label.new()
	desc_label.text = perk["desc"]
	desc_label.add_theme_font_size_override("font_size", 13)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(desc_label)
	
	var btn = Button.new()
	btn.text = "选择此强化"
	btn.custom_minimum_size.y = 36
	btn.pressed.connect(func():
		_apply_perk(perk)
	)
	vbox.add_child(btn)
	
	card_container.add_child(card)

func _apply_perk(perk: Dictionary):
	is_active = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	var main = get_tree().current_scene
	var player = main.find_child("Player", true, false) if main else null
	if not player:
		player = get_tree().get_first_node_in_group("player")
		
	if player:
		if perk.get("is_unique", false):
			picked_unique_perks.append(perk["id"])

		if player.has_method("show_status_indicator"):
			player.show_status_indicator("⚡ 战术卡牌强化成功：" + perk["title"], perk["color"])
		if player.has_method("play_sound"):
			player.play_sound("zap1", 1.2, 1.4, 2.0)
		
		# Register selected perk ID on player
		var active_perks = player.get("active_perk_ids") if "active_perk_ids" in player else []
		active_perks.append(perk["id"])
		player.set("active_perk_ids", active_perks)
		
		match perk["id"]:
			# --- 机制卡 ---
			"grapple_arc":
				player.set("MAX_GRAPPLE_DISTANCE", 35.0)
				player.set("grapple_arc_damage", 45.0)

			"explosive_crit":
				player.set("crit_chance_bonus", player.get("crit_chance_bonus") + 0.15 if player.get("crit_chance_bonus") != null else 0.15)
				player.set("has_explosive_crit", true)

			"nano_shield_overload":
				player.max_health += 30
				player.health += 30
				if "gauntlet_shield" in player:
					player.gauntlet_shield = minf(player.gauntlet_shield + 35.0, 100.0)

			"windwalker_jets":
				player.set("sprint_speed_mult", player.get("sprint_speed_mult") + 0.30 if player.get("sprint_speed_mult") != null else 1.30)
				player.set("stamina_regen_mult", player.get("stamina_regen_mult") + 0.40 if player.get("stamina_regen_mult") != null else 1.40)
				player.set("air_dash_max", 2)

			"vampire_nanobots":
				player.set("lifesteal_ratio", 0.25)
				player.set("medkit_healing_mult", 2.0)

			"style_overdrive":
				player.set("fire_rate_mult", 1.35)
				player.set("recoil_mult", 0.5)

			# --- 数值卡 (可无限叠加) ---
			"stat_damage":
				var cur_mult = player.get("perk_damage_mult") if player.get("perk_damage_mult") != null else 1.0
				player.set("perk_damage_mult", cur_mult + 0.15)
				if player.has_method("show_status_indicator"):
					player.show_status_indicator("⚔️ 战术火力 +15%！(当前总伤害倍率: %d%%)" % int((cur_mult + 0.15) * 100.0), perk["color"])

			"stat_health":
				player.max_health += 25
				player.health = minf(player.max_health, player.health + 25)
				if player.has_method("show_status_indicator"):
					player.show_status_indicator("❤️ 生命上限 +25！(当前最大生命: %d)" % player.max_health, perk["color"])

			"stat_crit":
				var cur_crit = player.get("crit_chance_bonus") if player.get("crit_chance_bonus") != null else 0.0
				player.set("crit_chance_bonus", cur_crit + 0.08)
				if player.has_method("show_status_indicator"):
					player.show_status_indicator("🎯 暴击率 +8%！(当前额外暴击: +%d%%)" % int((cur_crit + 0.08) * 100.0), perk["color"])

			"stat_speed":
				var cur_spd = player.get("sprint_speed_mult") if player.get("sprint_speed_mult") != null else 1.0
				player.set("sprint_speed_mult", cur_spd + 0.12)
				if player.has_method("show_status_indicator"):
					player.show_status_indicator("🏃 移动速度 +12%！(当前总速度加成: +%d%%)" % int((cur_spd - 1.0 + 0.12) * 100.0), perk["color"])

			"stat_shield":
				if "gauntlet_shield" in player:
					player.gauntlet_shield = minf(player.gauntlet_shield + 20.0, 150.0)
				if player.has_method("show_status_indicator"):
					player.show_status_indicator("🔋 护盾电池上限 +20！", perk["color"])

			"stat_stamina":
				if "max_stamina" in player:
					player.max_stamina += 30.0
					player.stamina = minf(player.max_stamina, player.stamina + 30.0)
				var cur_reg = player.get("stamina_regen_mult") if player.get("stamina_regen_mult") != null else 1.0
				player.set("stamina_regen_mult", cur_reg + 0.25)
				if player.has_method("show_status_indicator"):
					player.show_status_indicator("⚡ 体力上限 +30 & 恢复速度 +25%！", perk["color"])

			"stat_reload":
				var cur_rel = player.get("reload_speed_mult") if player.get("reload_speed_mult") != null else 1.0
				player.set("reload_speed_mult", cur_rel + 0.20)
				if player.has_method("show_status_indicator"):
					player.show_status_indicator("🔄 换弹速度 +20%！", perk["color"])

func _build_ui():
	anchors_preset = Control.PRESET_FULL_RECT
	anchor_right = 1.0
	anchor_bottom = 1.0
	
	var bg = ColorRect.new()
	bg.color = Color(0, 0, 0, 0.8)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)
	
	main_panel = PanelContainer.new()
	main_panel.custom_minimum_size = Vector2(840, 460)
	main_panel.set_anchors_preset(Control.PRESET_CENTER)
	main_panel.anchor_left = 0.5
	main_panel.anchor_top = 0.5
	main_panel.anchor_right = 0.5
	main_panel.anchor_bottom = 0.5
	main_panel.offset_left = -420
	main_panel.offset_top = -230
	main_panel.offset_right = 420
	main_panel.offset_bottom = 230
	
	var panel_sb = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.03, 0.05, 0.08, 0.96)
	panel_sb.border_width_left = 2
	panel_sb.border_width_top = 2
	panel_sb.border_width_right = 2
	panel_sb.border_width_bottom = 2
	panel_sb.border_color = Color(1.0, 0.85, 0.2, 0.9)
	panel_sb.corner_radius_top_left = 10
	panel_sb.corner_radius_top_right = 10
	panel_sb.corner_radius_bottom_left = 10
	panel_sb.corner_radius_bottom_right = 10
	main_panel.add_theme_stylebox_override("panel", panel_sb)
	add_child(main_panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	main_panel.add_child(margin)
	
	var root_vbox = VBoxContainer.new()
	margin.add_child(root_vbox)
	
	var title = Label.new()
	title.text = "⚡ LEVEL UP! 废土 Rogue-lite 战术卡牌强化 3 选 1"
	title.add_theme_font_size_override("font_size", 22)
	title.modulate = Color(1.0, 0.85, 0.2)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vbox.add_child(title)
	
	var desc = Label.new()
	desc.text = "在下方随机生成的战术卡牌中选择一项：【唯一机制卡】解锁新战术能力，【基础数值卡】可无限叠加提升面板！"
	desc.add_theme_font_size_override("font_size", 13)
	desc.modulate = Color(0.7, 0.7, 0.7)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vbox.add_child(desc)
	
	card_container = HBoxContainer.new()
	card_container.add_theme_constant_override("separation", 20)
	card_container.alignment = BoxContainer.ALIGNMENT_CENTER
	card_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(card_container)
