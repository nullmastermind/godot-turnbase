extends RefCounted

const MIN_MONSTERS: int = 3
const MAX_MONSTERS: int = 9
const MIN_ITEMS: int = 1
const MAX_ITEMS: int = 5
const MAX_MONSTER_DELTA: int = 1
const MAX_ITEM_DELTA: int = 1
const MAX_CHALLENGE_DELTA: int = 1
const MAX_ELITE_CHANCE: float = 0.25


func create_spawn_plan(floor_number: int, player_stats: Dictionary, previous_plan: Dictionary = {}) -> Dictionary:
	var safe_floor: int = max(1, floor_number)
	var max_hp: int = max(1, int(player_stats.get("max_hp", 16)))
	var hp: int = clampi(int(player_stats.get("hp", max_hp)), 0, max_hp)
	var attack: int = max(1, int(player_stats.get("attack", 4)))
	var defense: int = max(0, int(player_stats.get("defense", 1)))
	var max_ap: int = max(1, int(player_stats.get("max_ap", 4)))
	var hp_ratio: float = float(hp) / float(max_hp)
	var expected_strength: float = 4.0 + float(safe_floor - 1) * 0.45
	var effective_strength: float = float(attack) * 0.9 + float(defense) * 0.7 + float(max_hp) * 0.12 + float(max_ap) * 0.8 + hp_ratio * 1.4
	var strength_delta: float = effective_strength - expected_strength
	var weak_player: bool = hp_ratio <= 0.45 or strength_delta < -1.2

	var base_monsters: int = clampi(3 + floori(float(safe_floor - 1) / 2.0), MIN_MONSTERS, MAX_MONSTERS)
	var base_items: int = clampi(1 + floori(float(safe_floor - 1) / 3.0), MIN_ITEMS, MAX_ITEMS)
	var pressure_bonus: int = 0
	if not weak_player and strength_delta > 2.8:
		pressure_bonus = 1
	var relief_bonus_items: int = 1 if weak_player or hp_ratio <= 0.6 else 0
	var requested_monsters: int = clampi(base_monsters + pressure_bonus - (1 if weak_player and safe_floor > 1 else 0), MIN_MONSTERS, MAX_MONSTERS)
	var requested_items: int = clampi(base_items + relief_bonus_items, MIN_ITEMS, MAX_ITEMS)
	var challenge_bonus: int = clampi(floori(maxf(0.0, strength_delta) / 4.0), 0, 3)
	if weak_player:
		challenge_bonus = 0

	if not previous_plan.is_empty():
		requested_monsters = clampi(requested_monsters, int(previous_plan.get("monster_count", requested_monsters)) - MAX_MONSTER_DELTA, int(previous_plan.get("monster_count", requested_monsters)) + MAX_MONSTER_DELTA)
		requested_items = clampi(requested_items, int(previous_plan.get("item_count", requested_items)) - MAX_ITEM_DELTA, int(previous_plan.get("item_count", requested_items)) + MAX_ITEM_DELTA)
		challenge_bonus = clampi(challenge_bonus, int(previous_plan.get("challenge_bonus", challenge_bonus)) - MAX_CHALLENGE_DELTA, int(previous_plan.get("challenge_bonus", challenge_bonus)) + MAX_CHALLENGE_DELTA)

	requested_monsters = clampi(requested_monsters, MIN_MONSTERS, MAX_MONSTERS)
	requested_items = clampi(requested_items, MIN_ITEMS, MAX_ITEMS)
	challenge_bonus = clampi(challenge_bonus, 0, 3)
	var support_bias: float = 0.20
	if weak_player:
		support_bias = 0.70
	elif hp_ratio <= 0.6:
		support_bias = 0.50
	elif strength_delta > 3.5:
		support_bias = 0.12
	var elite_modifier_chance: float = calculate_elite_modifier_chance(safe_floor, challenge_bonus, weak_player)

	return {
		"floor_number": safe_floor,
		"monster_count": requested_monsters,
		"item_count": requested_items,
		"min_monster_count": MIN_MONSTERS,
		"max_monster_count": MAX_MONSTERS,
		"min_item_count": MIN_ITEMS,
		"max_item_count": MAX_ITEMS,
		"challenge_bonus": challenge_bonus,
		"support_item_bias": clampf(support_bias, 0.0, 1.0),
		"enemy_weights": build_enemy_weights(safe_floor, challenge_bonus, weak_player),
		"elite_modifier_chance": elite_modifier_chance,
		"elite_modifiers_enabled": elite_modifier_chance > 0.0,
		"weak_player": weak_player,
		"effective_strength": effective_strength
	}


func build_enemy_weights(floor_number: int, challenge_bonus: int, weak_player: bool) -> Dictionary:
	var scout_weight: int = 2 + min(2, floori(float(floor_number) / 4.0))
	var brute_weight: int = 1 + min(3, floori(float(floor_number + challenge_bonus) / 3.0))
	var raider_weight: int = 0
	if floor_number >= 3:
		raider_weight = 1 + min(2, floori(float(floor_number + challenge_bonus - 3) / 3.0))
	if weak_player:
		brute_weight = max(1, brute_weight - 1)
		scout_weight = max(1, scout_weight - 1)
		raider_weight = max(1, raider_weight - 1) if raider_weight > 0 else 0
	var weights: Dictionary = {
		"Grunt": 5,
		"Scout": scout_weight,
		"Brute": brute_weight
	}
	if raider_weight > 0:
		weights["Raider"] = raider_weight
	return weights


func calculate_elite_modifier_chance(floor_number: int, challenge_bonus: int, weak_player: bool) -> float:
	if floor_number < 4 or weak_player:
		return 0.0
	return minf(MAX_ELITE_CHANCE, 0.10 + 0.05 * float(max(0, challenge_bonus)))
