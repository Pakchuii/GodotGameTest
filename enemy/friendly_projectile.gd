extends Area3D

@export var speed: float = 25.0
@export var damage: int = 10

var direction: Vector3 = Vector3.FORWARD
var attacker_pet: Node3D = null

func _ready():
	body_entered.connect(_on_body_entered)
	# Auto-destroy after 5 seconds to avoid memory leaks
	var timer = get_tree().create_timer(5.0)
	timer.timeout.connect(queue_free)

func _physics_process(delta):
	global_translate(direction * speed * delta)

func _on_body_entered(body):
	# Ignore player and other pets
	if body.name == "Player" or body.is_in_group("Pet"):
		return
		
	# Deal damage to enemy
	if body.is_in_group("Enemy") or body.has_method("take_damage"):
		if body.has_method("take_damage"):
			# Pass attacker_pet to trigger aggro shift!
			body.take_damage(damage, "body", attacker_pet)
		elif body.get_parent() and body.get_parent().has_method("take_damage"):
			body.get_parent().take_damage(damage, "body", attacker_pet)
		
	queue_free()
