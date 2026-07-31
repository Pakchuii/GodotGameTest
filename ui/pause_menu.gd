extends Control

var is_paused: bool = false

var resume_btn: Button
var settings_btn: Button
var maps_btn: Button
var quit_btn: Button

var settings_panel: VBoxContainer
var maps_panel: VBoxContainer

var sens_slider: HSlider
var sens_label: Label

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()

func toggle_pause():
	is_paused = !is_paused
	visible = is_paused
	get_tree().paused = is_paused
	
	if is_paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event):
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			# Check if inventory or dialogue UI is open first
			var ui_node = get_parent()
			if ui_node:
				var inv = ui_node.get_node_or_null("InventoryUI")
				if inv and inv.visible:
					return # Inventory handles escape
				var dial = ui_node.get_node_or_null("DialogueUI")
				if dial and dial.visible:
					return # Dialogue handles escape
					
			toggle_pause()
			get_viewport().set_input_as_handled()

func _apply_graphics_preset(preset_name: String):
	var world_env = get_tree().current_scene.get_node_or_null("WorldEnvironment")
	if not world_env or not world_env.environment:
		return
		
	var env: Environment = world_env.environment
	var player = get_tree().current_scene.get_node_or_null("Player")
	
	match preset_name:
		"ultra":
			env.sdfgi_enabled = true
			env.ssao_enabled = true
			env.ssr_enabled = true
			env.fog_enabled = true
			if player and player.has_method("show_status_indicator"):
				player.show_status_indicator("🎨 画面预设：极高 (SDFGI + SSAO + SSR 光追开启)", Color(0.2, 0.9, 1.0))
		"balanced":
			env.sdfgi_enabled = false
			env.ssao_enabled = true
			env.ssr_enabled = true
			env.fog_enabled = true
			if player and player.has_method("show_status_indicator"):
				player.show_status_indicator("🎨 画面预设：平衡 (SSAO + SSR 开启)", Color(0.3, 1.0, 0.5))
		"performance":
			env.sdfgi_enabled = false
			env.ssao_enabled = false
			env.ssr_enabled = false
			env.fog_enabled = false
			if player and player.has_method("show_status_indicator"):
				player.show_status_indicator("🎨 画面预设：高帧率流畅 (高帧率模式)", Color(1.0, 0.85, 0.2))

func _change_map(scene_path: String):
	toggle_pause()
	get_tree().change_scene_to_file(scene_path)

func _build_ui():
	anchors_preset = Control.PRESET_FULL_RECT
	anchor_right = 1.0
	anchor_bottom = 1.0
	
	# Background Dim Overlay
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.05, 0.85)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)
	
	# Main Panel Container
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 480)
	panel.anchors_preset = Control.PRESET_CENTER
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -350
	panel.offset_top = -240
	panel.offset_right = 350
	panel.offset_bottom = 240
	add_child(panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	
	var root_vbox = VBoxContainer.new()
	margin.add_child(root_vbox)
	
	# Title Header
	var title = Label.new()
	title.text = "❖ 战术终端暂停与系统设置 (SYSTEM PAUSE)"
	title.modulate = Color(0.2, 0.85, 1.0)
	root_vbox.add_child(title)
	
	root_vbox.add_child(HSeparator.new())
	
	var content_hbox = HBoxContainer.new()
	content_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_hbox.add_theme_constant_override("separation", 24)
	root_vbox.add_child(content_hbox)
	
	# Left Nav Buttons Column
	var nav_vbox = VBoxContainer.new()
	nav_vbox.custom_minimum_size.x = 200
	nav_vbox.add_theme_constant_override("separation", 12)
	content_hbox.add_child(nav_vbox)
	
	resume_btn = Button.new()
	resume_btn.text = "▶ 继续游戏 (Resume)"
	resume_btn.pressed.connect(toggle_pause)
	nav_vbox.add_child(resume_btn)
	
	settings_btn = Button.new()
	settings_btn.text = "⚙ 系统画质与控制"
	settings_btn.pressed.connect(func():
		settings_panel.visible = true
		maps_panel.visible = false
	)
	nav_vbox.add_child(settings_btn)
	
	maps_btn = Button.new()
	maps_btn.text = "🗺 切换关卡地图"
	maps_btn.pressed.connect(func():
		settings_panel.visible = false
		maps_panel.visible = true
	)
	nav_vbox.add_child(maps_btn)
	
	var p_spacer = Control.new()
	p_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav_vbox.add_child(p_spacer)
	
	quit_btn = Button.new()
	quit_btn.text = "🚪 退出游戏 (Quit)"
	quit_btn.pressed.connect(func(): get_tree().quit())
	nav_vbox.add_child(quit_btn)
	
	content_hbox.add_child(VSeparator.new())
	
	# Right Side Sub-Panels
	var right_container = MarginContainer.new()
	right_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_hbox.add_child(right_container)
	
	# Settings Sub-Panel
	settings_panel = VBoxContainer.new()
	settings_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	settings_panel.add_theme_constant_override("separation", 14)
	right_container.add_child(settings_panel)
	
	var gfx_lbl = Label.new()
	gfx_lbl.text = "🎨 Forward Plus 渲染画质预设"
	gfx_lbl.modulate = Color(1.0, 0.85, 0.3)
	settings_panel.add_child(gfx_lbl)
	
	var gfx_hbox = HBoxContainer.new()
	gfx_hbox.add_theme_constant_override("separation", 10)
	settings_panel.add_child(gfx_hbox)
	
	var btn_ultra = Button.new()
	btn_ultra.text = "极高 (Ultra)"
	btn_ultra.pressed.connect(func(): _apply_graphics_preset("ultra"))
	gfx_hbox.add_child(btn_ultra)
	
	var btn_bal = Button.new()
	btn_bal.text = "平衡 (Balanced)"
	btn_bal.pressed.connect(func(): _apply_graphics_preset("balanced"))
	gfx_hbox.add_child(btn_bal)
	
	var btn_perf = Button.new()
	btn_perf.text = "高帧率 (Performance)"
	btn_perf.pressed.connect(func(): _apply_graphics_preset("performance"))
	gfx_hbox.add_child(btn_perf)
	
	settings_panel.add_child(HSeparator.new())
	
	var ctrl_lbl = Label.new()
	ctrl_lbl.text = "🖱 视角与鼠标灵敏度"
	ctrl_lbl.modulate = Color(0.3, 0.9, 0.5)
	settings_panel.add_child(ctrl_lbl)
	
	sens_label = Label.new()
	sens_label.text = "鼠标灵敏度: 0.003"
	settings_panel.add_child(sens_label)
	
	sens_slider = HSlider.new()
	sens_slider.min_value = 0.001
	sens_slider.max_value = 0.010
	sens_slider.step = 0.0005
	sens_slider.value = 0.003
	sens_slider.value_changed.connect(func(val):
		sens_label.text = "鼠标灵敏度: %.4f" % val
		var player = get_tree().current_scene.get_node_or_null("Player") if get_tree().current_scene else null
		if not player:
			player = get_tree().get_first_node_in_group("player")
		if player:
			player.set("MOUSE_SENSITIVITY", val)
			var cam = player.get_node_or_null("CameraRig")
			if cam:
				cam.mouse_sensitivity = val
	)
	settings_panel.add_child(sens_slider)
	
	# Edge Outline Toggle Switch
	settings_panel.add_child(HSeparator.new())
	
	var outline_lbl = Label.new()
	outline_lbl.text = "✏️ 二次元美漫精细描边 (Edge Outline)"
	outline_lbl.modulate = Color(0.95, 0.5, 1.0)
	settings_panel.add_child(outline_lbl)
	
	var outline_btn = CheckButton.new()
	outline_btn.text = "开启精细黑框描边 (Anime Edge Outline)"
	outline_btn.button_pressed = false
	outline_btn.toggled.connect(func(toggled_on: bool):
		var main_sc = get_tree().current_scene
		if not main_sc:
			return
		var ui_node = main_sc.get_node_or_null("UI")
		if not ui_node:
			return
		var existing_ol = ui_node.get_node_or_null("EdgeOutlineOverlay")
		if toggled_on and not existing_ol:
			var edge_shader = load("res://shader/edge_outline.gdshader")
			if edge_shader:
				var rect = ColorRect.new()
				rect.name = "EdgeOutlineOverlay"
				rect.set_anchors_preset(Control.PRESET_FULL_RECT)
				rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var mat = ShaderMaterial.new()
				mat.shader = edge_shader
				rect.material = mat
				ui_node.add_child(rect)
				ui_node.move_child(rect, 0)
		elif not toggled_on and existing_ol:
			existing_ol.queue_free()
	)
	settings_panel.add_child(outline_btn)
	
	# Maps Selection Sub-Panel
	maps_panel = VBoxContainer.new()
	maps_panel.visible = false
	maps_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	maps_panel.add_theme_constant_override("separation", 12)
	right_container.add_child(maps_panel)
	
	var maps_title = Label.new()
	maps_title.text = "🗺 选择进入的战术关卡"
	maps_title.modulate = Color(1.0, 0.6, 0.2)
	maps_panel.add_child(maps_title)
	
	var map1_btn = Button.new()
	map1_btn.text = "1. 科幻基地/靶场关卡 (Space Station)"
	map1_btn.pressed.connect(func(): _change_map("res://main/main.tscn"))
	maps_panel.add_child(map1_btn)
	
	var map2_btn = Button.new()
	map2_btn.text = "2. 郊区波次生存关卡 (Suburban Wave Survival)"
	map2_btn.pressed.connect(func(): _change_map("res://main/suburban_parkour_map.tscn"))
	maps_panel.add_child(map2_btn)
	
	var map3_btn = Button.new()
	map3_btn.text = "3. 赛博朋克摩天大楼跑酷关卡 (Cyberpunk Skyscrapers)"
	map3_btn.pressed.connect(func(): _change_map("res://main/test_parkour_map.tscn"))
	maps_panel.add_child(map3_btn)
