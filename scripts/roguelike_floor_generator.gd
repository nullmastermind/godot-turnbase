extends RefCounted

const NEIGHBORS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var rng: RandomNumberGenerator
var active_spawn_plan: Dictionary = {}


func _init(random_source: RandomNumberGenerator) -> void:
	rng = random_source


func generate(floor_number: int, max_attempts: int, spawn_plan: Dictionary = {}) -> Dictionary:
	var plan: Dictionary = normalize_spawn_plan(floor_number, spawn_plan)
	active_spawn_plan = plan
	var generated: Dictionary = {}
	for attempt: int in max_attempts:
		generated = generate_candidate_floor(floor_number, plan)
		if validate_floor(generated):
			return generated
	var fallback: Dictionary = generate_fallback_floor(floor_number)
	if validate_floor(fallback):
		return fallback
	return generate_safe_empty_floor(floor_number, plan)


func normalize_spawn_plan(floor_number: int, spawn_plan: Dictionary) -> Dictionary:
	var plan: Dictionary = spawn_plan.duplicate()
	if plan.is_empty():
		plan = {
			"monster_count": clampi(3 + floori(float(floor_number) / 2.0), 3, 9),
			"item_count": clampi(1 + floori(float(floor_number) / 3.0), 1, 4),
			"challenge_bonus": 0,
			"support_item_bias": 0.2,
			"enemy_weights": {"Grunt": 5, "Scout": 2, "Brute": 1}
		}
	plan["monster_count"] = clampi(int(plan.get("monster_count", 3)), int(plan.get("min_monster_count", 3)), int(plan.get("max_monster_count", 9)))
	plan["item_count"] = clampi(int(plan.get("item_count", 1)), int(plan.get("min_item_count", 1)), int(plan.get("max_item_count", 5)))
	plan["challenge_bonus"] = clampi(int(plan.get("challenge_bonus", 0)), 0, 3)
	plan["support_item_bias"] = clampf(float(plan.get("support_item_bias", 0.2)), 0.0, 1.0)
	if not plan.has("enemy_weights") or not (plan["enemy_weights"] is Dictionary):
		plan["enemy_weights"] = {"Grunt": 5, "Scout": 2, "Brute": 1}
	return plan


func generate_candidate_floor(floor_number: int, spawn_plan: Dictionary) -> Dictionary:
	var width: int = clampi(11 + floori(floor_number / 2.0), 11, 18)
	var height: int = clampi(9 + floori(floor_number / 3.0), 9, 15)
	var spawn := Vector2i(rng.randi_range(1, 2), rng.randi_range(1, 2))
	var blocked: Array[Vector2i] = []
	var block_count: int = clampi(floori(width * height / 7.0) + floor_number, 10, floori(width * height / 4.0))
	while blocked.size() < block_count:
		var cell := Vector2i(rng.randi_range(0, width - 1), rng.randi_range(0, height - 1))
		if cell == spawn or manhattan(cell, spawn) <= 1 or blocked.has(cell):
			continue
		blocked.append(cell)
	var reachable: Array[Vector2i] = flood_reachable_for(width, height, blocked, spawn)
	if reachable.size() < max(20, floori(width * height / 3.0)):
		return {}
	var monster_count: int = int(spawn_plan["monster_count"])
	var item_count: int = int(spawn_plan["item_count"])
	var used: Array[Vector2i] = [spawn]
	var monster_cells: Array[Vector2i] = choose_reachable_cells(reachable, used, monster_count, 4, spawn)
	if monster_cells.size() < monster_count:
		return {}
	used.append_array(monster_cells)
	var item_cells: Array[Vector2i] = choose_reachable_cells(reachable, used, item_count, 3, spawn)
	if item_cells.size() < item_count:
		return {}
	used.append_array(item_cells)
	var stair_options: Array[Vector2i] = []
	for cell: Vector2i in reachable:
		if not used.has(cell) and manhattan(cell, spawn) >= 5:
			stair_options.append(cell)
	if stair_options.is_empty():
		return {}
	return {
		"width": width,
		"height": height,
		"spawn": spawn,
		"blocked": blocked,
		"monsters": monster_cells,
		"items": item_cells,
		"stairs": stair_options[rng.randi_range(0, stair_options.size() - 1)],
		"spawn_plan": spawn_plan
	}


func generate_fallback_floor(floor_number: int, spawn_plan: Dictionary = active_spawn_plan) -> Dictionary:
	var width: int = clampi(12 + floori(float(floor_number) / 3.0), 12, 18)
	var height: int = clampi(10 + floori(float(floor_number) / 4.0), 10, 15)
	var spawn := Vector2i(1, 1)
	var blocked: Array[Vector2i] = []
	for x: int in range(3, width - 2, 4):
		for y: int in range(2, height - 2):
			if y % 3 != 0:
				blocked.append(Vector2i(x, y))
	var reachable: Array[Vector2i] = flood_reachable_for(width, height, blocked, spawn)
	var used: Array[Vector2i] = [spawn]
	var requested_monsters: int = int(spawn_plan.get("monster_count", 3))
	var monsters: Array[Vector2i] = choose_reachable_cells(reachable, used, requested_monsters, 4, spawn)
	used.append_array(monsters)
	var requested_items: int = int(spawn_plan.get("item_count", 1))
	var item_cells: Array[Vector2i] = choose_reachable_cells(reachable, used, requested_items, 3, spawn)
	used.append_array(item_cells)
	var stairs := Vector2i(width - 2, height - 2)
	if used.has(stairs) or not reachable.has(stairs):
		for cell: Vector2i in reachable:
			if not used.has(cell) and manhattan(cell, spawn) >= 5:
				stairs = cell
				break
	var resolved_plan: Dictionary = with_resolved_counts(spawn_plan, monsters.size(), item_cells.size())
	return {"width": width, "height": height, "spawn": spawn, "blocked": blocked, "monsters": monsters, "items": item_cells, "stairs": stairs, "spawn_plan": resolved_plan}


func generate_safe_empty_floor(floor_number: int, spawn_plan: Dictionary) -> Dictionary:
	var width: int = clampi(8 + floor_number, 8, 12)
	var height: int = clampi(8 + floor_number, 8, 12)
	var spawn := Vector2i(1, 1)
	var stairs := Vector2i(width - 2, height - 2)
	var resolved_plan: Dictionary = with_resolved_counts(spawn_plan, 0, 0)
	return {"width": width, "height": height, "spawn": spawn, "blocked": [], "monsters": [], "items": [], "stairs": stairs, "spawn_plan": resolved_plan}


func with_resolved_counts(spawn_plan: Dictionary, placed_monsters: int, placed_items: int) -> Dictionary:
	var resolved_plan: Dictionary = spawn_plan.duplicate(true)
	var requested_monsters: int = int(resolved_plan.get("monster_count", placed_monsters))
	var requested_items: int = int(resolved_plan.get("item_count", placed_items))
	resolved_plan["requested_monster_count"] = requested_monsters
	resolved_plan["requested_item_count"] = requested_items
	resolved_plan["monster_count"] = min(requested_monsters, placed_monsters)
	resolved_plan["item_count"] = min(requested_items, placed_items)
	resolved_plan["placement_capped"] = placed_monsters < requested_monsters or placed_items < requested_items
	return resolved_plan


func validate_floor(generated: Dictionary) -> bool:
	if generated.is_empty():
		return false
	var reachable: Array[Vector2i] = flood_reachable_for(int(generated["width"]), int(generated["height"]), generated["blocked"], generated["spawn"])
	if reachable.is_empty():
		return false
	for cell: Vector2i in generated["monsters"]:
		if not reachable.has(cell):
			return false
	for cell: Vector2i in generated["items"]:
		if not reachable.has(cell):
			return false
	return reachable.has(generated["stairs"])


func flood_reachable_for(width: int, height: int, blocked: Array, start: Vector2i) -> Array[Vector2i]:
	if start.x < 0 or start.y < 0 or start.x >= width or start.y >= height or blocked.has(start):
		return []
	var frontier: Array[Vector2i] = [start]
	var seen: Dictionary = {start: true}
	var index: int = 0
	while index < frontier.size():
		var current: Vector2i = frontier[index]
		index += 1
		for direction: Vector2i in NEIGHBORS:
			var next_cell: Vector2i = current + direction
			if next_cell.x < 0 or next_cell.y < 0 or next_cell.x >= width or next_cell.y >= height:
				continue
			if blocked.has(next_cell) or seen.has(next_cell):
				continue
			seen[next_cell] = true
			frontier.append(next_cell)
	return frontier


func choose_reachable_cells(reachable: Array[Vector2i], used: Array[Vector2i], count: int, min_distance_from_start: int, start_cell: Vector2i) -> Array[Vector2i]:
	var choices: Array[Vector2i] = []
	for cell: Vector2i in reachable:
		if used.has(cell) or manhattan(cell, start_cell) < min_distance_from_start:
			continue
		choices.append(cell)
	choices.shuffle()
	var result: Array[Vector2i] = []
	for cell: Vector2i in choices:
		if result.size() >= count:
			break
		result.append(cell)
	return result


func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)
