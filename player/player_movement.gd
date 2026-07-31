extends Node

# Player Movement, Swimming & Locomotion Physics Engine
var player: CharacterBody3D = null

const WALK_SPEED = 5.5
const SPRINT_SPEED = 9.2
const CROUCH_SPEED = 2.8
const JUMP_VELOCITY = 6.2
const GRAVITY = 18.0

var is_currently_sprinting: bool = false
var is_swimming: bool = false
var is_sitting: bool = false
var current_chair: Node3D = null

var footstep_timer: float = 0.0
const FOOTSTEP_INTERVAL_WALK = 0.42
const FOOTSTEP_INTERVAL_SPRINT = 0.28

var is_crouching: bool = false

func setup(player_node: CharacterBody3D):
	player = player_node

func process_movement(delta: float, is_aiming: bool) -> Dictionary:
	var res = {"is_sprinting": false, "is_crouching": false}
	if not player or is_sitting:
		return res

	# Check swimming state
	if is_swimming:
		_process_swimming(delta)
		return res

	# Apply gravity
	if not player.is_on_floor():
		player.velocity.y -= GRAVITY * delta
	else:
		# Jump input
		if Input.is_action_just_pressed("jump") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.velocity.y = JUMP_VELOCITY
			player.play_sound("footstep00", 1.0, 1.1, 0.0)

	# Movement direction
	var input_dir = Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_dir.y -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_dir.y += 1
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_dir.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_dir.x += 1
		
	input_dir = input_dir.normalized()
	var direction = (player.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	# Determine speed
	var speed = WALK_SPEED
	is_currently_sprinting = Input.is_key_pressed(KEY_SHIFT) and input_dir.y < 0 and not is_aiming
	is_crouching = Input.is_key_pressed(KEY_CTRL)
	
	if is_currently_sprinting:
		speed = SPRINT_SPEED
	elif is_crouching:
		speed = CROUCH_SPEED
		
	res["is_sprinting"] = is_currently_sprinting
	res["is_crouching"] = is_crouching
	player.set("is_crouching", is_crouching)

	if direction:
		player.velocity.x = lerp(player.velocity.x, direction.x * speed, delta * 12.0)
		player.velocity.z = lerp(player.velocity.z, direction.z * speed, delta * 12.0)
	else:
		player.velocity.x = lerp(player.velocity.x, 0.0, delta * 12.0)
		player.velocity.z = lerp(player.velocity.z, 0.0, delta * 12.0)

	# Dynamic Footsteps (Silent footsteps during crouching stealth!)
	if player.is_on_floor() and direction and not is_crouching:
		var horiz_speed = Vector2(player.velocity.x, player.velocity.z).length()
		if horiz_speed > 0.5:
			footstep_timer += delta
			var interval = FOOTSTEP_INTERVAL_SPRINT if is_currently_sprinting else FOOTSTEP_INTERVAL_WALK
			if footstep_timer >= interval:
				var rand_idx = randi() % 10
				var vol = -8.0 if is_currently_sprinting else -14.0
				player.play_sound("footstep0" + str(rand_idx), 0.95, 1.05, vol)
				footstep_timer = 0.0
		else:
			footstep_timer = 0.0
	else:
		footstep_timer = 0.0
		
	return res

func _process_swimming(delta: float):
	var input_dir = Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if Input.is_key_pressed(KEY_W): input_dir.y -= 1
		if Input.is_key_pressed(KEY_S): input_dir.y += 1
		if Input.is_key_pressed(KEY_A): input_dir.x -= 1
		if Input.is_key_pressed(KEY_D): input_dir.x += 1
		
	input_dir = input_dir.normalized()
	var direction = (player.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var swim_speed = WALK_SPEED * 0.6
	
	if direction:
		player.velocity.x = lerp(player.velocity.x, direction.x * swim_speed, delta * 5.0)
		player.velocity.z = lerp(player.velocity.z, direction.z * swim_speed, delta * 5.0)
	else:
		player.velocity.x = lerp(player.velocity.x, 0.0, delta * 5.0)
		player.velocity.z = lerp(player.velocity.z, 0.0, delta * 5.0)
		
	if Input.is_key_pressed(KEY_SPACE):
		player.velocity.y = lerp(player.velocity.y, 2.5, delta * 5.0)
	elif Input.is_key_pressed(KEY_CTRL):
		player.velocity.y = lerp(player.velocity.y, -2.5, delta * 5.0)
	else:
		player.velocity.y = lerp(player.velocity.y, -0.2, delta * 2.0)
