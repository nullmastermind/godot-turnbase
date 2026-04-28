extends RefCounted

var effect_type: String = "heal"
var display_name: String = "Potion"
var description: String = "Restore HP."
var amount: int = 1
var cell: Vector2i = Vector2i.ZERO
var world_position: Vector2 = Vector2.ZERO


static func create(effect: String, spawn_cell: Vector2i, floor_number: int, spawn_world_position: Vector2) -> RefCounted:
	var item := new()
	item.effect_type = effect
	item.cell = spawn_cell
	item.world_position = spawn_world_position
	var floor_bonus: int = max(0, floor_number - 1)
	match effect:
		"max_hp":
			item.display_name = "Vital Seed"
			item.description = "+2 Max HP and heal 2."
			item.amount = 2
		"attack":
			item.display_name = "Whetstone"
			item.description = "+1 Attack."
			item.amount = 1
		"defense":
			item.display_name = "Iron Bark"
			item.description = "+1 Defense."
			item.amount = 1
		"move_range":
			item.display_name = "Swift Leaf"
			item.description = "+1 Move Range."
			item.amount = 1
		_:
			item.effect_type = "heal"
			item.display_name = "Potion"
			item.description = "Restore HP."
			item.amount = 4 + floori(floor_bonus / 2.0)
	return item


func apply_to(player_stats: Dictionary) -> String:
	match effect_type:
		"max_hp":
			player_stats["max_hp"] = max(1, int(player_stats["max_hp"]) + amount)
			player_stats["hp"] = min(int(player_stats["max_hp"]), int(player_stats["hp"]) + amount)
			return "%s: max HP increased." % display_name
		"attack":
			player_stats["attack"] = max(1, int(player_stats["attack"]) + amount)
			return "%s: attack increased." % display_name
		"defense":
			player_stats["defense"] = max(0, int(player_stats["defense"]) + amount)
			return "%s: defense increased." % display_name
		"move_range":
			player_stats["move_range"] = clampi(int(player_stats["move_range"]) + amount, 1, 8)
			return "%s: movement increased." % display_name
		_:
			player_stats["hp"] = clampi(int(player_stats["hp"]) + amount, 0, int(player_stats["max_hp"]))
			return "%s: restored %d HP." % [display_name, amount]
