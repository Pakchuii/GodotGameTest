extends Node

# Global Dynamic Quest & Fallout-Style Choice Manager
signal quest_accepted(quest_id: String)
signal quest_updated(quest_id: String, current_step: int, progress: String)
signal quest_completed(quest_id: String, reward_caps: int, xp: int)

var active_quests: Dictionary = {}
var completed_quests: Array = []

var quests: Dictionary = {
	"quest_bounty_boss": {
		"id": "quest_bounty_boss",
		"title": "☠️ [悬赏斩首] 狂暴铁锤",
		"giver": "废土机械师 埃里克",
		"desc": "在郊区废墟深处清除具名精英 Boss『狂暴铁锤』。",
		"steps": [
			{"text": "前往东区据点废墟", "completed": false},
			{"text": "击杀精英 Boss『狂暴铁锤』 (0/1)", "completed": false}
		],
		"reward_caps": 500,
		"reward_xp": 250,
		"status": "available"
	},
	"quest_uplink_hack": {
		"id": "quest_uplink_hack",
		"title": "📡 [终端黑客] 赛博高楼入侵",
		"giver": "黑市情报商 维克多",
		"desc": "利用钩爪登顶赛博高楼启动黑客终端，防守赶来的敌堵截。",
		"steps": [
			{"text": "利用战术钩爪登顶高楼终端", "completed": false},
			{"text": "防守入侵 45 秒 (0/45s)", "completed": false}
		],
		"reward_caps": 400,
		"reward_xp": 200,
		"status": "available"
	},
	"quest_scavenge_battery": {
		"id": "quest_scavenge_battery",
		"title": "📦 [战术搜集] 高能电池回收",
		"giver": "狂热医生 诺瓦博士",
		"desc": "搜集 5 个高能电容电池用以制作基因突变血清。",
		"steps": [
			{"text": "搜集高能电容电池 (0/5)", "completed": false}
		],
		"reward_caps": 300,
		"reward_xp": 150,
		"status": "available"
	}
}

func accept_quest(quest_id: String) -> bool:
	if quests.has(quest_id):
		var q = quests[quest_id]
		q["status"] = "active"
		active_quests[quest_id] = q
		emit_signal("quest_accepted", quest_id)
		
		var bus = get_node_or_null("/root/EventBus")
		if bus:
			bus.emit_signal("status_message", "📜 已接取任务：" + q["title"], Color(1.0, 0.85, 0.2))
		return true
	return false

func complete_quest_with_choice(quest_id: String, choice_id: String, player_ref: Node):
	if active_quests.has(quest_id):
		var q = active_quests[quest_id]
		q["status"] = "completed"
		active_quests.erase(quest_id)
		completed_quests.append(quest_id)
		
		var caps = q["reward_caps"]
		var xp = q["reward_xp"]
		
		# Process Fallout Choice Modifiers
		match choice_id:
			"force_clean": # 武力清洗
				caps += 150
				if player_ref and player_ref.has_method("show_status_indicator"):
					player_ref.show_status_indicator("⚔️ [武力清洗] 获得 埃里克大师级改装 6 折特权！", Color(1.0, 0.85, 0.2))
			"cooperate": # 暗中合作
				caps += 300
				if player_ref and player_ref.has_method("show_status_indicator"):
					player_ref.show_status_indicator("🤝 [暗中合作] 获得 黑市限定【脉冲轨道炮】！", Color(0.2, 0.9, 1.0))
			"tech_hack": # 科技/魅力检定 50+
				caps += 200
				xp += 200
				if player_ref and player_ref.has_method("show_status_indicator"):
					player_ref.show_status_indicator("💡 [科技检定 50+] 完美和平解决！经验双倍 + 战术卡牌强化点！", Color(0.3, 1.0, 0.4))
					
		# Give Rewards to RPG Manager
		var rpg_mgr = get_node_or_null("/root/RpgManager")
		if rpg_mgr:
			rpg_mgr.player_gold += caps
			rpg_mgr.add_xp(xp)
			
		emit_signal("quest_completed", quest_id, caps, xp)
