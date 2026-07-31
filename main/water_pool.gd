extends Area3D

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	call_deferred("_apply_water_shader")

func _apply_water_shader():
	var water_shader = load("res://shader/water_caustics_refraction.gdshader")
	if water_shader:
		for child in get_children():
			if child is MeshInstance3D:
				var mat = ShaderMaterial.new()
				mat.shader = water_shader
				child.material_override = mat

func _on_body_entered(body):
	if body.name == "Player" and "is_swimming" in body:
		body.is_swimming = true

func _on_body_exited(body):
	if body.name == "Player" and "is_swimming" in body:
		body.is_swimming = false
