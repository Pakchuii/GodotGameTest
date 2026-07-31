# ==========================================
# 开发者控制台系统 DevConsoleUI (~ 键唤出)
# ==========================================
# 支持输入各类调试命令 (spawn, set, god, help, clear) 并流式记录游戏内所有战斗/状态 Logs
extends CanvasLayer

var console_panel: PanelContainer = null
var log_output: RichTextLabel = null
var input_line: LineEdit = null
var is_console_open: bool = false

# Player God Mode Flag
var is_god_mode: bool = false

func _ready() -> void:
	layer = 120  # 放在所有 UI 最上层
	_build_console_ui()
	visible = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_QUOTELEFT or event.unicode == 126 or event.unicode == 96:
			toggle_console()
			get_viewport().set_input_as_handled()
		elif is_console_open and event.keycode == KEY_ESCAPE:
			toggle_console()
			get_viewport().set_input_as_handled()

func toggle_console() -> void:
	is_console_open = !is_console_open
	visible = is_console_open
	
	if is_console_open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if input_line:
			input_line.text = ""
			input_line.grab_focus()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if input_line:
			input_line.text = ""
			input_line.release_focus()

func _build_console_ui() -> void:
	console_panel = PanelContainer.new()
	console_panel.set_anchors_preset(Control.PRESET_CENTER)
	console_panel.anchor_left = 0.08
	console_panel.anchor_top = 0.1
	console_panel.anchor_right = 0.92
	console_panel.anchor_bottom = 0.88
	console_panel.offset_left = 0
	console_panel.offset_top = 0
	console_panel.offset_right = 0
	console_panel.offset_bottom = 0
	console_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	console_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.07, 0.98)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.2, 0.95, 1.0, 1.0)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	console_panel.add_theme_stylebox_override("panel", sb)
	add_child(console_panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	console_panel.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	
	# Header Title
	var header_hbox = HBoxContainer.new()
	var title = Label.new()
	title.text = "💻 TACTICAL DEV CONSOLE (按 [~] 键 / [ESC] / 右侧按钮关闭)"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.2, 0.95, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hbox.add_child(title)
	
	var btn_clear = Button.new()
	btn_clear.text = " 🗑️ 清屏 Clear "
	btn_clear.custom_minimum_size = Vector2(100, 32)
	btn_clear.pressed.connect(func(): clear_logs())
	header_hbox.add_child(btn_clear)
	
	var btn_close = Button.new()
	btn_close.text = " ✖ 关闭 Close "
	btn_close.custom_minimum_size = Vector2(110, 32)
	btn_close.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	btn_close.pressed.connect(func(): toggle_console())
	header_hbox.add_child(btn_close)
	
	vbox.add_child(header_hbox)
	
	# Log Output Box
	log_output = RichTextLabel.new()
	log_output.bbcode_enabled = true
	log_output.scroll_following = true
	log_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_output.add_theme_font_size_override("normal_font_size", 15)
	log_output.add_theme_color_override("default_color", Color(0.92, 0.96, 1.0))
	
	var log_panel = PanelContainer.new()
	var log_sb = StyleBoxFlat.new()
	log_sb.bg_color = Color(0.01, 0.02, 0.04, 0.98)
	log_sb.border_width_left = 1
	log_sb.border_width_top = 1
	log_sb.border_width_right = 1
	log_sb.border_width_bottom = 1
	log_sb.border_color = Color(0.15, 0.35, 0.45, 0.8)
	log_sb.corner_radius_top_left = 6
	log_sb.corner_radius_top_right = 6
	log_sb.corner_radius_bottom_left = 6
	log_sb.corner_radius_bottom_right = 6
	log_panel.add_theme_stylebox_override("panel", log_sb)
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.add_child(log_output)
	vbox.add_child(log_panel)
	
	# Command Input Bar
	var input_hbox = HBoxContainer.new()
	input_hbox.add_theme_constant_override("separation", 10)
	
	var prompt_lbl = Label.new()
	prompt_lbl.text = "CMD >"
	prompt_lbl.add_theme_font_size_override("font_size", 16)
	prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	input_hbox.add_child(prompt_lbl)
	
	input_line = LineEdit.new()
	input_line.placeholder_text = "在此输入调试代码 (如 spawn enemy / toon / god / help)..."
	input_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_line.custom_minimum_size = Vector2(0, 38)
	input_line.add_theme_font_size_override("font_size", 16)
	input_line.text_submitted.connect(func(text):
		_on_command_submitted(text)
	)
	input_hbox.add_child(input_line)
	
	var btn_send = Button.new()
	btn_send.text = " ⚡ 执行 Run "
	btn_send.custom_minimum_size = Vector2(100, 38)
	btn_send.pressed.connect(func():
		_on_command_submitted(input_line.text)
	)
	input_hbox.add_child(btn_send)
	vbox.add_child(input_hbox)
	
	# Welcome Messages
	add_log("[color=#33f0ff][SYSTEM] 开发者控制台已启动！按 [~] 键随时切换。输入 [color=#ffdd33]help[/color] 查看指令列表。[/color]")

func add_log(text: String, text_color: Color = Color(0.9, 0.95, 1.0)) -> void:
	if log_output:
		var time_str = Time.get_time_string_from_system()
		var color_hex = text_color.to_html(false)
		log_output.append_text("[color=#00e5ff][" + time_str + "][/color] [color=#" + color_hex + "]" + text + "[/color]\n")

func clear_logs() -> void:
	if log_output:
		log_output.clear()
		add_log("[color=#33f0ff][SYSTEM] 日志已清空。[/color]")

func _on_command_submitted(cmd: String) -> void:
	cmd = cmd.strip_edges()
	if cmd.is_empty():
		return
		
	input_line.text = ""
	add_log("[color=#ffdd33]CMD > " + cmd + "[/color]")
	_execute_command(cmd)

func _execute_command(cmd_text: String) -> void:
	var args = cmd_text.to_lower().split(" ", false)
	if args.size() == 0:
		return
		
	var main_cmd = args[0]
	var main = get_tree().current_scene
	var player = get_tree().get_first_node_in_group("player") if get_tree() else null
	if not player and main:
		player = main.find_child("Player", true, false)
		
	match main_cmd:
		"help":
			add_log("=== 💡 开发者控制台指令帮助 ===", Color(0.2, 0.95, 1.0))
			add_log("• spawn car / vehicle - 在玩家身旁刷出战术越野战车", Color(0.9, 0.9, 0.9))
			add_log("• spawn enemy [static|melee|ranged|sniper] - 刷出指定类型敌人", Color(0.9, 0.9, 0.9))
			add_log("• spawn weapon [rifle|sniper|shotgun|sword|gauntlet] - 刷出武器掉落物", Color(0.9, 0.9, 0.9))
			add_log("• set hp [数值] - 修改玩家最大生命值与当前血量", Color(0.9, 0.9, 0.9))
			add_log("• set speed [数值] - 修改玩家基础移动速度", Color(0.9, 0.9, 0.9))
			add_log("• god - 切换玩家无敌模式 (God Mode)", Color(0.9, 0.9, 0.9))
			add_log("• toon - 一键全场景二次元卡通渲染 | toon off 关闭", Color(0.9, 0.9, 0.9))
			add_log("• clear - 清空控制台日志", Color(0.9, 0.9, 0.9))
			
		"clear":
			clear_logs()
			
		"god":
			is_god_mode = !is_god_mode
			if player:
				player.set("is_god_mode", is_god_mode)
			add_log("🛡️ 无敌模式 (God Mode): " + ("开启 ON" if is_god_mode else "关闭 OFF"), Color(1.0, 0.85, 0.2))

		"map":
			if args.size() < 2:
				add_log("❌ 指令错误！用法: map [station|main|racing|suburban|parkour]", Color(1.0, 0.3, 0.3))
				return
			var m_name = args[1].to_lower()
			var target_scene = ""
			if m_name in ["station", "space"]:
				target_scene = "res://main/space_station_map.tscn"
			elif m_name in ["matrix", "void", "abyss"]:
				target_scene = "res://main/matrix_abyss_map.tscn"
			elif m_name in ["main", "site"]:
				target_scene = "res://main/main.tscn"
			elif m_name in ["racing", "highway"]:
				target_scene = "res://main/mountain_racing_map.tscn"
			elif m_name in ["suburban", "city"]:
				target_scene = "res://main/suburban_parkour_map.tscn"
			elif m_name in ["parkour", "test"]:
				target_scene = "res://main/test_parkour_map.tscn"
			
			if target_scene != "":
				toggle_console()
				get_tree().change_scene_to_file(target_scene)
			else:
				add_log("❌ 未知地图: " + m_name, Color(1.0, 0.3, 0.3))
			
		"spawn":
			if args.size() < 2:
				add_log("❌ 指令错误！用法: spawn [car|enemy|weapon]", Color(1.0, 0.3, 0.3))
				return
			var target_type = args[1]
			
			if target_type in ["car", "vehicle"]:
				var CarScript = load("res://vehicle/drivable_car.gd")
				if CarScript and player:
					var car = CharacterBody3D.new()
					car.set_script(CarScript)
					var spawn_p = player.global_position + (-player.global_transform.basis.z * 4.0) + Vector3(2.0, 0.3, 0.0)
					car.position = spawn_p
					main.add_child(car)
					add_log("🏎️ 战术越野战车生成成功于 " + str(snapped(spawn_p.x, 0.1)) + ", " + str(snapped(spawn_p.z, 0.1)), Color(0.3, 1.0, 0.4))
				else:
					add_log("❌ 无法生成战车：未找到玩家实体！", Color(1.0, 0.3, 0.3))
					
			elif target_type == "enemy":
				var enemy_type = args[2] if args.size() >= 3 else "melee"
				var scene_path = "res://enemy/enemy_melee.tscn"
				if enemy_type == "ranged":
					scene_path = "res://enemy/enemy_ranged.tscn"
				elif enemy_type == "sniper":
					scene_path = "res://enemy/enemy_sniper.tscn"
				elif enemy_type == "static":
					scene_path = "res://enemy/enemy.tscn"
					
				var enemy_scene = load(scene_path)
				if enemy_scene and player:
					var enemy = enemy_scene.instantiate()
					var spawn_p = player.global_position + (-player.global_transform.basis.z * 6.0)
					enemy.position = spawn_p
					main.add_child(enemy)
					add_log("👾 敌人 [" + enemy_type + "] 生成成功！", Color(0.3, 1.0, 0.4))
				else:
					add_log("❌ 生成敌人失败！", Color(1.0, 0.3, 0.3))
					
			elif target_type == "weapon":
				var w_type_name = args[2].to_upper() if args.size() >= 3 else "SNIPER"
				if player and main and main.has_method("spawn_weapon_pickup"):
					var w_enum = 3 # SNIPER
					if w_type_name == "SHOTGUN": w_enum = 4
					elif w_type_name in ["SWORD", "GT-SWORD"]: w_enum = 5
					elif w_type_name == "GAUNTLET": w_enum = 6
					elif w_type_name == "RIFLE": w_enum = 0
					
					var spawn_p = player.global_position + (-player.global_transform.basis.z * 2.0)
					main.spawn_weapon_pickup(w_enum, 5, 15, w_type_name, spawn_p)
					add_log("🔫 武器掉落物 [" + w_type_name + "] 刷出成功！", Color(0.3, 1.0, 0.4))
				else:
					add_log("❌ 生成武器失败！", Color(1.0, 0.3, 0.3))
					
		"set":
			if args.size() < 3:
				add_log("❌ 指令错误！用法: set [hp|speed] [数值]", Color(1.0, 0.3, 0.3))
				return
			var prop = args[1]
			var val = args[2].to_float()
			if player:
				if prop == "hp":
					player.max_health = int(val)
					player.health = int(val)
					if main and main.has_method("update_hp"):
						main.update_hp(int(val))
					add_log("❤️ 玩家生命值已修改为 " + str(int(val)), Color(0.3, 1.0, 0.4))
				elif prop == "speed":
					player.WALK_SPEED = val
					player.SPRINT_SPEED = val * 1.5
					add_log("🏃 玩家基础速度已修改为 " + str(val), Color(0.3, 1.0, 0.4))
			else:
				add_log("❌ 找不到玩家实体！", Color(1.0, 0.3, 0.3))
				
		"toon":
			var enable = true
			if args.size() >= 2 and args[1] == "off":
				enable = false
			_apply_toon_shader_to_scene(main, enable)
				
		"outline":
			var enable_ol = true
			if args.size() >= 2 and args[1] == "off":
				enable_ol = false
			_toggle_outline_overlay(main, enable_ol)
				
		_:
			add_log("❌ 未知指令: " + main_cmd + "。输入 [color=#ffdd33]help[/color] 查看支持的命令集。", Color(1.0, 0.4, 0.4))

func _toggle_outline_overlay(scene_root: Node, enable: bool) -> void:
	if not scene_root:
		return
	var ui_node = scene_root.get_node_or_null("UI")
	if not ui_node:
		return
	var existing_ol = ui_node.get_node_or_null("EdgeOutlineOverlay")
	if enable and not existing_ol:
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
			add_log("✏️ 精细美漫黑框描边已开启！可在 [ESC] 设置菜单中随时关闭。", Color(0.95, 0.5, 1.0))
	elif not enable and existing_ol:
		existing_ol.queue_free()
		add_log("✏️ 黑框描边已关闭。", Color(0.8, 0.9, 0.95))

func _apply_toon_shader_to_scene(scene_root: Node, enable: bool) -> void:
	if not scene_root:
		add_log("❌ 场景未找到！", Color(1.0, 0.3, 0.3))
		return
		
	var toon_shader = load("res://shader/toon.gdshader")
	if not toon_shader:
		add_log("❌ 未找到 shader/toon.gdshader 着色器文件！", Color(1.0, 0.3, 0.3))
		return
	
	var count = 0
	var all_nodes = _get_all_scene_children(scene_root)
	for node in all_nodes:
		if node is MeshInstance3D:
			if enable:
				var existing_mat = node.get_surface_override_material(0)
				if not existing_mat:
					existing_mat = node.mesh.surface_get_material(0) if node.mesh and node.mesh.get_surface_count() > 0 else null
				
				if existing_mat and existing_mat is StandardMaterial3D:
					var old_mat: StandardMaterial3D = existing_mat
					var new_mat = ShaderMaterial.new()
					new_mat.shader = toon_shader
					new_mat.set_shader_parameter("base_tex", old_mat.albedo_texture)
					new_mat.set_shader_parameter("albedo_tint", Color(old_mat.albedo_color.r, old_mat.albedo_color.g, old_mat.albedo_color.b, 1.0))
					node.set_meta("_original_material_override", node.material_override)
					node.material_override = new_mat
					count += 1
			else:
				if node.has_meta("_original_material_override"):
					node.material_override = node.get_meta("_original_material_override")
					node.remove_meta("_original_material_override")
					count += 1

	var ui_node = scene_root.get_node_or_null("UI")
	if ui_node:
		var outline_node = ui_node.get_node_or_null("EdgeOutlineOverlay")
		if enable and not outline_node:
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
		elif not enable and outline_node:
			outline_node.queue_free()
	
	if enable:
		add_log("🎨 二次元卡通渲染 (Toon Shader + Edge Outline 描边) 已应用！共转换 " + str(count) + " 个网格材质。输入 [color=#ffdd33]toon off[/color] 关闭。", Color(0.95, 0.5, 1.0))
	else:
		add_log("🎨 卡通渲染与描边已关闭，恢复原始 PBR 材质。共还原 " + str(count) + " 个网格。", Color(0.8, 0.9, 0.95))

func _get_all_scene_children(node: Node, acc: Array = []) -> Array:
	acc.push_back(node)
	for child in node.get_children():
		_get_all_scene_children(child, acc)
	return acc

