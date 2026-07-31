extends CharacterBody3D

@export var pet_name: String = "小飞侠 (Flyer)"
@export var model_path: String = "res://kenney_mini-characters/Models/FBX format/character-female-a.fbx"
@export var max_health: float = 100.0
@export var follow_speed: float = 5.0
@export var attack_cooldown: float = 1.2
@export var attack_damage: int = 12

var health: float = max_health
var is_dead: bool = false
var attack_timer: float = 0.0
var walk_cycle: float = 0.0

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var friendly_projectile_scene = preload("res://enemy/friendly_projectile.tscn")

var model_node: Node3D = null
var health_bar_pivot: Node3D = null

func _ready():
	add_to_group("Pet")
	
	# Instantiate Model
	if ResourceLoader.exists(model_path):
		var scene = load(model_path)
		if scene:
			model_node = scene.instantiate()
			add_child(model_node)
			model_node.scale = Vector3(1.8, 1.8, 1.8)
			model_node.rotation.y = PI # Face forward relative to parent
			
			# Add bright green/gold texture override for companion feel
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color(0.2, 0.9, 0.5) # Neon Greenish-Teal
			mat.roughness = 0.4
			var mesh = model_node.find_child("*Mesh*", true, false)
			if mesh:
				mesh.material_override = mat
				
	# Setup dynamic floating health bar
	_setup_health_bar()

func _setup_health_bar():
	var hb = Node3D.new()
	hb.name = "HealthBar3D"
	hb.position = Vector3(0.0, 1.8, 0.0)
	add_child(hb)
	
	var bg = MeshInstance3D.new()
	bg.name = "Bg"
	var bg_mesh = BoxMesh.new()
	bg_mesh.size = Vector3(0.8, 0.08, 0.01)
	bg.mesh = bg_mesh
	var bg_mat = StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.1, 0.1, 0.1)
	bg_mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = StandardMaterial3D.BILLBOARD_ENABLED
	bg.material_override = bg_mat
	hb.add_child(bg)
	
	health_bar_pivot = Node3D.new()
	health_bar_pivot.name = "Pivot"
	health_bar_pivot.position = Vector3(-0.4, 0.0, 0.002)
	hb.add_child(health_bar_pivot)
	
	var fg = MeshInstance3D.new()
	fg.name = "Fg"
	var fg_mesh = BoxMesh.new()
	fg_mesh.size = Vector3(0.8, 0.08, 0.011)
	fg.mesh = fg_mesh
	var fg_mat = StandardMaterial3D.new()
	fg_mat.albedo_color = Color(0.2, 0.9, 0.2) # Bright Green
	fg_mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	fg_mat.billboard_mode = StandardMaterial3D.BILLBOARD_ENABLED
	fg.material_override = fg_mat
	fg.position = Vector3(0.4, 0.0, 0.0)
	health_bar_pivot.add_child(fg)

func _physics_process(delta):
	if is_dead:
		return
		
	# Find player
	var player = get_tree().current_scene.get_node_or_null("Player")
	if not player:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		return
		
	var dist = global_position.distance_to(player.global_position)
	
	# Follow rules:
	# 1. Teleport if too far
	if dist > 22.0:
		global_position = player.global_position + Vector3(randf_range(-1.5, 1.5), 0.5, randf_range(-1.5, 1.5))
		velocity = Vector3.ZERO
		return
		
	# 2. Wall climb check (if player is higher up and pet hits a wall)
	var is_climbing = false
	if (player.global_position.y - global_position.y) > 1.5 and is_on_wall():
		is_climbing = true
		
	# Apply gravity or climbing speed
	if is_climbing:
		velocity.y = 5.5
	elif not is_on_floor():
		velocity.y -= gravity * delta
		
	# 3. Follow movement
	var is_priority_following = dist > 6.0
	
	if is_climbing:
		var to_player = (player.global_position - global_position)
		to_player.y = 0.0
		var wall_push_dir = to_player.normalized()
		velocity.x = wall_push_dir.x * follow_speed
		velocity.z = wall_push_dir.z * follow_speed
	elif dist > 2.0:
		var dir = (player.global_position - global_position).normalized()
		dir.y = 0.0
		dir = dir.normalized()
		
		# Move faster if priority following
		var current_speed = follow_speed * (1.3 if is_priority_following else 1.0)
		velocity.x = dir.x * current_speed
		velocity.z = dir.z * current_speed
		
		# Face follow direction
		var look_pos = Vector3(player.global_position.x, global_position.y, player.global_position.z)
		if global_position.distance_to(look_pos) > 0.1:
			look_at(look_pos, Vector3.UP)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		
	# Procedural toy-waddle animation when moving on ground
	if model_node:
		var horiz_vel = Vector2(velocity.x, velocity.z).length()
		if horiz_vel > 0.1 and not is_climbing and is_on_floor():
			walk_cycle += delta * 14.0
			model_node.position.y = abs(sin(walk_cycle)) * 0.15
			model_node.rotation.z = sin(walk_cycle) * 0.2
		else:
			model_node.position.y = 0.0
			model_node.rotation.z = 0.0
			
	move_and_slide()
	
	# 4. Shooting (only if not priority following)
	if attack_timer > 0.0:
		attack_timer -= delta
		
	if not is_priority_following and attack_timer <= 0.0:
		var closest_enemy = _find_closest_enemy()
		if closest_enemy:
			_shoot_enemy(closest_enemy)
			attack_timer = attack_cooldown

func _find_closest_enemy() -> Node3D:
	var enemies = get_tree().get_nodes_in_group("Enemy")
	var closest: Node3D = null
	var min_dist = 15.0 # Max attack range
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy is Node3D:
			# Check if enemy is alive
			if "health" in enemy and enemy.health <= 0:
				continue
			var d = global_position.distance_to(enemy.global_position)
			if d < min_dist:
				min_dist = d
				closest = enemy
	return closest

func _shoot_enemy(enemy: Node3D):
	if is_instance_valid(model_node):
		# Look at enemy briefly when shooting
		var target_pos = Vector3(enemy.global_position.x, global_position.y, enemy.global_position.z)
		if global_position.distance_to(target_pos) > 0.1:
			look_at(target_pos, Vector3.UP)
			
	var bullet = friendly_projectile_scene.instantiate()
	var muzzle_pos = global_position + Vector3(0, 0.8, 0)
	bullet.global_position = muzzle_pos
	
	var target_center = enemy.global_position + Vector3(0, 0.8, 0)
	bullet.direction = (target_center - muzzle_pos).normalized()
	bullet.attacker_pet = self
	bullet.damage = attack_damage
	
	get_tree().current_scene.add_child(bullet)
	bullet.look_at(target_center, Vector3.UP)

func take_damage(amount, source: String = "body", attacker: Node3D = null):
	if is_dead:
		return
	health -= amount
	
	if health_bar_pivot:
		var hp_percent = clampf(health / max_health, 0.0, 1.0)
		health_bar_pivot.scale.x = hp_percent
		
	# White flash feedback
	if model_node:
		var mesh = model_node.find_child("*Mesh*", true, false)
		if mesh and mesh.material_override and mesh.material_override is StandardMaterial3D:
			var flash_tween = create_tween()
			mesh.material_override.albedo_color = Color(1.0, 1.0, 1.0)
			flash_tween.tween_property(mesh.material_override, "albedo_color", Color(0.2, 0.9, 0.5), 0.15)
			
	if health <= 0:
		die()

func die():
	if is_dead:
		return
	is_dead = true
	
	# Show notice banner in map
	var map = get_tree().current_scene
	if map and map.has_method("show_pet_death_notice"):
		map.show_pet_death_notice(pet_name)
		
	queue_free()
