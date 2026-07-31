extends Control

var start_btn: Button
var settings_btn: Button
var guide_btn: Button
var quit_btn: Button

var map_select_panel: VBoxContainer
var settings_panel: VBoxContainer
var guide_panel: VBoxContainer

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_ui()

func _load_map(scene_path: String):
	get_tree().change_scene_to_file(scene_path)

func _build_ui():
	anchors_preset = Control.PRESET_FULL_RECT
	anchor_right = 1.0
	anchor_bottom = 1.0
	
	# Dark Cyberpunk Atmosphere Background
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.035, 0.06)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)
	
	# Main Content Container
	var margin = MarginContainer.new()
	margin.anchors_preset = Control.PRESET_FULL_RECT
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_top", 50)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_bottom", 50)
	add_child(margin)
	
	var root_vbox = VBoxContainer.new()
	margin.add_child(root_vbox)
	
	# Game Logo & Title
	var title_lbl = Label.new()
	title_lbl.text = "ANTIGRAVITY: WARRIOR"
	title_lbl.modulate = Color(0.2, 0.85, 1.0)
	title_lbl.add_theme_font_size_override("font_size", 46)
	root_vbox.add_child(title_lbl)
	
	var sub_lbl = Label.new()
	sub_lbl.text = "❖ 3D 战术高机动 TPS / RPG 动作工程"
	sub_lbl.modulate = Color(1.0, 0.8, 0.2)
	sub_lbl.add_theme_font_size_override("font_size", 20)
	root_vbox.add_child(sub_lbl)
	
	root_vbox.add_child(HSeparator.new())
	
	var content_hbox = HBoxContainer.new()
	content_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_hbox.add_theme_constant_override("separation", 40)
	root_vbox.add_child(content_hbox)
	
	# Left Nav Menu Buttons
	var nav_vbox = VBoxContainer.new()
	nav_vbox.custom_minimum_size.x = 240
	nav_vbox.add_theme_constant_override("separation", 16)
	content_hbox.add_child(nav_vbox)
	
	var top_spacer = Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav_vbox.add_child(top_spacer)
	
	start_btn = Button.new()
	start_btn.text = "▶ 选择关卡开始 (Play)"
	start_btn.custom_minimum_size.y = 48
	start_btn.pressed.connect(func():
		map_select_panel.visible = true
		settings_panel.visible = false
		guide_panel.visible = false
	)
	nav_vbox.add_child(start_btn)
	
	settings_btn = Button.new()
	settings_btn.text = "⚙ 系统与画质设置 (Settings)"
	settings_btn.custom_minimum_size.y = 44
	settings_btn.pressed.connect(func():
		map_select_panel.visible = false
		settings_panel.visible = true
		guide_panel.visible = false
	)
	nav_vbox.add_child(settings_btn)
	
	guide_btn = Button.new()
	guide_btn.text = "📜 键位指南与机制 (Controls)"
	guide_btn.custom_minimum_size.y = 44
	guide_btn.pressed.connect(func():
		map_select_panel.visible = false
		settings_panel.visible = false
		guide_panel.visible = true
	)
	nav_vbox.add_child(guide_btn)
	
	quit_btn = Button.new()
	quit_btn.text = "🚪 退出游戏 (Quit)"
	quit_btn.custom_minimum_size.y = 44
	quit_btn.pressed.connect(func(): get_tree().quit())
	nav_vbox.add_child(quit_btn)
	
	var bottom_spacer = Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav_vbox.add_child(bottom_spacer)
	
	content_hbox.add_child(VSeparator.new())
	
	# Right Side Detail Panels Container
	var right_margin = MarginContainer.new()
	right_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_hbox.add_child(right_margin)
	
	# Map Select Panel
	map_select_panel = VBoxContainer.new()
	map_select_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_select_panel.add_theme_constant_override("separation", 16)
	right_margin.add_child(map_select_panel)
	
	var m_title = Label.new()
	m_title.text = "🗺 战术地图部署"
	m_title.modulate = Color(0.2, 0.85, 1.0)
	m_title.add_theme_font_size_override("font_size", 24)
	map_select_panel.add_child(m_title)
	
	var map1 = Button.new()
	map1.text = "🏢 1. 科幻基地/靶场关卡 (Space Station Arena)\n包含静态/动态目标测试靶场、武器拾取点与【废土机械师 埃里克】"
	map1.alignment = HORIZONTAL_ALIGNMENT_LEFT
	map1.custom_minimum_size.y = 60
	map1.pressed.connect(func(): _load_map("res://main/main.tscn"))
	map_select_panel.add_child(map1)
	
	var map2 = Button.new()
	map2.text = "🏙 2. 郊区波次生存关卡 (Suburban Wave Survival)\n波次刷怪生存挑战、宠物伙伴召唤、弹药箱与【黑市军火商 维克多】"
	map2.alignment = HORIZONTAL_ALIGNMENT_LEFT
	map2.custom_minimum_size.y = 60
	map2.pressed.connect(func(): _load_map("res://main/suburban_parkour_map.tscn"))
	map_select_panel.add_child(map2)
	
	var map3 = Button.new()
	map3.text = "🌆 3. 赛博朋克摩天大楼跑酷 (Cyberpunk Skyscrapers)\n高层建筑集群、墙壁挂奔与惯性跳跃、楼顶奖励与【游骑兵队长 蕾娜】"
	map3.alignment = HORIZONTAL_ALIGNMENT_LEFT
	map3.custom_minimum_size.y = 60
	map3.pressed.connect(func(): _load_map("res://main/test_parkour_map.tscn"))
	map_select_panel.add_child(map3)
	
	# Settings Panel
	settings_panel = VBoxContainer.new()
	settings_panel.visible = false
	settings_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_panel.add_theme_constant_override("separation", 16)
	right_margin.add_child(settings_panel)
	
	var s_title = Label.new()
	s_title.text = "⚙ 系统画质与选项预设"
	s_title.modulate = Color(1.0, 0.85, 0.3)
	s_title.add_theme_font_size_override("font_size", 24)
	settings_panel.add_child(s_title)
	
	var s_desc = Label.new()
	s_desc.text = "引擎当前运行于 Godot 4 Forward Plus 3D 渲染器。\n可在游戏中按下 ESC 键随时调整渲染预设与视角灵敏度。"
	s_desc.modulate = Color(0.8, 0.8, 0.8)
	settings_panel.add_child(s_desc)
	
	# Guide Panel
	guide_panel = VBoxContainer.new()
	guide_panel.visible = false
	guide_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_panel.add_theme_constant_override("separation", 14)
	right_margin.add_child(guide_panel)
	
	var g_title = Label.new()
	g_title.text = "📜 废土战术行动按键指南"
	g_title.modulate = Color(0.3, 0.9, 0.5)
	g_title.add_theme_font_size_override("font_size", 24)
	guide_panel.add_child(g_title)
	
	var g_txt = Label.new()
	g_txt.text = "• WASD: 移动 | Shift: 疾跑 / 地面滑行 / 空中冲刺
• Space: 跳跃 / 浮空拉升
• C: 战术钩爪 (Grappling Hook) | F: 走壁惯性跳 / 敌人倒地处决 / 护盾格挡
• Double V: 双击无缝切换 FPS(第一人称) / TPS(第三人称)
• I / B: 打开战术终端（RPG 属性加点、背包物品使用、任务追踪）
• E: 靠近 NPC 触发辐射风格分支对话特写
• R: 蓄力火箭拳 / 升龙拳 (毁灭之拳套技能)
• ESC: 暂停游戏与系统菜单"
	g_txt.add_theme_font_size_override("font_size", 16)
	guide_panel.add_child(g_txt)
