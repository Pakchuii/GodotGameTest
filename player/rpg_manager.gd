extends Node

signal xp_changed(current_xp, xp_to_next)
signal level_up(new_level, points_gained)
signal stats_changed()
signal inventory_changed()
signal quest_updated(quest_id)
signal style_changed(rank, points)

var player_level: int = 1
var current_xp: int = 0
var xp_to_next_level: int = 100
var stat_points: int = 5
var gold: int = 250

# Core RPG Attributes
var str_stat: int = 10 # Strength
var agi_stat: int = 10 # Agility
var tec_stat: int = 10 # Technique
var vit_stat: int = 10 # Vitality

# Inventory Items
var inventory: Array = [
	{"id": "nano_medkit", "name": "纳米医疗包", "type": "heal", "value": 50, "count": 3, "icon": "💊", "desc": "基础治疗效果"},
	{"id": "shield_battery", "name": "战术护盾电池", "type": "shield", "value": 40, "count": 2, "icon": "🔋", "desc": "战术护盾电池补给"},
	{"id": "ammo_pack", "name": "重型备用弹药箱", "type": "ammo", "value": 60, "count": 2, "icon": "📦", "desc": "备用弹药补充"}
]

# Quests System
var active_quests: Dictionary = {
	"bounty_melee": {
		"title": "废土威胁：近战突击兵清除",
		"desc": "消灭 5 个近战突击兵敌人",
		"target_count": 5,
		"current_count": 0,
		"reward_xp": 250,
		"reward_gold": 200,
		"completed": false,
		"claimed": false
	}
}

# DMC / Ultrakill Style Meter System
var style_points: float = 0.0
var style_rank: String = "D"
var no_action_timer: float = 0.0
var last_action_type: String = ""
var repeat_action_count: int = 0

const STYLE_RANKS = ["D", "C", "B", "A", "S", "SS", "SSS"]
const STYLE_THRESHOLDS = [0, 35, 85, 170, 300, 500, 750] # Fast & satisfying progression!

func _process(delta: float):
	if style_points > 0.0:
		no_action_timer += delta
		if no_action_timer >= 3.5:
			style_points = maxf(0.0, style_points - delta * 25.0)
			_update_style_rank()

func add_xp(amount: int):
	current_xp += amount
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		player_level += 1
		stat_points += 3
		xp_to_next_level = int(xp_to_next_level * 1.35)
		level_up.emit(player_level, 3)
	xp_changed.emit(current_xp, xp_to_next_level)

func allocate_stat(stat_type: String) -> bool:
	if stat_points <= 0:
		return false
	match stat_type:
		"str": str_stat += 1
		"agi": agi_stat += 1
		"tec": tec_stat += 1
		"vit": vit_stat += 1
		_: return false
	stat_points -= 1
	stats_changed.emit()
	return true

# Derived RPG Buff Calculations
func get_damage_multiplier() -> float: return 1.0 + (str_stat - 10) * 0.035
func get_crit_chance() -> float: return clampf(0.05 + (tec_stat - 10) * 0.015, 0.05, 0.75)
func get_crit_damage_multiplier() -> float: return 1.5 + (tec_stat - 10) * 0.04
func get_speed_multiplier() -> float: return 1.0 + (agi_stat - 10) * 0.02
func get_stamina_regen_multiplier() -> float: return 1.0 + (agi_stat - 10) * 0.04
func get_max_hp_bonus() -> int: return (vit_stat - 10) * 12
func get_shield_cap_bonus() -> float: return (str_stat - 10) * 8.0

func notify_enemy_killed(enemy_type: String = ""):
	for q_id in active_quests:
		var q = active_quests[q_id]
		if not q["completed"] and q_id == "bounty_melee":
			q["current_count"] += 1
			if q["current_count"] >= q["target_count"]:
				q["completed"] = true
				add_xp(q["reward_xp"])
				gold += q["reward_gold"]
			quest_updated.emit(q_id)

# Item Management System
func add_item(item_id: String, name: String, type: String, value: float, count: int = 1, icon: String = "🎒", desc: String = ""):
	for item in inventory:
		if item["id"] == item_id:
			item["count"] += count
			inventory_changed.emit()
			return
	inventory.append({
		"id": item_id, "name": name, "type": type, "value": value, "count": count, "icon": icon, "desc": desc
	})
	inventory_changed.emit()

func use_item(index: int, player_node: Node) -> bool:
	if index < 0 or index >= inventory.size():
		return false
		
	var item = inventory[index]
	if item["count"] <= 0:
		return false
		
	var used_success = false
	if not player_node:
		var main = get_tree().current_scene
		player_node = main.find_child("Player", true, false) if main else null
		if not player_node:
			player_node = get_tree().get_first_node_in_group("player")

	match item["type"]:
		"heal":
			if player_node and player_node.has_method("heal"):
				var heal_mult = player_node.get("medkit_healing_mult") if player_node.get("medkit_healing_mult") != null else 1.0
				player_node.heal(int(item["value"] * heal_mult))
				used_success = true
		"shield":
			if player_node and "gauntlet_shield" in player_node:
				player_node.gauntlet_shield = minf(player_node.gauntlet_shield + item["value"], 150.0)
				if player_node.has_method("show_status_indicator"):
					player_node.show_status_indicator("🔋 战术护盾增加 +%d 点" % item["value"], Color(0.3, 0.85, 1.0))
				used_success = true
		"ammo":
			if player_node and player_node.has_method("refill_all_reserve_ammo"):
				player_node.refill_all_reserve_ammo()
				used_success = true
		"buff":
			if player_node and player_node.has_method("apply_adrenaline_buff"):
				player_node.apply_adrenaline_buff(item["value"], 12.0)
				used_success = true

	if used_success:
		item["count"] -= 1
		if item["count"] <= 0:
			inventory.remove_at(index)
		inventory_changed.emit()
		return true
	return false

# DMC Style Points System with Repetition Penalty & Escalation
func add_style_points(pts: float, action_name: String = "kill"):
	no_action_timer = 0.0
	var mult = 1.4
	if action_name != last_action_type:
		last_action_type = action_name
		mult = 2.0 # Huge bonus for move variety!

	style_points = minf(1000.0, style_points + pts * mult)
	_update_style_rank()

func _update_style_rank():
	var new_rank = "D"
	for i in range(STYLE_THRESHOLDS.size() - 1, -1, -1):
		if style_points >= STYLE_THRESHOLDS[i]:
			new_rank = STYLE_RANKS[i]
			break
	if new_rank != style_rank or style_points > 0.0:
		style_rank = new_rank
		style_changed.emit(style_rank, style_points)
