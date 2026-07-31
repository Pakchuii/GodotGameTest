extends Control

# Fallout / Elder Scrolls Symmetrical Stealth HUD Meter
var display_alert: float = 0.0
var target_alert: float = 0.0
var is_player_crouching: bool = false

var left_bar: ProgressBar
var right_bar: ProgressBar
var center_lbl: Label
var red_vignette: ColorRect
var bg_panel: PanelContainer

func _ready():
	_build_ui()
	visible = true

func update_stealth_state(alert_ratio: float, is_crouching: bool):
	target_alert = clampf(alert_ratio, 0.0, 1.0)
	is_player_crouching = is_crouching

func _process(delta):
	# Direct self-polling from all AI Behaviors in the scene!
	var max_alert: float = 0.0
	var ai_nodes = get_tree().get_nodes_in_group("ai_behaviors")
	for ai in ai_nodes:
		if is_instance_valid(ai):
			if "is_alerted" in ai and ai.is_alerted:
				max_alert = 1.0
				break
			elif "detection_progress" in ai and ai.detection_progress > max_alert:
				max_alert = ai.detection_progress
				
	target_alert = max_alert
	display_alert = lerp(display_alert, target_alert, delta * 12.0)
	visible = true
	
	var pct = display_alert * 100.0
	if left_bar: left_bar.value = pct
	if right_bar: right_bar.value = pct
	
	# Bracket Spacing
	var max_spaces = 8
	var shrink_spaces = int((1.0 - display_alert) * max_spaces)
	var spaces_str = ""
	for i in range(shrink_spaces):
		spaces_str += " "
		
	if display_alert < 0.05 and target_alert < 0.05:
		# 🟢 HIDDEN (0%)
		center_lbl.text = "[ " + spaces_str + "🥷 潜行隐蔽 (HIDDEN)" + spaces_str + " ]"
		center_lbl.modulate = Color(0.2, 0.95, 0.8) # Cyan
		_update_bar_colors(Color(0.2, 0.85, 0.7))
		if red_vignette: red_vignette.visible = false
	elif display_alert < 0.95:
		# 🟡 CAUTION (1% ~ 99%)
		var p_val = int(display_alert * 100.0)
		center_lbl.text = "[▶❚ " + spaces_str + "👁️ 敌军警觉 (" + str(p_val) + "%)" + spaces_str + " ❚◀]"
		center_lbl.modulate = Color(1.0, 0.75, 0.1) # Amber Yellow
		_update_bar_colors(Color(1.0, 0.75, 0.1))
		if red_vignette: red_vignette.visible = false
	else:
		# 🔴 DETECTED (100%)
		center_lbl.text = "[ 🔴 暴露！已被发现 (DETECTED!) ]"
		center_lbl.modulate = Color(1.0, 0.15, 0.15) # Crimson Red
		_update_bar_colors(Color(1.0, 0.15, 0.15))
		if red_vignette: red_vignette.visible = true

func _update_bar_colors(c: Color):
	if left_bar:
		var sb_fill = StyleBoxFlat.new()
		sb_fill.bg_color = c
		left_bar.add_theme_stylebox_override("fill", sb_fill)
	if right_bar:
		var sb_fill = StyleBoxFlat.new()
		sb_fill.bg_color = c
		right_bar.add_theme_stylebox_override("fill", sb_fill)

func _build_ui():
	anchors_preset = Control.PRESET_FULL_RECT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Red Vignette on screen edge
	red_vignette = ColorRect.new()
	red_vignette.color = Color(1.0, 0.0, 0.0, 0.15)
	red_vignette.anchors_preset = Control.PRESET_FULL_RECT
	red_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	red_vignette.visible = false
	add_child(red_vignette)
	
	# HUD Container
	var container = HBoxContainer.new()
	container.anchors_preset = Control.PRESET_CENTER_BOTTOM
	container.anchor_left = 0.5
	container.anchor_right = 0.5
	container.anchor_top = 0.86
	container.anchor_bottom = 0.91
	container.grow_horizontal = Control.GROW_DIRECTION_BOTH
	container.grow_vertical = Control.GROW_DIRECTION_BOTH
	container.alignment = BoxContainer.ALIGNMENT_CENTER
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	
	bg_panel = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.07, 0.92)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.2, 0.85, 1.0, 0.8)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	bg_panel.add_theme_stylebox_override("panel", sb)
	bg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(bg_panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_panel.add_child(margin)
	
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hbox)
	
	# Left Progress Bar (fills towards center)
	left_bar = ProgressBar.new()
	left_bar.custom_minimum_size = Vector2(140, 14)
	left_bar.min_value = 0.0
	left_bar.max_value = 100.0
	left_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN # Left-to-Right fill
	left_bar.show_percentage = false
	left_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb_bg_l = StyleBoxFlat.new()
	sb_bg_l.bg_color = Color(0.08, 0.12, 0.18, 0.8)
	left_bar.add_theme_stylebox_override("background", sb_bg_l)
	hbox.add_child(left_bar)
	
	# Center Label
	center_lbl = Label.new()
	center_lbl.text = "[    🥷 潜行隐蔽 (HIDDEN)    ]"
	center_lbl.add_theme_font_size_override("font_size", 18)
	center_lbl.modulate = Color(0.2, 0.95, 0.8)
	center_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(center_lbl)
	
	# Right Progress Bar (fills towards center)
	right_bar = ProgressBar.new()
	right_bar.custom_minimum_size = Vector2(140, 14)
	right_bar.min_value = 0.0
	right_bar.max_value = 100.0
	right_bar.fill_mode = ProgressBar.FILL_BEGIN_TO_END # Right-to-Left fill
	right_bar.show_percentage = false
	right_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb_bg_r = StyleBoxFlat.new()
	sb_bg_r.bg_color = Color(0.08, 0.12, 0.18, 0.8)
	right_bar.add_theme_stylebox_override("background", sb_bg_r)
	hbox.add_child(right_bar)
