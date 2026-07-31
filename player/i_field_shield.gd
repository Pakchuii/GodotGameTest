# ==========================================
# I立场护盾 I-Field Energy Shield
# ==========================================
# 长按 H 展开护盾，松开 H 自动收回。
# 展开时盾值不回复；收回后盾值持续恢复；
# 被敌人击碎过载后锁死，直到回满 100% 前不可再次使用。
extends Node3D
class_name IFieldShield

signal shield_broken
signal shield_deactivated

@export var max_shield_hp: float = 60.0
@export var recharge_rate: float = 20.0  # 回复速率 HP/s (解除时每秒回复 20点)

var shield_hp: float = 60.0
var is_active: bool = false
var is_shield_broken: bool = false
var player_ref: Node3D = null

var shield_mesh_instance: MeshInstance3D
var visual_tween: Tween
var time_passed: float = 0.0

func _ready() -> void:
	shield_hp = max_shield_hp
	_create_visuals()
	shield_mesh_instance.visible = false

func setup(player: Node3D) -> void:
	player_ref = player

func _physics_process(delta: float) -> void:
	# 跟踪玩家位置并抬高至腰胸质心 (1.0m 高度)
	if is_instance_valid(player_ref):
		global_position = player_ref.global_position + Vector3(0.0, 1.0, 0.0)

	if is_active:
		# 展开状态：盾值不回复，处理脉动视效
		time_passed += delta
		var scale_mod = 1.0 + sin(time_passed * 6.0) * 0.025
		if shield_mesh_instance:
			shield_mesh_instance.scale = Vector3.ONE * scale_mod
	else:
		# 解除/收回状态：盾值持续自动充能回复
		if shield_hp < max_shield_hp:
			shield_hp = minf(shield_hp + recharge_rate * delta, max_shield_hp)
			if is_shield_broken and shield_hp >= max_shield_hp:
				# 回满 100% 后解除过载锁死！
				is_shield_broken = false
				shield_hp = max_shield_hp

func is_ready() -> bool:
	return not is_shield_broken and shield_hp > 0.0

func activate() -> bool:
	if is_shield_broken or shield_hp <= 0.0:
		return false
		
	is_active = true
	shield_mesh_instance.visible = true
	time_passed = 0.0
	
	if shield_mesh_instance.material_override:
		if shield_mesh_instance.material_override is StandardMaterial3D:
			var mat = shield_mesh_instance.material_override as StandardMaterial3D
			mat.albedo_color.a = 0.18
		elif shield_mesh_instance.material_override is ShaderMaterial:
			var mat = shield_mesh_instance.material_override as ShaderMaterial
			mat.set_shader_parameter("shield_color", Color(0.1, 0.85, 1.0, 0.8))
		
	shield_mesh_instance.scale = Vector3.ZERO
	if visual_tween and visual_tween.is_valid():
		visual_tween.kill()
	visual_tween = create_tween()
	visual_tween.tween_property(shield_mesh_instance, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_SPRING)
	return true

func deactivate() -> void:
	if not is_active:
		return
		
	is_active = false
	shield_mesh_instance.visible = false
	emit_signal("shield_deactivated")

func absorb_damage(amount: float) -> float:
	if not is_active:
		return amount
		
	shield_hp -= amount
	_play_hit_effect()
	
	if shield_hp <= 0.0:
		var overflow = abs(shield_hp)
		shield_hp = 0.0
		_break_shield()
		return overflow
		
	return 0.0

func _break_shield() -> void:
	is_active = false
	is_shield_broken = true
	
	if visual_tween and visual_tween.is_valid():
		visual_tween.kill()
	visual_tween = create_tween()
	visual_tween.tween_property(shield_mesh_instance, "scale", Vector3.ONE * 1.4, 0.15)
	if shield_mesh_instance.material_override:
		if shield_mesh_instance.material_override is StandardMaterial3D:
			var mat = shield_mesh_instance.material_override as StandardMaterial3D
			visual_tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.15)
	visual_tween.tween_callback(func(): shield_mesh_instance.visible = false)
	
	emit_signal("shield_broken")

func _create_visuals() -> void:
	var sphere = SphereMesh.new()
	sphere.radius = 1.6
	sphere.height = 3.2
	
	shield_mesh_instance = MeshInstance3D.new()
	shield_mesh_instance.mesh = sphere
	
	var hex_shader = load("res://shader/hex_shield.gdshader")
	if hex_shader:
		var mat = ShaderMaterial.new()
		mat.shader = hex_shader
		mat.set_shader_parameter("shield_color", Color(0.1, 0.85, 1.0, 0.8))
		mat.set_shader_parameter("edge_color", Color(0.4, 0.95, 1.0, 1.0))
		mat.set_shader_parameter("hex_scale", 18.0)
		shield_mesh_instance.material_override = mat
	else:
		var mat = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.2, 0.8, 1.0, 0.18)
		mat.emission_enabled = true
		mat.emission = Color(0.2, 0.8, 1.0)
		mat.emission_energy_multiplier = 1.8
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		shield_mesh_instance.material_override = mat
	
	add_child(shield_mesh_instance)

func _play_hit_effect() -> void:
	if not shield_mesh_instance or not shield_mesh_instance.material_override:
		return
	if visual_tween and visual_tween.is_valid():
		visual_tween.kill()
	
	if shield_mesh_instance.material_override is StandardMaterial3D:
		var mat = shield_mesh_instance.material_override as StandardMaterial3D
		mat.albedo_color.a = 0.5
		visual_tween = create_tween()
		visual_tween.tween_property(mat, "albedo_color:a", 0.18, 0.25)
	elif shield_mesh_instance.material_override is ShaderMaterial:
		var mat = shield_mesh_instance.material_override as ShaderMaterial
		mat.set_shader_parameter("shield_color", Color(0.4, 0.95, 1.0, 0.95))
		visual_tween = create_tween()
		visual_tween.tween_method(func(v): mat.set_shader_parameter("shield_color", v), Color(0.4, 0.95, 1.0, 0.95), Color(0.1, 0.85, 1.0, 0.8), 0.25)
