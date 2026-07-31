extends Node

# Player Camera & Over-The-Shoulder Camera Rig System
var player: CharacterBody3D = null
var camera_pivot: Node3D = null
var spring_arm: SpringArm3D = null
var camera: Camera3D = null

var is_first_person: bool = false
var camera_shoulder: float = 1.0 # 1.0 = Right Shoulder, -1.0 = Left Shoulder
var preferred_camera_shoulder: float = 1.0
var custom_camera_distance: float = 2.4

var mouse_sensitivity: float = 0.0025

func setup(player_node: CharacterBody3D):
	player = player_node
	camera_pivot = player.find_child("CameraPivot", true, false)
	if camera_pivot:
		spring_arm = camera_pivot.find_child("SpringArm3D", true, false)
		if spring_arm:
			camera = spring_arm.find_child("Camera3D", true, false)

func process_mouse_input(event: InputEvent):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and camera_pivot:
		player.rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x - event.relative.y * mouse_sensitivity, deg_to_rad(-78.0), deg_to_rad(78.0))

func update_camera(delta: float, is_aiming: bool, is_sprinting: bool, is_sliding: bool, active_w_type: int):
	if not spring_arm or not camera:
		return
		
	var target_fov = 75.0
	var target_spring_length = custom_camera_distance
	var target_spring_arm_pos = Vector3(1.2 * camera_shoulder, 0.28, 0.0)
	
	if is_first_person:
		target_fov = 85.0
		target_spring_length = 0.0
		target_spring_arm_pos = Vector3(0, 0.55, 0)
	else:
		if is_sliding:
			target_spring_arm_pos = Vector3(0.9 * camera_shoulder, 0.12, 0.0)
			target_spring_length = custom_camera_distance * 0.8
		elif is_sprinting and player.velocity.length() > 1.0:
			target_spring_arm_pos = Vector3(1.3 * camera_shoulder, 0.35, 0.0)
			target_spring_length = custom_camera_distance * 1.12
			target_fov = 85.0
		else:
			target_spring_arm_pos = Vector3(1.2 * camera_shoulder, 0.28, 0.0)
			target_spring_length = custom_camera_distance
			
		# Rock-Solid Classic Over-The-Shoulder ADS View (No jitter, straight sightline)
		if is_aiming and active_w_type != 5: # Not GAUNTLET
			target_fov = 48.0
			if active_w_type == 2: # SNIPER
				target_fov = 30.0
			target_spring_arm_pos = Vector3(0.65 * camera_shoulder, 0.28, 0.0)
			target_spring_length = 1.45

	# Smooth camera position and FOV lerp
	camera.fov = lerp(camera.fov, target_fov, delta * 12.0)
	spring_arm.position = lerp(spring_arm.position, target_spring_arm_pos, delta * 12.0)
	spring_arm.spring_length = lerp(spring_arm.spring_length, target_spring_length, delta * 12.0)
	
	# Stable zero-offset camera orientation (No trembling)
	camera.h_offset = lerp(camera.h_offset, 0.0, delta * 10.0)
	camera.v_offset = lerp(camera.v_offset, 0.0, delta * 10.0)
	camera.rotation.z = lerp(camera.rotation.z, 0.0, delta * 10.0)
