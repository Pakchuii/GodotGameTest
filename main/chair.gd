extends StaticBody3D

var weapon_name = "椅子 (Chair) | [长按 E 坐下]"
var is_chair = true
var is_hovered = false

func _ready():
	add_to_group("Interactable")

func set_hovered(hovered: bool):
	is_hovered = hovered
