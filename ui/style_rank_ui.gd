extends Control

# Devil May Cry / Ultrakill Style Rank HUD Component
var rank_badge_lbl: Label
var rank_title_lbl: Label
var style_progress_bar: ProgressBar
var rpg_mgr: Node = null

const STYLE_RANKS = [
	{"rank": "D", "title": "DULL...", "color": Color(0.65, 0.65, 0.7)},
	{"rank": "C", "title": "COOL!", "color": Color(0.2, 0.85, 1.0)},
	{"rank": "B", "title": "BRAVO!!", "color": Color(0.3, 0.9, 0.4)},
	{"rank": "A", "title": "ABSOLUTE!!!", "color": Color(1.0, 0.85, 0.2)},
	{"rank": "S", "title": "STYLISH!!!!", "color": Color(1.0, 0.4, 0.1)},
	{"rank": "SS", "title": "SUPER STYLISH!!!!!", "color": Color(0.85, 0.2, 1.0)},
	{"rank": "SSS", "title": "SMOKIN' SICK STYLE!!!!!!", "color": Color(1.0, 0.9, 0.1)}
]

func _ready():
	_build_ui()
	visible = true
	call_deferred("_connect_rpg")

func _connect_rpg():
	rpg_mgr = get_node_or_null("/root/RpgManager")
	if rpg_mgr and rpg_mgr.has_signal("style_changed"):
		rpg_mgr.style_changed.connect(func(rank_str, pts):
			update_style(rank_str, pts)
		)

func update_style(rank_str: String, pts: float):
	visible = true
	var idx = 0
	match rank_str:
		"D": idx = 0
		"C": idx = 1
		"B": idx = 2
		"A": idx = 3
		"S": idx = 4
		"SS": idx = 5
		"SSS": idx = 6
		
	var data = STYLE_RANKS[idx]
	if rank_badge_lbl:
		rank_badge_lbl.text = data["rank"]
		rank_badge_lbl.modulate = data["color"]
	if rank_title_lbl:
		rank_title_lbl.text = data["title"]
		rank_title_lbl.modulate = data["color"]
		
	if style_progress_bar:
		style_progress_bar.value = clampf((pts / 800.0) * 100.0, 5.0, 100.0)
		var sb_fill = StyleBoxFlat.new()
		sb_fill.bg_color = data["color"]
		style_progress_bar.add_theme_stylebox_override("fill", sb_fill)

	# Pop tween animation when rank updates
	var tween = create_tween()
	scale = Vector2(1.2, 1.2)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.15)

func _build_ui():
	anchors_preset = Control.PRESET_TOP_RIGHT
	anchor_left = 0.82
	anchor_top = 0.05
	anchor_right = 0.98
	anchor_bottom = 0.18
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var margin = MarginContainer.new()
	margin.anchors_preset = Control.PRESET_FULL_RECT
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_END
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hbox)
	
	# Big Rank Letter (D / C / B / A / S / SS / SSS)
	rank_badge_lbl = Label.new()
	rank_badge_lbl.text = "D"
	rank_badge_lbl.add_theme_font_size_override("font_size", 54)
	rank_badge_lbl.modulate = Color(0.65, 0.65, 0.7)
	rank_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(rank_badge_lbl)
	
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(vbox)
	
	rank_title_lbl = Label.new()
	rank_title_lbl.text = "DULL..."
	rank_title_lbl.add_theme_font_size_override("font_size", 16)
	rank_title_lbl.modulate = Color(0.65, 0.65, 0.7)
	rank_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(rank_title_lbl)
	
	style_progress_bar = ProgressBar.new()
	style_progress_bar.custom_minimum_size = Vector2(120, 10)
	style_progress_bar.show_percentage = false
	style_progress_bar.value = 10
	style_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(style_progress_bar)
