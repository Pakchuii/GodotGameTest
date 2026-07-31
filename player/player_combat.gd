extends Node

# Player Combat, Weapon Inventory & Fire Control System
var player: CharacterBody3D = null

enum Weapon { RIFLE, PISTOL, SNIPER, SHOTGUN, GREATSWORD, KNIFE, GAUNTLET }

var current_slot: int = 0
var weapon_slots: Array = [Weapon.RIFLE, Weapon.PISTOL, Weapon.KNIFE]

var weapons: Dictionary = {
	Weapon.RIFLE: {
		"name": "RIFLE",
		"damage": 12,
		"ammo": 30,
		"max_ammo": 30,
		"reserve_ammo": 90,
		"fire_rate": 0.1,
		"reload_time": 1.2,
		"is_auto": true,
		"recoil_pitch": 0.015,
		"recoil_yaw": 0.008,
		"ads_fov": 45.0,
		"crit_chance": 0.05
	},
	Weapon.PISTOL: {
		"name": "PISTOL",
		"damage": 18,
		"ammo": 12,
		"max_ammo": 12,
		"reserve_ammo": 48,
		"fire_rate": 0.18,
		"reload_time": 0.9,
		"is_auto": false,
		"recoil_pitch": 0.02,
		"recoil_yaw": 0.01,
		"ads_fov": 50.0,
		"crit_chance": 0.08
	},
	Weapon.SNIPER: {
		"name": "SNIPER",
		"damage": 85,
		"ammo": 5,
		"max_ammo": 5,
		"reserve_ammo": 20,
		"fire_rate": 0.9,
		"reload_time": 2.2,
		"is_auto": false,
		"recoil_pitch": 0.06,
		"recoil_yaw": 0.02,
		"ads_fov": 22.0,
		"crit_chance": 0.25
	},
	Weapon.SHOTGUN: {
		"name": "SHOTGUN",
		"damage": 10,
		"ammo": 6,
		"max_ammo": 6,
		"reserve_ammo": 24,
		"fire_rate": 0.65,
		"reload_time": 1.8,
		"is_auto": false,
		"recoil_pitch": 0.05,
		"recoil_yaw": 0.03,
		"ads_fov": 55.0,
		"crit_chance": 0.05
	},
	Weapon.KNIFE: {
		"name": "KNIFE",
		"damage": 25,
		"ammo": 0,
		"max_ammo": 0,
		"reserve_ammo": 0,
		"fire_rate": 0.35,
		"reload_time": 0.0,
		"is_auto": false,
		"recoil_pitch": 0.0,
		"recoil_yaw": 0.0,
		"ads_fov": 75.0,
		"crit_chance": 0.15
	},
	Weapon.GREATSWORD: {
		"name": "GREATSWORD",
		"damage": 55,
		"ammo": 0,
		"max_ammo": 0,
		"reserve_ammo": 0,
		"fire_rate": 0.8,
		"reload_time": 0.0,
		"is_auto": false,
		"recoil_pitch": 0.0,
		"recoil_yaw": 0.0,
		"ads_fov": 75.0,
		"crit_chance": 0.10
	},
	Weapon.GAUNTLET: {
		"name": "GAUNTLET",
		"damage": 16,
		"ammo": 4,
		"max_ammo": 4,
		"reserve_ammo": 0,
		"fire_rate": 0.32,
		"reload_time": 0.0,
		"is_auto": false,
		"recoil_pitch": 0.02,
		"recoil_yaw": 0.01,
		"ads_fov": 75.0,
		"crit_chance": 0.10
	}
}

var fire_timer: float = 0.0
var is_reloading: bool = false
var reload_timer: float = 0.0

func setup(player_node: CharacterBody3D):
	player = player_node

func update_combat(delta: float):
	if fire_timer > 0.0:
		fire_timer -= delta
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0 and is_reloading:
			complete_reload()

func switch_slot(slot_idx: int):
	if slot_idx >= 0 and slot_idx < weapon_slots.size():
		current_slot = slot_idx
		is_reloading = false
		reload_timer = 0.0
		_notify_weapon_change()

func get_active_weapon_type() -> int:
	return weapon_slots[current_slot]

func get_active_weapon_data() -> Dictionary:
	var active_w = get_active_weapon_type()
	if active_w != -1 and weapons.has(active_w):
		return weapons[active_w]
	return {}

func _notify_weapon_change():
	var active_w = get_active_weapon_type()
	if active_w == -1:
		player.update_weapon_ui("UNARMED", 0, 0)
	else:
		var w_data = weapons[active_w]
		player.update_weapon_ui(w_data["name"], w_data["ammo"], w_data["reserve_ammo"])
		if player.visuals:
			player.visuals.update_weapon_mesh(active_w)

func complete_reload():
	var active_w = get_active_weapon_type()
	if active_w != -1:
		var w_data = weapons[active_w]
		var needed = w_data["max_ammo"] - w_data["ammo"]
		var transfer = min(needed, w_data["reserve_ammo"])
		w_data["ammo"] += transfer
		w_data["reserve_ammo"] -= transfer
	is_reloading = false
	player.play_sound("metalClick", 0.95, 1.05, 0.0)
	_notify_weapon_change()
