# ==========================================
# 战术小队/宠物指令轮盘 SquadCommandUI (长按 T 键唤出)
# ==========================================
extends CanvasLayer

var panel: PanelContainer = null
var is_active: bool = false
var selected_command: String = "FOLLOW"

signal squad_command_issued(command: String)

func _ready() -> void:
	layer = 110
	_build_radial_menu()
	visible = false

func show_menu() -> void:
	if is_active:
		return
	is_active = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func hide_menu() -> void:
	if not is_active:
		return
	is_active = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_radial_menu() -> void:
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 360)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -250
	panel.offset_top = -180
	panel.offset_right = 250
	panel.offset_bottom = 180
	
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.07, 0.12, 0.95)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.2, 0.95, 1.0, 0.9)
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)
	
	var title = Label.new()
	title.text = "👥 战术小队 / 宠物指令轮盘 (Hold [T] Key)"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.2, 0.95, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	
	var commands = [
		{"name": "⚔️ 自由开火 / 协同进攻 (Free Fire / Attack All)", "code": "ATTACK", "color": Color(1.0, 0.35, 0.35)},
		{"name": "🛡️ 掩护防守 / 紧随身边 (Follow & Cover Player)", "code": "FOLLOW", "color": Color(0.3, 0.9, 0.5)},
		{"name": "📍 守备当前指定位置 (Hold Position)", "code": "DEFEND", "color": Color(1.0, 0.8, 0.2)},
		{"name": "💥 战术突击 / 全员冲锋 (Tactical Assault)", "code": "ASSAULT", "color": Color(0.85, 0.3, 1.0)}
	]
	
	for cmd in commands:
		var btn = Button.new()
		btn.text = cmd.name
		btn.custom_minimum_size = Vector2(0, 48)
		btn.add_theme_color_override("font_color", cmd.color)
		var code_str = cmd.code
		var name_str = cmd.name
		btn.pressed.connect(func():
			_issue_command(code_str, name_str)
		)
		vbox.add_child(btn)

func _issue_command(code_str: String, name_str: String) -> void:
	selected_command = code_str
	emit_signal("squad_command_issued", code_str)
	hide_menu()
	
	var dev_console = get_tree().current_scene.get_node_or_null("DevConsoleUI") if get_tree() and get_tree().current_scene else null
	if dev_console and dev_console.has_method("add_log"):
		dev_console.add_log("📢 [战术指令下达] " + name_str, Color(0.2, 0.95, 1.0))
