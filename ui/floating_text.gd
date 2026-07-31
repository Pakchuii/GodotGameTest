extends Node3D

@onready var label_3d: Label3D = Label3D.new()

var velocity: Vector3 = Vector3(0, 2.0, 0)
var duration: float = 0.8
var timer: float = 0.0

enum DamageType { NORMAL, CRIT, WEAKSPOT, SHIELD, HEAL }

func setup(amount: int, type: DamageType, is_player: bool = false):
	if not label_3d.get_parent():
		add_child(label_3d)
		
	label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_3d.no_depth_test = true
	label_3d.font_size = 36
	label_3d.outline_size = 8
	label_3d.outline_modulate = Color(0, 0, 0, 0.9)
	
	match type:
		DamageType.NORMAL:
			label_3d.text = str(amount)
			label_3d.modulate = Color(1.0, 1.0, 1.0)
			label_3d.font_size = 32
		DamageType.CRIT:
			label_3d.text = "★ " + str(amount) + " CRIT!"
			label_3d.modulate = Color(1.0, 0.85, 0.1) # Bright Gold/Yellow
			label_3d.font_size = 44
		DamageType.WEAKSPOT:
			label_3d.text = "🎯 " + str(amount) + " HEADSHOT!"
			label_3d.modulate = Color(1.0, 0.25, 0.25) # Vivid Red
			label_3d.font_size = 48
		DamageType.SHIELD:
			label_3d.text = "🛡 " + str(amount)
			label_3d.modulate = Color(0.2, 0.8, 1.0) # Cyan
			label_3d.font_size = 34
		DamageType.HEAL:
			label_3d.text = "+ " + str(amount) + " HP"
			label_3d.modulate = Color(0.2, 1.0, 0.4) # Bright Green
			label_3d.font_size = 36
			
	# Randomize initial horizontal arc
	velocity.x = randf_range(-0.8, 0.8)
	velocity.z = randf_range(-0.8, 0.8)

func _process(delta):
	timer += delta
	position += velocity * delta
	velocity.y = lerpf(velocity.y, 0.2, delta * 3.0) # Gravity deceleration
	
	# Scale animation pop on spawn
	if timer < 0.15:
		var scale_factor = lerpf(0.5, 1.3, timer / 0.15)
		scale = Vector3.ONE * scale_factor
	elif timer < 0.3:
		var scale_factor = lerpf(1.3, 1.0, (timer - 0.15) / 0.15)
		scale = Vector3.ONE * scale_factor
		
	# Fade out
	if timer >= duration - 0.25:
		var alpha = (duration - timer) / 0.25
		label_3d.modulate.a = alpha
		
	if timer >= duration:
		queue_free()
