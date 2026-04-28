extends RefCounted

const NEIGHBORS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var rng: RandomNumberGenerator


func _init(random_source: RandomNumberGenerator) -> void:
	rng = random_source


func generate(floor_number: int, max_attempts: int) -> Dictionary:
	var generated: Dictionary = {}
	for attempt: int in max_attempts:
		generated = generate_candidate_floor(floor_number)
		if validate_floor(generated):
			return generated
	return generate_fallback_floor(floor_number)


func generate_candidate_floor(floor_number: int) -> Dictionary:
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
	var monster_count: int = clampi(3 + floori(floor_number / 2.0), 3, 9)
	var item_count: int = clampi(1 + floori(floor_number / 3.0), 1, 4)
	var used: Array[Vector2i] = [spawn]
	var monster_cells: Array[Vector2i] = choose_reachable_cells(reachable, used, monster_count, 4, spawn)
	used.append_array(monster_cells)
	var item_cells: Array[Vector2i] = choose_reachable_cells(reachable, used, item_count, 3, spawn)
	used.append_array(item_cells)
	var stair_options: Array[Vector2i] = []
	for cell: Vector2i in reachable:
		if not used.has(cell) and manhattan(cell, spawn) >= 5:
			stair_options.append(cell)
	if stair_options.is_empty() or monster_cells.size() < monster_count:
		return {}
	return {
		"width": width,
		"height": height,
		"spawn": spawn,
		"blocked": blocked,
		"monsters": monster_cells,
		"items": item_cells,
		"stairs": stair_options[rng.randi_range(0, stair_options.size() - 1)]
	}


func generate_fallback_floor(floor_number: int) -> Dictionary:
	var width: int = clampi(12 + floori(floor_number / 3.0), 12, 18)
	var height: int = clampi(10 + floori(floor_number / 4.0), 10, 15)
	var spawn := Vector2i(1, 1)
	var blocked: Array[Vector2i] = []
	for x: int in range(3, width - 2, 4):
		for y: int in range(2, height - 2):
			if y % 3 != 0:
				blocked.append(Vector2i(x, y))
	var monsters: Array[Vector2i] = [Vector2i(width - 3, 2), Vector2i(width - 4, height - 3), Vector2i(2, height - 3)]
	var extra_count: int = clampi(floori(floor_number / 2.0), 0, 4)
	for i: int in extra_count:
		monsters.append(Vector2i(clampi(width - 3 - i, 2, width - 2), clampi(3 + i, 2, height - 2)))
	var item_cells: Array[Vector2i] = [Vector2i(floori(width / 2.0), floori(height / 2.0))]
	return {"width": width, "height": height, "spawn": spawn, "blocked": blocked, "monsters": monsters, "items": item_cells, "stairs": Vector2i(width - 2, height - 2)}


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
