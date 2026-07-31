extends Control

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_lens_shader()

func _setup_lens_shader():
	var lens_shader = load("res://shader/scope_lens.gdshader")
	if lens_shader and not has_node("LensOverlay"):
		var rect = ColorRect.new()
		rect.name = "LensOverlay"
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat = ShaderMaterial.new()
		mat.shader = lens_shader
		rect.material = mat
		add_child(rect)
		move_child(rect, 0)

func _draw():
	if not visible:
		return
		
	var size = get_viewport_rect().size
	var center = size / 2.0
	
	# Radius is 40% of the smaller screen dimension
	var radius = min(size.x, size.y) * 0.4
	
	# Draw black masks on 4 sides of the center circle
	# 1. Left mask
	draw_rect(Rect2(0, 0, center.x - radius, size.y), Color.BLACK)
	# 2. Right mask
	draw_rect(Rect2(center.x + radius, 0, size.x - (center.x + radius), size.y), Color.BLACK)
	# 3. Top mask (within circle width)
	draw_rect(Rect2(center.x - radius, 0, radius * 2.0, center.y - radius), Color.BLACK)
	# 4. Bottom mask (within circle width)
	draw_rect(Rect2(center.x - radius, center.y + radius, radius * 2.0, size.y - (center.y + radius)), Color.BLACK)
	
	# Draw black outer circular frame border
	draw_arc(center, radius, 0.0, TAU, 128, Color.BLACK, 4.0)
	
	# Draw crosshair line (horizontal)
	draw_line(Vector2(center.x - radius, center.y), Vector2(center.x + radius, center.y), Color.BLACK, 2.0)
	# Draw crosshair line (vertical)
	draw_line(Vector2(center.x, center.y - radius), Vector2(center.x, center.y + radius), Color.BLACK, 2.0)
	
	# Draw a red dot in the very center (optional, let's keep it classic and clean)
	draw_circle(center, 3.0, Color(1.0, 0.2, 0.2, 1.0))
