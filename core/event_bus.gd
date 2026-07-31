extends Node

# Global Decoupled Signal Event Bus
signal hp_changed(health: int, max_health: int)
signal stamina_momentum_changed(stamina: float, momentum: float)
signal weapon_changed(weapon_name: String, ammo: int, reserve_ammo: int)
signal level_up(player_level: int, stat_points: int)
signal status_message(text: String, color: Color)
signal quest_updated(quest_id: String)
signal style_updated(rank: String, points: float)
signal perk_selected(perk_id: String)
