extends RigidBody3D
class_name ThrowableProjectile

enum ThrowableType {
	GRENADE,
	FLASHBANG,
	INCENDIARY,
	SMOKE
}

@export var current_type: ThrowableType = ThrowableType.GRENADE

# 视觉组件 Visual components
var mesh_instance: MeshInstance3D
var collision_shape: CollisionShape3D

# 计时器 Timer
var fuse_timer: Timer

func _ready():
	# 初始化碰撞体 Initialize collision shape
	collision_shape = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = 0.1
	collision_shape.shape = shape
	add_child(collision_shape)
	
	# 初始化网格 Initialize mesh
	mesh_instance = MeshInstance3D.new()
	var mesh = SphereMesh.new()
	mesh.radius = 0.1
	mesh.height = 0.2
	mesh_instance.mesh = mesh
	
	var material = StandardMaterial3D.new()
	# 根据类型设置颜色 Set color based on type
	match current_type:
		ThrowableType.GRENADE:
			material.albedo_color = Color(0.2, 0.4, 0.15) # Dark green
		ThrowableType.FLASHBANG:
			material.albedo_color = Color(0.95, 0.95, 0.9) # White
		ThrowableType.INCENDIARY:
			material.albedo_color = Color(0.9, 0.3, 0.1) # Orange-red
		ThrowableType.SMOKE:
			material.albedo_color = Color(0.5, 0.5, 0.5) # Gray
	
	mesh_instance.material_override = material
	add_child(mesh_instance)
	
	# 设置物理属性 Set physics properties
	mass = 0.5
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.3
	physics_material_override.friction = 0.8
	
	# 设置碰撞层：层1，遮罩敌人 (层和掩码可能需要根据项目实际设置调整)
	# Collision layers: layer 1, mask enemies
	collision_layer = 1
	collision_mask = 1 | 2 # Assuming environment is 1 and enemy is 2
	
	contact_monitor = true
	max_contacts_reported = 1
	
	# 初始化引信计时器 Initialize fuse timer
	fuse_timer = Timer.new()
	fuse_timer.one_shot = true
	fuse_timer.timeout.connect(_on_fuse_timeout)
	add_child(fuse_timer)
	
	# 根据类型设置引信时间 Set fuse time based on type
	match current_type:
		ThrowableType.GRENADE:
			fuse_timer.start(2.5)
		ThrowableType.FLASHBANG:
			fuse_timer.start(1.5)
		ThrowableType.INCENDIARY:
			fuse_timer.start(1.0)
		ThrowableType.SMOKE:
			fuse_timer.start(1.5)

# 初始化投掷物 Setup throwable
func setup(type: int, throw_direction: Vector3, throw_force: float):
	current_type = type
	var impulse = throw_direction.normalized() * throw_force
	apply_central_impulse(impulse)
	apply_torque_impulse(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * throw_force * 0.1)

func _on_fuse_timeout():
	match current_type:
		ThrowableType.GRENADE:
			_explode_grenade()
		ThrowableType.FLASHBANG:
			_explode_flashbang()
		ThrowableType.INCENDIARY:
			_explode_incendiary()
		ThrowableType.SMOKE:
			_explode_smoke()

# 手雷爆炸逻辑 Grenade explosion logic
func _explode_grenade():
	var radius = 8.0
	var damage = 80.0
	
	# 生成视觉效果 Create visual effect
	var explosion_mesh = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	explosion_mesh.mesh = sphere
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.5, 0.0, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.0)
	explosion_mesh.material_override = mat
	
	get_tree().current_scene.add_child(explosion_mesh)
	explosion_mesh.global_position = global_position
	
	var tween = explosion_mesh.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tween.parallel().tween_property(explosion_mesh, "scale", Vector3.ONE * 1.2, 0.5)
	tween.tween_callback(explosion_mesh.queue_free)
	
	# 处理伤害和击退 Apply damage and knockback
	var enemies = get_tree().get_nodes_in_group("Enemy")
	for enemy in enemies:
		if is_instance_valid(enemy):
			var dist = global_position.distance_to(enemy.global_position)
			if dist <= radius:
				if enemy.has_method("take_damage"):
					enemy.take_damage(damage, "explosion", null)
				# 如果敌人有 RigidBody 或者 CharacterBody 并且能被击退
				# If enemy can be knocked back
				if "velocity" in enemy:
					var dir = (enemy.global_position - global_position).normalized()
					var knockback_strength = (1.0 - (dist / radius)) * 20.0
					enemy.velocity += dir * knockback_strength
	
	queue_free()

# 闪光弹爆炸逻辑 Flashbang explosion logic
func _explode_flashbang():
	var radius = 12.0
	
	# 生成视觉效果 Create visual effect
	var flash_mesh = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	flash_mesh.mesh = sphere
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 1.0, 1.0)
	mat.emission_energy_multiplier = 5.0
	flash_mesh.material_override = mat
	
	get_tree().current_scene.add_child(flash_mesh)
	flash_mesh.global_position = global_position
	
	var tween = flash_mesh.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 1.2)
	tween.parallel().tween_property(flash_mesh, "scale", Vector3.ONE * 1.3, 1.2)
	tween.tween_callback(flash_mesh.queue_free)
	
	# 处理致盲 Apply blind effect
	var enemies = get_tree().get_nodes_in_group("Enemy")
	for enemy in enemies:
		if is_instance_valid(enemy):
			var dist = global_position.distance_to(enemy.global_position)
			if dist <= radius:
				if "is_flashbanged" in enemy:
					enemy.is_flashbanged = true
				if "flashbang_timer" in enemy:
					enemy.flashbang_timer = 4.0
	
	queue_free()

# 燃烧弹逻辑 Incendiary logic
func _explode_incendiary():
	var fire_zone = FireZone.new()
	get_tree().current_scene.add_child(fire_zone)
	fire_zone.global_position = global_position
	queue_free()

# 烟雾弹逻辑 Smoke logic
func _explode_smoke():
	var smoke_zone = SmokeZone.new()
	get_tree().current_scene.add_child(smoke_zone)
	smoke_zone.global_position = global_position
	queue_free()

# ==========================================
# 内部类：燃烧区域 Fire Zone Inner Class
# ==========================================
class FireZone extends Node3D:
	var area: Area3D
	var lifetime: float = 6.0
	var damage_per_sec: float = 12.0
	var radius: float = 5.0
	
	func _ready():
		# 创建区域 Create area
		area = Area3D.new()
		var collision = CollisionShape3D.new()
		var shape = SphereShape3D.new()
		shape.radius = radius
		collision.shape = shape
		area.add_child(collision)
		add_child(area)
		
		# 创建视觉效果 Create visual effect
		var visual = MeshInstance3D.new()
		var mesh = SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 0.5
		visual.mesh = mesh
		
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.4, 0.0, 0.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.3, 0.0)
		visual.material_override = mat
		add_child(visual)
		
		# 生命周期计时器 Lifetime timer
		var timer = Timer.new()
		timer.one_shot = true
		timer.timeout.connect(queue_free)
		add_child(timer)
		timer.start(lifetime)
		
		# 淡出动画 Fade out animation
		var tween = create_tween()
		tween.tween_interval(lifetime - 1.0)
		tween.tween_property(mat, "albedo_color:a", 0.0, 1.0)
		
	func _process(delta):
		# 持续造成伤害 Apply continuous damage
		var bodies = area.get_overlapping_bodies()
		for body in bodies:
			if body.is_in_group("Enemy") and body.has_method("take_damage"):
				body.take_damage(damage_per_sec * delta, "fire", null)

# ==========================================
# 内部类：烟雾区域 Smoke Zone Inner Class
# ==========================================
class SmokeZone extends Node3D:
	var area: Area3D
	var lifetime: float = 10.0
	var radius: float = 7.0
	
	func _ready():
		# 创建区域 Create area
		area = Area3D.new()
		var collision = CollisionShape3D.new()
		var shape = SphereShape3D.new()
		shape.radius = radius
		collision.shape = shape
		area.add_child(collision)
		add_child(area)
		
		# 创建视觉效果 Create visual effect
		var visual = MeshInstance3D.new()
		var sphere = SphereMesh.new()
		sphere.radius = radius
		sphere.height = radius * 2
		visual.mesh = sphere
		
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.5, 0.5, 0.8)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		visual.material_override = mat
		add_child(visual)
		
		# 生命周期计时器 Lifetime timer
		var timer = Timer.new()
		timer.one_shot = true
		timer.timeout.connect(queue_free)
		add_child(timer)
		timer.start(lifetime)
		
		# 淡入淡出动画 Fade in/out animation
		mat.albedo_color.a = 0.0
		var tween = create_tween()
		tween.tween_property(mat, "albedo_color:a", 0.8, 0.5)
		tween.tween_interval(lifetime - 1.5)
		tween.tween_property(mat, "albedo_color:a", 0.0, 1.0)
		
	func _process(_delta):
		# 消除敌人的视野/检测能力 Obscure enemy vision
		var bodies = area.get_overlapping_bodies()
		for body in bodies:
			if body.is_in_group("Enemy"):
				var ai = body.get_node_or_null("AIBehavior")
				if ai and "detection_progress" in ai:
					ai.detection_progress = 0.0
