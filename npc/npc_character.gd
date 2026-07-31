extends CharacterBody3D

@export var npc_name: String = "废土机械师 埃里克"
@export var npc_title: String = "【高级军火专家】"
@export var model_path: String = "res://external_assets/kenney_mini-characters/Models/FBX format/character-male-f.fbx"
@export var accent_color: Color = Color(0.2, 0.8, 1.0)

@export_multiline var initial_greeting: String = "喂，朋友！在这片辐射废土上能活着走到这儿可不容易。需要升级装备，还是来接几条猎杀悬赏？"

@export var dialogue_options: Array[Dictionary] = [
	{
		"text": "1. [悬赏任务] 接取『☠️ 狂暴铁锤』黑市斩首悬赏！",
		"response": "正好！东边据点有一群掠夺者突击兵由『狂暴铁锤』带领。干掉他，这箱重型弹药和 500 盖子就是你的！",
		"action": "quest_bounty_boss"
	},
	{
		"text": "2. [抉择：武力清洗] 绝不向掠夺者妥协，强攻清洗据点！（埃里克赞同）",
		"response": "好样的！废土上唯有子弹才是真理！拿上这个，清洗成功后我给你大师级改装 6 折大优惠！",
		"action": "choice_force_clean"
	},
	{
		"text": "3. [抉择：科技检定 50+] 利用高科技属性黑入敌方控制台，和平解决！",
		"response": "什么？！你居然懂旧时代的高能终端指令？太不可思议了！如果真能无痛拿回数据，我双倍经验奉上！",
		"action": "choice_tech_hack"
	},
	{
		"text": "4. [改装] 打开兵工厂武器改装与升阶台（消耗金币提升威力与射速）。",
		"response": "没问题！我的车间设备齐全。选好你想强化的枪械指标吧！",
		"action": "open_upgrade_bench"
	},
	{
		"text": "5. [离开] 我得先走了，保持警惕。",
		"response": "祝你好运，荒野猎人。保持枪管冰凉！",
		"action": "close"
	}
]

@onready var label_3d: Label3D = Label3D.new()
@onready var camera_focus_point: Marker3D = Marker3D.new()

var is_player_nearby: bool = false
var model_node: Node3D = null

func _ready():
	add_to_group("NPC")
	_setup_model()
	_setup_floating_label()
	_setup_interaction_area()
	_setup_camera_marker()

func _setup_model():
	if ResourceLoader.exists(model_path):
		var scene = load(model_path)
		if scene:
			model_node = scene.instantiate()
			add_child(model_node)
			model_node.scale = Vector3(1.8, 1.8, 1.8)
			model_node.rotation.y = PI
			
			var mat = StandardMaterial3D.new()
			mat.albedo_color = accent_color
			mat.roughness = 0.4
			var mesh = model_node.find_child("*Mesh*", true, false)
			if mesh:
				mesh.material_override = mat

func _setup_floating_label():
	label_3d.name = "FloatingLabel"
	label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_3d.position = Vector3(0, 2.3, 0)
	label_3d.text = npc_title + "\n" + npc_name + "\n[按 E 对话]"
	label_3d.font_size = 28
	label_3d.outline_size = 6
	label_3d.modulate = Color(1.0, 0.9, 0.5)
	add_child(label_3d)

func _setup_interaction_area():
	var area = Area3D.new()
	area.name = "InteractionArea"
	var col = CollisionShape3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 3.5
	col.shape = sphere
	area.add_child(col)
	add_child(area)
	
	area.body_entered.connect(func(body):
		if body.name == "Player":
			is_player_nearby = true
			label_3d.modulate = Color(0.2, 1.0, 0.4)
			if body.has_method("set_interactable_npc"):
				body.set_interactable_npc(self)
	)
	
	area.body_exited.connect(func(body):
		if body.name == "Player":
			is_player_nearby = false
			label_3d.modulate = Color(1.0, 0.9, 0.5)
			if body.has_method("set_interactable_npc"):
				body.set_interactable_npc(null)
	)

func _setup_camera_marker():
	camera_focus_point.name = "CameraFocusPoint"
	camera_focus_point.position = Vector3(0.6, 1.6, 1.8) # Slightly offset in front of face
	add_child(camera_focus_point)

func interact(player_node: Node):
	var dialogue_ui = get_tree().current_scene.get_node_or_null("UI/DialogueUI")
	if dialogue_ui and dialogue_ui.has_method("start_dialogue"):
		dialogue_ui.start_dialogue(self, player_node)
