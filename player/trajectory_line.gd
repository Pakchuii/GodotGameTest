# ==========================================
# 投掷物 3D 抛物线与落点预览轨迹线
# 3D Throwable Trajectory Arc & Landing Marker
# ==========================================
extends Node3D

var line_mesh_instance: MeshInstance3D = null
var landing_marker: MeshInstance3D = null
var immediate_mesh: ImmediateMesh = null
var line_material: StandardMaterial3D = null

const POINT_COUNT: int = 30
const TIME_STEP: float = 0.05

func _ready():
	_setup_visuals()
	hide_trajectory()

func _setup_visuals():
	# 抛物线 ImmediateMesh Line
	immediate_mesh = ImmediateMesh.new()
	line_material = StandardMaterial3D.new()
	line_material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	line_material.albedo_color = Color(0.2, 0.9, 1.0, 0.9)
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_material.emission_enabled = true
	line_material.emission = Color(0.2, 0.85, 1.0)
	line_material.emission_energy_multiplier = 2.0
	line_material.no_depth_test = true
	
	line_mesh_instance = MeshInstance3D.new()
	line_mesh_instance.mesh = immediate_mesh
	line_mesh_instance.material_override = line_material
	add_child(line_mesh_instance)
	
	# 地面落点光圈 Landing Marker Ring
	landing_marker = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.6
	torus.outer_radius = 0.8
	landing_marker.mesh = torus
	
	var marker_mat = StandardMaterial3D.new()
	marker_mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	marker_mat.albedo_color = Color(0.2, 0.95, 1.0, 0.85)
	marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_mat.emission_enabled = true
	marker_mat.emission = Color(0.2, 0.95, 1.0)
	marker_mat.emission_energy_multiplier = 2.5
	marker_mat.no_depth_test = true
	landing_marker.material_override = marker_mat
	add_child(landing_marker)

func update_trajectory(start_pos: Vector3, throw_dir: Vector3, throw_force: float, gravity: float = 9.8, space_state: PhysicsDirectSpaceState3D = null):
	visible = true
	if not immediate_mesh:
		return
		
	immediate_mesh.clear_surfaces()
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, line_material)
	
	var vel = throw_dir * throw_force
	var current_pos = start_pos
	var landing_pos = start_pos
	var landing_normal = Vector3.UP
	var hit_found = false
	
	for i in range(POINT_COUNT):
		var next_pos = current_pos + vel * TIME_STEP + Vector3(0, -0.5 * gravity * TIME_STEP * TIME_STEP, 0)
		vel.y -= gravity * TIME_STEP
		
		# 转换到局部坐标存入 ImmediateMesh
		var local_p1 = global_transform.inverse() * current_pos
		immediate_mesh.surface_add_vertex(local_p1)
		
		# 碰撞求交 Raycast check
		if not hit_found and space_state:
			var query = PhysicsRayQueryParameters3D.create(current_pos, next_pos)
			query.collision_mask = 1  # 环境地形/物体
			var result = space_state.intersect_ray(query)
			if result:
				landing_pos = result.position
				landing_normal = result.normal
				hit_found = true
				var local_hit = global_transform.inverse() * landing_pos
				immediate_mesh.surface_add_vertex(local_hit)
				break
				
		current_pos = next_pos
		
	immediate_mesh.surface_end()
	
	# 更新落点光圈逻辑 Update landing marker
	if landing_marker:
		if hit_found:
			landing_marker.visible = true
			landing_marker.global_position = landing_pos + landing_normal * 0.05
			if landing_normal.cross(Vector3.UP).length() > 0.001:
				landing_marker.look_at(landing_pos + landing_normal, Vector3.UP)
		else:
			landing_marker.visible = false

func hide_trajectory():
	visible = false
	if landing_marker:
		landing_marker.visible = false
