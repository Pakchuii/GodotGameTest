extends StaticBody3D

@export var limb_name: String = "arms"
@export var damage_multiplier: float = 1.0

func take_damage(amount, source: String = "body", attacker: Node3D = null):
	var parent = get_parent()
	if parent and parent.has_method("take_limb_damage"):
		parent.take_limb_damage(limb_name, amount, attacker)
	elif parent and parent.has_method("take_damage"):
		parent.take_damage(int(amount * damage_multiplier), "body", attacker)

func set_hovered(hovered: bool):
	var parent = get_parent()
	if parent and parent.has_method("set_hovered"):
		parent.set_hovered(hovered)
