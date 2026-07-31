extends Node

# Player Parkour, Wall Run, Slide & Slingshot Engine
var player: CharacterBody3D = null

var is_sliding: bool = false
var is_air_sliding: bool = false
var is_dashing: bool = false
var is_wall_running: bool = false
var is_wall_hanging: bool = false
var is_climbing: bool = false
var is_wall_scrambling: bool = false

var slide_timer: float = 0.0
var slide_duration: float = 0.65
var slide_direction: Vector3 = Vector3.ZERO
var current_wall_normal: Vector3 = Vector3.ZERO

func setup(player_node: CharacterBody3D):
	player = player_node

func update_parkour(delta: float):
	if not player:
		return
		
	# Process slide timer
	if is_sliding or is_air_sliding:
		slide_timer -= delta
		player.velocity.x = slide_direction.x * 12.5
		player.velocity.z = slide_direction.z * 12.5
		if slide_timer <= 0.0:
			is_sliding = false
			is_air_sliding = false
			
	# Process wall running physics
	if is_wall_running:
		player.velocity.y = lerp(player.velocity.y, 0.0, delta * 8.0)
		if Input.is_action_just_pressed("jump"):
			is_wall_running = false
			player.velocity = player.transform.basis * Vector3(0, 7.5, -12.0)
			player.play_sound("clothBelt", 0.9, 1.1, 2.0)

func start_slide():
	is_sliding = true
	slide_timer = slide_duration
	var dir = -player.global_transform.basis.z.normalized()
	slide_direction = dir
	player.play_sound("clothBelt", 0.9, 1.1, 2.0)
