extends Area3D

@export var speed: float = 15.0
@export var damage: int = 10

var direction: Vector3 = Vector3.FORWARD
var is_deflected: bool = false

func _ready():
	body_entered.connect(_on_body_entered)
	# Auto-destroy after 5 seconds to avoid memory leaks
	var timer = get_tree().create_timer(5.0)
	timer.timeout.connect(queue_free)

func _physics_process(delta):
	global_translate(direction * speed * delta)

func _on_body_entered(body):
	if is_deflected:
		# Deflected projectile hits enemies
		if body.name == "Player" or body.is_in_group("Pet"):
			return
		if body.is_in_group("Enemy") or body.has_method("take_damage"):
			if body.has_method("take_damage"):
				body.take_damage(damage, "body", get_tree().current_scene.get_node_or_null("Player"))
			elif body.get_parent() and body.get_parent().has_method("take_damage"):
				body.get_parent().take_damage(damage, "body", get_tree().current_scene.get_node_or_null("Player"))
			queue_free()
		elif body is StaticBody3D or body is CSGShape3D or body.name.begins_with("Obstacle") or body.name.begins_with("Floor") or body.name.begins_with("Wall") or body.name.begins_with("Roof"):
			queue_free()
		return

	# Ignore enemies
	if body.name.begins_with("Enemy") or body.is_in_group("Enemy"):
		return
		
	# Deal damage to player or pet companions
	if body.name == "Player" and body.has_method("take_damage"):
		var active_w = body.weapon_slots[body.current_slot]
		# 5 is Weapon.GREATSWORD
		if active_w == 5 and body.is_blocking:
			is_deflected = true
			if body.has_method("play_sound"):
				body.play_sound("impactMining", 1.0, 1.3, 1.0)
			
			var cam = body.camera if "camera" in body else null
			if cam:
				direction = -cam.global_transform.basis.z.normalized()
			else:
				direction = -body.global_transform.basis.z.normalized()
			speed *= 1.8
			damage *= 2
			
			# Spawn a small parry spark FX at deflection point!
			if body.has_method("_spawn_expanding_sphere"):
				body._spawn_expanding_sphere(global_position, Color(1.0, 0.9, 0.1), 0.15, 0.9, 0.15)
			return
		else:
			body.take_damage(damage)
	elif body.is_in_group("Pet") and body.has_method("take_damage"):
		body.take_damage(damage)
		
	queue_free()
