extends CollisionObject3D

@export var damage_multiplier: float = 3.0

func take_damage(amount, source: String = "body", attacker: Node3D = null):
	var parent = get_parent()
	if parent and parent.has_method("take_damage"):
		var crit_damage = int(amount * damage_multiplier)
		parent.take_damage(crit_damage, "head", attacker)
		
		# Show critical hit visual indicator on player HUD
		var current_scene = get_tree().current_scene
		if current_scene:
			# Player can be at the root or main scene
			var player = current_scene.get_node_or_null("Player")
			if player and player.has_method("show_critical_hit_indicator"):
				player.show_critical_hit_indicator()

func set_hovered(hovered: bool):
	var parent = get_parent()
	if parent and parent.has_method("set_hovered"):
		parent.set_hovered(hovered)
