extends Control

var rpg_manager: Node = null
var is_open: bool = false

var main_panel: PanelContainer
var level_label: Label
var xp_bar: ProgressBar
var stat_points_label: Label

var str_val_label: Label
var agi_val_label: Label
var tec_val_label: Label
var vit_val_label: Label

var derived_stats_label: Label
var item_container: VBoxContainer
var quest_container: VBoxContainer

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	_build_ui_layout()

func setup_rpg(mgr: Node):
	rpg_manager = mgr
	if rpg_manager:
		rpg_manager.stats_changed.connect(refresh_ui)
		rpg_manager.inventory_changed.connect(refresh_ui)
		rpg_manager.xp_changed.connect(func(_c, _n): refresh_ui())
		rpg_manager.level_up.connect(func(_l, _p): refresh_ui())
		rpg_manager.quest_updated.connect(func(_q): refresh_ui())
	refresh_ui()

func toggle():
	is_open = !is_open
	visible = is_open
	if is_open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		refresh_ui()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event):
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_I or event.keycode == KEY_B:
			toggle()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and is_open:
			toggle()
			get_viewport().set_input_as_handled()

func refresh_ui():
	if not rpg_manager or not visible:
		return
		
	level_label.text = "LEVEL %d" % rpg_manager.player_level
	xp_bar.max_value = rpg_manager.xp_to_next_level
	xp_bar.value = rpg_manager.current_xp
	
	stat_points_label.text = "可用属性点: %d" % rpg_manager.stat_points
	if rpg_manager.stat_points > 0:
		stat_points_label.modulate = Color(1.0, 0.85, 0.2)
	else:
		stat_points_label.modulate = Color(0.7, 0.7, 0.7)
		
	str_val_label.text = str(rpg_manager.str_stat)
	agi_val_label.text = str(rpg_manager.agi_stat)
	tec_val_label.text = str(rpg_manager.tec_stat)
	vit_val_label.text = str(rpg_manager.vit_stat)
	
	# Derived Stats Text
	var dmg_pct = (rpg_manager.get_damage_multiplier() - 1.0) * 100.0
	var crit_pct = rpg_manager.get_crit_chance() * 100.0
	var spd_pct = (rpg_manager.get_speed_multiplier() - 1.0) * 100.0
	var hp_add = rpg_manager.get_max_hp_bonus()
	
	derived_stats_label.text = "⚔ 伤害加成: +%.1f%%\n🎯 暴击概率: %.1f%%\n⚡ 移动速度: +%.1f%%\n❤️ 生命值上限: +%d" % [dmg_pct, crit_pct, spd_pct, hp_add]
	
	# Refresh Inventory Items
	for child in item_container.get_children():
		child.queue_free()
		
	if rpg_manager.inventory.is_empty():
		var empty_lbl = Label.new()
		empty_lbl.text = "（背包空空如也）"
		empty_lbl.modulate = Color(0.6, 0.6, 0.6)
		item_container.add_child(empty_lbl)
	else:
		for i in range(rpg_manager.inventory.size()):
			var item = rpg_manager.inventory[i]
			var row = HBoxContainer.new()
			
			var icon_lbl = Label.new()
			icon_lbl.text = item["icon"]
			icon_lbl.custom_minimum_size.x = 30
			row.add_child(icon_lbl)
			
			var info_lbl = Label.new()
			info_lbl.text = "%s x%d\n%s" % [item["name"], item["count"], item["desc"]]
			info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info_lbl)
			
			var use_btn = Button.new()
			use_btn.text = "使用"
			var idx = i
			use_btn.pressed.connect(func():
				var player = get_tree().current_scene.get_node_or_null("Player")
				if rpg_manager.use_item(idx, player):
					refresh_ui()
			)
			row.add_child(use_btn)
			item_container.add_child(row)
			
	# Refresh Quests from QuestManager or RPGManager
	for child in quest_container.get_children():
		child.queue_free()
		
	var q_mgr = get_node_or_null("/root/QuestManager")
	if q_mgr and q_mgr.active_quests.size() > 0:
		for q_id in q_mgr.active_quests:
			var q = q_mgr.active_quests[q_id]
			var q_box = VBoxContainer.new()
			
			var title_lbl = Label.new()
			title_lbl.text = q["title"]
			title_lbl.modulate = Color(1.0, 0.85, 0.3)
			q_box.add_child(title_lbl)
			
			var desc_lbl = Label.new()
			desc_lbl.text = q["desc"] + "\n发布人: " + q["giver"] + "\n预计奖励: +%d 盖子, +%d XP" % [q["reward_caps"], q["reward_xp"]]
			desc_lbl.modulate = Color(0.85, 0.85, 0.85)
			q_box.add_child(desc_lbl)
			
			quest_container.add_child(q_box)
	else:
		for q_id in rpg_manager.active_quests:
			var q = rpg_manager.active_quests[q_id]
			var q_box = VBoxContainer.new()
			
			var title_lbl = Label.new()
			if q["completed"]:
				title_lbl.text = "✅ " + q["title"] + " (已完成)"
				title_lbl.modulate = Color(0.3, 1.0, 0.4)
			else:
				title_lbl.text = "📜 " + q["title"] + " (%d/%d)" % [q["current_count"], q["target_count"]]
				title_lbl.modulate = Color(1.0, 0.85, 0.3)
			q_box.add_child(title_lbl)
			
			var desc_lbl = Label.new()
			desc_lbl.text = q["desc"] + "\n奖励: +%d XP, +%d 金币" % [q["reward_xp"], q["reward_gold"]]
			desc_lbl.modulate = Color(0.8, 0.8, 0.8)
			q_box.add_child(desc_lbl)
			
			quest_container.add_child(q_box)

func _build_ui_layout():
	anchors_preset = Control.PRESET_FULL_RECT
	anchor_right = 1.0
	anchor_bottom = 1.0
	
	# Background Dim Overlay
	var bg = ColorRect.new()
	bg.color = Color(0, 0, 0, 0.75)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)
	
	# Central Panel
	main_panel = PanelContainer.new()
	main_panel.custom_minimum_size = Vector2(900, 560)
	main_panel.anchors_preset = Control.PRESET_CENTER
	main_panel.anchor_left = 0.5
	main_panel.anchor_top = 0.5
	main_panel.anchor_right = 0.5
	main_panel.anchor_bottom = 0.5
	main_panel.offset_left = -450
	main_panel.offset_top = -280
	main_panel.offset_right = 450
	main_panel.offset_bottom = 280
	
	var panel_sb = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.04, 0.06, 0.09, 0.96)
	panel_sb.border_width_left = 2
	panel_sb.border_width_top = 2
	panel_sb.border_width_right = 2
	panel_sb.border_width_bottom = 2
	panel_sb.border_color = Color(0.2, 0.85, 1.0, 0.8)
	panel_sb.corner_radius_top_left = 8
	panel_sb.corner_radius_top_right = 8
	panel_sb.corner_radius_bottom_left = 8
	panel_sb.corner_radius_bottom_right = 8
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
	
	# Header
	var header_hbox = HBoxContainer.new()
	root_vbox.add_child(header_hbox)
	
	var header_title = Label.new()
	header_title.text = "❖ 废土战术 Terminal & RPG 背包系统"
	header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_title.modulate = Color(0.2, 0.85, 1.0)
	header_hbox.add_child(header_title)
	
	var close_btn = Button.new()
	close_btn.text = " ✕ 关闭 (ESC) "
	close_btn.pressed.connect(toggle)
	header_hbox.add_child(close_btn)
	
	root_vbox.add_child(HSeparator.new())
	
	# Main 3 Column Layout
	var cols = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 20)
	root_vbox.add_child(cols)
	
	# Column 1: Character RPG Stats
	var col1 = VBoxContainer.new()
	col1.custom_minimum_size.x = 260
	cols.add_child(col1)
	
	level_label = Label.new()
	level_label.text = "LEVEL 1"
	level_label.modulate = Color(1.0, 0.8, 0.2)
	col1.add_child(level_label)
	
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size.y = 16
	col1.add_child(xp_bar)
	
	stat_points_label = Label.new()
	stat_points_label.text = "可用属性点: 5"
	col1.add_child(stat_points_label)
	
	col1.add_child(HSeparator.new())
	
	# Stat rows
	var stats_grid = GridContainer.new()
	stats_grid.columns = 3
	col1.add_child(stats_grid)
	
	str_val_label = Label.new()
	_add_stat_row(stats_grid, "力量 (STR)", str_val_label, "str")
	
	agi_val_label = Label.new()
	_add_stat_row(stats_grid, "敏捷 (AGI)", agi_val_label, "agi")
	
	tec_val_label = Label.new()
	_add_stat_row(stats_grid, "技巧 (TEC)", tec_val_label, "tec")
	
	vit_val_label = Label.new()
	_add_stat_row(stats_grid, "体质 (VIT)", vit_val_label, "vit")
	
	col1.add_child(HSeparator.new())
	
	derived_stats_label = Label.new()
	col1.add_child(derived_stats_label)
	
	# Column 2: Backpack Inventory Grid
	var col2 = VBoxContainer.new()
	col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(col2)
	
	var inv_title = Label.new()
	inv_title.text = "🎒 战术物资包 (INVENTORY)"
	inv_title.modulate = Color(0.3, 0.9, 0.5)
	col2.add_child(inv_title)
	
	var inv_scroll = ScrollContainer.new()
	inv_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col2.add_child(inv_scroll)
	
	item_container = VBoxContainer.new()
	item_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_scroll.add_child(item_container)
	
	# Column 3: Active Quests & Tasks
	var col3 = VBoxContainer.new()
	col3.custom_minimum_size.x = 260
	cols.add_child(col3)
	
	var q_title = Label.new()
	q_title.text = "📜 辐射废土任务 (QUESTS)"
	q_title.modulate = Color(1.0, 0.6, 0.2)
	col3.add_child(q_title)
	
	var q_scroll = ScrollContainer.new()
	q_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col3.add_child(q_scroll)
	
	quest_container = VBoxContainer.new()
	quest_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_scroll.add_child(quest_container)

func _add_stat_row(grid: GridContainer, name_str: String, val_lbl: Label, stat_key: String):
	var name_lbl = Label.new()
	name_lbl.text = name_str
	grid.add_child(name_lbl)
	
	val_lbl.text = "10"
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.custom_minimum_size.x = 40
	grid.add_child(val_lbl)
	
	var plus_btn = Button.new()
	plus_btn.text = " + "
	plus_btn.pressed.connect(func():
		if rpg_manager and rpg_manager.allocate_stat(stat_key):
			refresh_ui()
	)
	grid.add_child(plus_btn)
