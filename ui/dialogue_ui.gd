extends Control

var current_npc: Node = null
var player_ref: Node = null
var is_active: bool = false

var npc_name_label: Label
var dialogue_text_label: Label
var options_container: VBoxContainer

var full_text: String = ""
var visible_chars: int = 0
var typewriter_timer: float = 0.0
const TYPEWRITER_SPEED: float = 0.025

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	_build_dialogue_layout()

func _process(delta):
	if is_active and visible_chars < full_text.length():
		typewriter_timer += delta
		if typewriter_timer >= TYPEWRITER_SPEED:
			typewriter_timer = 0.0
			visible_chars += 1
			dialogue_text_label.text = full_text.substr(0, visible_chars)

func start_dialogue(npc_node: Node, player_node: Node):
	current_npc = npc_node
	player_ref = player_node
	is_active = true
	visible = true
	
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	# Camera FOV zoom in & smooth look at NPC
	if player_ref and is_instance_valid(player_ref):
		var target_look = Vector3(current_npc.global_position.x, player_ref.global_position.y, current_npc.global_position.z)
		player_ref.look_at(target_look, Vector3.UP)
		if "camera" in player_ref and player_ref.camera:
			var tw = create_tween()
			tw.tween_property(player_ref.camera, "fov", 52.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	if "npc_name" in current_npc and "npc_title" in current_npc:
		npc_name_label.text = "✦ " + current_npc.npc_title + " " + current_npc.npc_name
	else:
		npc_name_label.text = "✦ 废土居民"
		
	set_dialogue_text(current_npc.initial_greeting)
	_populate_options(current_npc.dialogue_options)

func set_dialogue_text(text: String):
	full_text = text
	visible_chars = 0
	dialogue_text_label.text = ""

func _populate_options(options: Array):
	for child in options_container.get_children():
		child.queue_free()
		
	for opt in options:
		var btn = Button.new()
		btn.text = opt["text"]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size.y = 36
		
		var action_name = opt["action"]
		var resp_text = opt["response"]
		
		btn.pressed.connect(func():
			_handle_option_click(action_name, resp_text)
		)
		options_container.add_child(btn)

func _handle_option_click(action: String, response: String):
	var rpg_mgr = get_node_or_null("/root/RpgManager")
	
	match action:
		"reset_dialogue":
			set_dialogue_text(current_npc.initial_greeting)
			_populate_options(current_npc.dialogue_options)
			return
		"quest_bounty_boss", "quest_bounty_melee":
			set_dialogue_text(response)
			var q_mgr = get_node_or_null("/root/QuestManager")
			if q_mgr:
				q_mgr.accept_quest("quest_bounty_boss")
			elif player_ref and player_ref.has_method("show_status_indicator"):
				player_ref.show_status_indicator("📜 已接取黑市斩首悬赏：清除精英 Boss『狂暴铁锤』", Color(1.0, 0.85, 0.2))
		"choice_force_clean":
			set_dialogue_text(response)
			var q_mgr = get_node_or_null("/root/QuestManager")
			if q_mgr:
				q_mgr.complete_quest_with_choice("quest_bounty_boss", "force_clean", player_ref)
		"choice_tech_hack":
			set_dialogue_text(response)
			var q_mgr = get_node_or_null("/root/QuestManager")
			if q_mgr:
				q_mgr.complete_quest_with_choice("quest_bounty_boss", "tech_hack", player_ref)
		"open_upgrade_bench":
			close_dialogue()
			if rpg_mgr and "gold" in rpg_mgr:
				rpg_mgr.gold += 250
			if player_ref and is_instance_valid(player_ref):
				if player_ref.has_method("show_status_indicator"):
					player_ref.show_status_indicator("🛠️ 已接入兵工厂！获赠资助 250 盖子，按 [I / B] 可随时打开战术加点终端", Color(1.0, 0.85, 0.2))
				if player_ref.has_method("play_sound"):
					player_ref.play_sound("metalClick", 1.2, 1.4, 3.0)
				if player_ref.has_method("toggle_inventory_menu"):
					player_ref.toggle_inventory_menu()
			return
		"give_starter_pack":
			set_dialogue_text(response)
			if rpg_mgr:
				rpg_mgr.add_item("nano_medkit", "纳米医疗包", "heal", 50, 2, "💊", "恢复 50 HP")
				rpg_mgr.add_item("shield_battery", "战术护盾电池", "shield", 40, 2, "🔋", "恢复 40 护盾")
				if player_ref and player_ref.has_method("show_status_indicator"):
					player_ref.show_status_indicator("🎒 获得新手资助礼包！", Color(0.3, 1.0, 0.5))
		"close":
			close_dialogue()
			return
		_:
			set_dialogue_text(response)
			
	# Update options after click to allow exit or continuation
	_populate_options([
		{
			"text": "返回其他问题...",
			"response": current_npc.initial_greeting,
			"action": "reset_dialogue"
		},
		{
			"text": "再见（结束对话）",
			"response": "再见！",
			"action": "close"
		}
	])

func close_dialogue():
	is_active = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	# Smooth camera FOV zoom out
	if player_ref and is_instance_valid(player_ref):
		if "camera" in player_ref and player_ref.camera:
			var tw = create_tween()
			tw.tween_property(player_ref.camera, "fov", 75.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _build_dialogue_layout():
	anchors_preset = Control.PRESET_FULL_RECT
	anchor_right = 1.0
	anchor_bottom = 1.0
	
	# Bottom Dialogue Box Container (Fallout Pip-Boy / Terminal style)
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(850, 240)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.anchor_left = 0.5
	panel.anchor_top = 1.0
	panel.anchor_right = 0.5
	panel.anchor_bottom = 1.0
	panel.offset_left = -425
	panel.offset_top = -260
	panel.offset_right = 425
	panel.offset_bottom = -20
	
	var dial_sb = StyleBoxFlat.new()
	dial_sb.bg_color = Color(0.03, 0.05, 0.08, 0.96)
	dial_sb.border_width_left = 2
	dial_sb.border_width_top = 2
	dial_sb.border_width_right = 2
	dial_sb.border_width_bottom = 2
	dial_sb.border_color = Color(0.2, 0.85, 1.0, 0.8)
	dial_sb.corner_radius_top_left = 8
	dial_sb.corner_radius_top_right = 8
	dial_sb.corner_radius_bottom_left = 8
	dial_sb.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", dial_sb)
	add_child(panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	
	var vbox = VBoxContainer.new()
	margin.add_child(vbox)
	
	npc_name_label = Label.new()
	npc_name_label.text = "✦ 废土 NPC"
	npc_name_label.modulate = Color(0.2, 0.85, 1.0)
	vbox.add_child(npc_name_label)
	
	vbox.add_child(HSeparator.new())
	
	var content_hbox = HBoxContainer.new()
	content_hbox.size_flags_vertical = SIZE_EXPAND_FILL
	vbox.add_child(content_hbox)
	
	# Dialogue Text Label (Left side)
	dialogue_text_label = Label.new()
	dialogue_text_label.custom_minimum_size.x = 420
	dialogue_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text_label.size_flags_vertical = SIZE_EXPAND_FILL
	content_hbox.add_child(dialogue_text_label)
	
	content_hbox.add_child(VSeparator.new())
	
	# Multi-choice Options List (Right side)
	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	content_hbox.add_child(scroll)
	
	options_container = VBoxContainer.new()
	options_container.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(options_container)
