extends RefCounted

var enemy_type: String = "Grunt"
var cell: Vector2i = Vector2i.ZERO
var world_position: Vector2 = Vector2.ZERO
var hp: int = 1
var max_hp: int = 1
var attack: int = 1
var defense: int = 0
var move_range: int = 1
var aggro_range: int = 5
var flash_time: float = 0.0


static func create(type_name: String, spawn_cell: Vector2i, floor_number: int, spawn_world_position: Vector2, challenge_bonus: int = 0) -> RefCounted:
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
			enemy.move_range = 1
			enemy.aggro_range = 5
		"Scout":
			enemy.max_hp = 3 + floori(floor_bonus / 2.0)
			enemy.attack = 2 + floori(floor_bonus / 4.0)
			enemy.defense = 0
			enemy.move_range = 2
			enemy.aggro_range = 7
		_:
			enemy.max_hp = 4 + floori(floor_bonus / 2.0)
			enemy.attack = 2 + floori(floor_bonus / 4.0)
			enemy.defense = floori(floor_bonus / 5.0)
			enemy.move_range = 1
			enemy.aggro_range = 6
	enemy.hp = enemy.max_hp
	return enemy


func is_alive() -> bool:
	return hp > 0


func take_damage(raw_attack: int) -> int:
	var damage: int = max(1, raw_attack - defense)
	hp = max(0, hp - damage)
	flash_time = 0.28
	return damage
