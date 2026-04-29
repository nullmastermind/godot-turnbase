extends RefCounted

const ELITE_NONE := ""
const ELITE_SWIFT := "Swift"
const ELITE_FIERCE := "Fierce"
const ELITE_ARMORED := "Armored"
const ELITE_VITAL := "Vital"
const VALID_ELITE_MODIFIERS: Array[String] = [ELITE_SWIFT, ELITE_FIERCE, ELITE_ARMORED, ELITE_VITAL]

var enemy_type: String = "Grunt"
var display_name: String = "Grunt"
var elite_modifier: String = ELITE_NONE
var cell: Vector2i = Vector2i.ZERO
var world_position: Vector2 = Vector2.ZERO
var hp: int = 1
var max_hp: int = 1
var attack: int = 1
var defense: int = 0
var max_ap: int = 2
var ap: int = 2
var attack_ap_cost: int = 2
var aggro_range: int = 5
var flash_time: float = 0.0


static func create(type_name: String, spawn_cell: Vector2i, floor_number: int, spawn_world_position: Vector2, challenge_bonus: int = 0, elite_modifier_name: String = ELITE_NONE) -> RefCounted:
	var enemy := new()
	enemy.enemy_type = type_name
	enemy.cell = spawn_cell
	enemy.world_position = spawn_world_position
	var floor_bonus: int = max(0, floor_number - 1) + max(0, challenge_bonus)
	match type_name:
		"Brute":
			enemy.max_hp = 5 + floor_bonus
			enemy.attack = 3 + floori(floor_bonus / 3.0)
			enemy.defense = 1 + floori(floor_bonus / 4.0)
			enemy.max_ap = 2
			enemy.attack_ap_cost = 2
			enemy.aggro_range = 5
		"Scout":
			enemy.max_hp = 3 + floori(floor_bonus / 2.0)
			enemy.attack = 2 + floori(floor_bonus / 4.0)
			enemy.defense = 0
			enemy.max_ap = 3
			enemy.attack_ap_cost = 2
			enemy.aggro_range = 7
		"Raider":
			enemy.max_hp = 4 + floori(floor_bonus / 2.0)
			enemy.attack = 2 + floori(floor_bonus / 3.0)
			enemy.defense = 0
			enemy.max_ap = 4
			enemy.attack_ap_cost = 2
			enemy.aggro_range = 7
		_:
			enemy.enemy_type = "Grunt"
			enemy.max_hp = 4 + floori(floor_bonus / 2.0)
			enemy.attack = 2 + floori(floor_bonus / 4.0)
			enemy.defense = floori(floor_bonus / 5.0)
			enemy.max_ap = 2
			enemy.attack_ap_cost = 2
			enemy.aggro_range = 6
	enemy.hp = enemy.max_hp
	enemy.ap = enemy.max_ap
	enemy.apply_elite_modifier(elite_modifier_name)
	enemy.clamp_stats()
	return enemy


func is_alive() -> bool:
	return hp > 0


func take_damage(raw_attack: int) -> int:
	var damage: int = max(1, raw_attack - defense)
	hp = max(0, hp - damage)
	flash_time = 0.28
	return damage


func refresh_ap() -> void:
	clamp_stats()
	ap = max_ap


func can_spend_ap(amount: int) -> bool:
	return ap >= max(0, amount)


func spend_ap(amount: int) -> bool:
	var cost: int = max(0, amount)
	if ap < cost:
		return false
	ap = clampi(ap - cost, 0, max_ap)
	return true


func clamp_stats() -> void:
	max_hp = max(1, max_hp)
	hp = clampi(hp, 0, max_hp)
	attack = max(1, attack)
	defense = max(0, defense)
	max_ap = max(1, max_ap)
	attack_ap_cost = max(1, attack_ap_cost)
	ap = clampi(ap, 0, max_ap)
	aggro_range = max(1, aggro_range)
	_update_display_name()


func apply_elite_modifier(modifier_name: String) -> void:
	elite_modifier = ELITE_NONE
	var normalized_modifier: String = modifier_name.strip_edges()
	if not VALID_ELITE_MODIFIERS.has(normalized_modifier):
		clamp_stats()
		return
	elite_modifier = normalized_modifier
	match elite_modifier:
		ELITE_SWIFT:
			max_ap += 1
			ap = max_ap
		ELITE_FIERCE:
			attack += 1
		ELITE_ARMORED:
			defense += 1
		ELITE_VITAL:
			max_hp += 2
			hp += 2
	clamp_stats()


func get_display_name() -> String:
	_update_display_name()
	return display_name


func _update_display_name() -> void:
	if elite_modifier.is_empty():
		display_name = enemy_type
	else:
		display_name = "%s %s" % [elite_modifier, enemy_type]
