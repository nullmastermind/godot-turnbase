extends Node2D

const GRID_WIDTH: int = 12
const GRID_HEIGHT: int = 10
const TILE_WIDTH: float = 96.0
const TILE_HEIGHT: float = 48.0
const MOVE_SPEED: float = 360.0
const ENEMY_MOVE_SPEED: float = MOVE_SPEED
const PLAYER_MAX_HP: int = 10
const ENEMY_MAX_HP: int = 3
const PLAYER_DAMAGE: int = 1
const ENEMY_DAMAGE: int = 1
const CAMERA_FOLLOW_SPEED: float = 6.0
const FEEDBACK_DURATION: float = 0.45
const ATTACK_FEEDBACK_DURATION: float = 0.28
const INVALID_FEEDBACK_DURATION: float = 0.55
const NEIGHBORS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var trees: Array[Vector2i] = [
	Vector2i(3, 2), Vector2i(4, 2), Vector2i(7, 2), Vector2i(8, 3),
	Vector2i(2, 5), Vector2i(5, 5), Vector2i(6, 6), Vector2i(9, 6), Vector2i(4, 8)
]
var enemies: Array[Dictionary] = [
	{"cell": Vector2i(9, 2), "hp": ENEMY_MAX_HP},
	{"cell": Vector2i(8, 7), "hp": ENEMY_MAX_HP},
	{"cell": Vector2i(2, 7), "hp": ENEMY_MAX_HP}
]
var player_cell: Vector2i = Vector2i(1, 1)
var player_position_world: Vector2 = Vector2.ZERO
var player_hp: int = PLAYER_MAX_HP
var turn_number: int = 1
var status_text: String = "Click ground to move. Click a monster to approach and attack."
var active_path: Array[Vector2i] = []
var selected_path: Array[Vector2i] = []
var selected_target_cell: Vector2i = Vector2i(-1, -1)
var action_target_enemy_cell: Vector2i = Vector2i(-1, -1)
var action_pending_attack: bool = false
var busy: bool = false
var game_over: bool = false

var enemy_move_active: bool = false
var enemy_move_index: int = -1
var enemy_move_target: Vector2 = Vector2.ZERO
var feedback_events: Array[Dictionary] = []
var player_flash_time: float = 0.0
var player_step_pulse: float = 0.0
var screen_shake_time: float = 0.0

var camera: Camera2D
var status_label: Label
var turn_label: Label
var hp_label: Label
var enemy_label: Label


func _ready() -> void:
	name = "IsoDemo"
	player_position_world = cell_to_world(player_cell)
	initialize_enemy_world_positions()
	create_camera()
	create_ui()
	update_ui()
	queue_redraw()


func _process(delta: float) -> void:
	update_camera(delta)
	var needs_redraw: bool = update_feedback(delta)
	if not active_path.is_empty():
		update_player_movement(delta)
		needs_redraw = true
	if enemy_move_active:
		update_enemy_movement(delta)
		needs_redraw = true
	if needs_redraw:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	if busy or game_over:
		set_status("Wait for the current action to finish." if busy else "Game over. Restart the scene to play again.")
		add_world_feedback(get_global_mouse_position(), Color(1.0, 0.18, 0.12), INVALID_FEEDBACK_DURATION, "wait")
		return

	var clicked_cell: Vector2i = world_to_cell(get_global_mouse_position())
	if not in_bounds(clicked_cell):
		set_status("Invalid click: outside the map.")
		add_world_feedback(get_global_mouse_position(), Color(1.0, 0.18, 0.12), INVALID_FEEDBACK_DURATION, "no")
		return

	var enemy_index: int = enemy_at(clicked_cell)
	if enemy_index >= 0:
		add_cell_feedback(clicked_cell, Color(1.0, 0.82, 0.18), FEEDBACK_DURATION, "target")
		start_enemy_action(enemy_index)
	else:
		add_cell_feedback(clicked_cell, Color(0.35, 0.75, 1.0), FEEDBACK_DURATION, "move")
		start_ground_move(clicked_cell)


func create_camera() -> void:
	camera = Camera2D.new()
	camera.name = "Camera2D"
	camera.enabled = true
	camera.position = player_position_world
	add_child(camera)


func create_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "UI"
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.name = "StatusPanel"
	panel.position = Vector2(20, 20)
	panel.custom_minimum_size = Vector2(350, 172)
	canvas.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Isometric Turn Demo"
	title.add_theme_font_size_override("font_size", 24)
	box.add_child(title)

	turn_label = Label.new()
	box.add_child(turn_label)

	hp_label = Label.new()
	box.add_child(hp_label)

	enemy_label = Label.new()
	box.add_child(enemy_label)

	status_label = Label.new()
	status_label.name = "StatusLabel"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status_label)


func update_camera(delta: float) -> void:
	if camera == null:
		return
	var target_position: Vector2 = player_position_world
	if screen_shake_time > 0.0:
		var shake: float = minf(1.0, screen_shake_time / ATTACK_FEEDBACK_DURATION)
		target_position += Vector2(randf_range(-5.0, 5.0), randf_range(-3.0, 3.0)) * shake
	camera.position = camera.position.lerp(target_position, minf(1.0, CAMERA_FOLLOW_SPEED * delta))


func update_player_movement(delta: float) -> void:
	var next_cell: Vector2i = active_path[0]
	var target: Vector2 = cell_to_world(next_cell)
	player_position_world = player_position_world.move_toward(target, MOVE_SPEED * delta)
	player_step_pulse += delta * 10.0
	if player_position_world.distance_to(target) <= 0.5:
		player_cell = next_cell
		player_position_world = target
		active_path.remove_at(0)
		add_cell_feedback(player_cell, Color(0.22, 0.60, 1.0), 0.22, "step")
		if active_path.is_empty():
			finish_player_action()


func update_enemy_movement(delta: float) -> void:
	if enemy_move_index < 0 or enemy_move_index >= enemies.size():
		enemy_move_active = false
		return
	var enemy: Dictionary = enemies[enemy_move_index]
	var current: Vector2 = enemy.get("world_position", cell_to_world(enemy["cell"]))
	current = current.move_toward(enemy_move_target, ENEMY_MOVE_SPEED * delta)
	enemies[enemy_move_index]["world_position"] = current
	if current.distance_to(enemy_move_target) <= 0.5:
		enemies[enemy_move_index]["world_position"] = enemy_move_target
		enemy_move_active = false
		enemy_move_index = -1


func update_feedback(delta: float) -> bool:
	var changed: bool = false
	if player_flash_time > 0.0:
		player_flash_time = maxf(0.0, player_flash_time - delta)
		changed = true
	if screen_shake_time > 0.0:
		screen_shake_time = maxf(0.0, screen_shake_time - delta)
		changed = true
	for i: int in range(enemies.size() - 1, -1, -1):
		var flash_time: float = float(enemies[i].get("flash_time", 0.0))
		if flash_time > 0.0:
			enemies[i]["flash_time"] = maxf(0.0, flash_time - delta)
			changed = true
	for i: int in range(feedback_events.size() - 1, -1, -1):
		feedback_events[i]["time"] = float(feedback_events[i]["time"]) - delta
		changed = true
		if float(feedback_events[i]["time"]) <= 0.0:
			feedback_events.remove_at(i)
	return changed


func initialize_enemy_world_positions() -> void:
	for i: int in enemies.size():
		var cell: Vector2i = enemies[i]["cell"]
		enemies[i]["world_position"] = cell_to_world(cell)
		enemies[i]["flash_time"] = 0.0


func start_ground_move(target_cell: Vector2i) -> void:
	if is_blocked(target_cell) or enemy_at(target_cell) >= 0:
		set_status("Invalid click: that cell is occupied or blocked.")
		add_cell_feedback(target_cell, Color(1.0, 0.18, 0.12), INVALID_FEEDBACK_DURATION, "blocked")
		return
	if target_cell == player_cell:
		set_status("Already standing on that cell.")
		add_cell_feedback(target_cell, Color(1.0, 0.82, 0.18), FEEDBACK_DURATION, "here")
		return

	var path: Array[Vector2i] = find_path(player_cell, target_cell, true)
	if path.is_empty():
		set_status("No reachable path to that ground cell.")
		add_cell_feedback(target_cell, Color(1.0, 0.18, 0.12), INVALID_FEEDBACK_DURATION, "no path")
		return

	action_target_enemy_cell = Vector2i(-1, -1)
	action_pending_attack = false
	begin_player_path(path, "Player is moving to %s." % format_cell(target_cell))


func start_enemy_action(enemy_index: int) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		set_status("That monster is no longer there.")
		return

	var enemy_cell: Vector2i = enemies[enemy_index]["cell"]
	if is_adjacent(player_cell, enemy_cell):
		action_target_enemy_cell = enemy_cell
		action_pending_attack = true
		finish_player_action()
		return

	var adjacent_cell: Vector2i = nearest_reachable_adjacent_cell(enemy_cell)
	if adjacent_cell == Vector2i(-1, -1):
		set_status("No reachable adjacent cell near that monster.")
		add_cell_feedback(enemy_cell, Color(1.0, 0.18, 0.12), INVALID_FEEDBACK_DURATION, "blocked")
		return

	var path: Array[Vector2i] = find_path(player_cell, adjacent_cell, true)
	if path.is_empty():
		set_status("No path to reach that monster.")
		add_cell_feedback(enemy_cell, Color(1.0, 0.18, 0.12), INVALID_FEEDBACK_DURATION, "no path")
		return

	action_target_enemy_cell = enemy_cell
	action_pending_attack = true
	begin_player_path(path, "Player is approaching the monster.")


func begin_player_path(path: Array[Vector2i], message: String) -> void:
	active_path = path.duplicate()
	selected_path = path.duplicate()
	selected_target_cell = active_path[active_path.size() - 1]
	busy = true
	set_status(message)
	update_ui()
	queue_redraw()


func finish_player_action() -> void:
	active_path.clear()
	selected_path.clear()
	selected_target_cell = Vector2i(-1, -1)
	busy = true
	if action_pending_attack:
		try_player_attack()
	action_target_enemy_cell = Vector2i(-1, -1)
	action_pending_attack = false
	if not game_over:
		start_monster_turns.call_deferred()
	else:
		busy = false
	update_ui()
	queue_redraw()


func try_player_attack() -> void:
	var target_index: int = enemy_at(action_target_enemy_cell)
	if target_index < 0:
		set_status("The targeted monster is gone.")
		return

	var enemy_cell: Vector2i = enemies[target_index]["cell"]
	if not is_adjacent(player_cell, enemy_cell):
		set_status("Player reached position but the monster is no longer adjacent.")
		return

	enemies[target_index]["hp"] = int(enemies[target_index]["hp"]) - PLAYER_DAMAGE
	enemies[target_index]["flash_time"] = ATTACK_FEEDBACK_DURATION
	add_attack_feedback(player_position_world, get_enemy_world_position(target_index), Color(1.0, 0.92, 0.25), "-1")
	if int(enemies[target_index]["hp"]) <= 0:
		add_cell_feedback(enemy_cell, Color(1.0, 0.92, 0.25), ATTACK_FEEDBACK_DURATION, "KO")
		enemies.remove_at(target_index)
		set_status("Player defeats a monster.")
	else:
		set_status("Player attacks a monster.")

	if enemies.is_empty():
		game_over = true
		status_text = "All monsters defeated. You win."


func start_monster_turns() -> void:
	if game_over:
		busy = false
		return
	busy = true
	await get_tree().create_timer(0.18).timeout
	var enemy_index: int = 0
	while enemy_index < enemies.size():
		if game_over:
			break
		await monster_act(enemy_index)
		update_ui()
		queue_redraw()
		enemy_index += 1
		await get_tree().create_timer(0.12).timeout
	if not game_over:
		turn_number += 1
		status_text = "Your turn. Click ground or a monster."
	busy = false
	update_ui()
	queue_redraw()


func monster_act(enemy_index: int) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		return

	var enemy_cell: Vector2i = enemies[enemy_index]["cell"]
	if is_adjacent(enemy_cell, player_cell):
		player_hp -= ENEMY_DAMAGE
		player_flash_time = ATTACK_FEEDBACK_DURATION
		screen_shake_time = ATTACK_FEEDBACK_DURATION
		add_attack_feedback(get_enemy_world_position(enemy_index), player_position_world, Color(1.0, 0.22, 0.16), "-1")
		status_text = "A monster attacks the player."
		if player_hp <= 0:
			player_hp = 0
			game_over = true
			status_text = "The player was defeated. Game over."
		await get_tree().create_timer(ATTACK_FEEDBACK_DURATION).timeout
		return

	var next_step: Vector2i = best_monster_step(enemy_index)
	if next_step != enemy_cell:
		status_text = "Monsters advance one by one."
		await animate_enemy_step(enemy_index, next_step)
	else:
		status_text = "A monster cannot find a clear step."
		add_cell_feedback(enemy_cell, Color(1.0, 0.65, 0.16), FEEDBACK_DURATION, "stuck")
		await get_tree().create_timer(0.12).timeout


func animate_enemy_step(enemy_index: int, next_step: Vector2i) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		return
	var start_cell: Vector2i = enemies[enemy_index]["cell"]
	if is_blocked(next_step) or next_step == player_cell or enemy_cells_except(enemy_index).has(next_step):
		add_cell_feedback(start_cell, Color(1.0, 0.65, 0.16), FEEDBACK_DURATION, "stuck")
		return

	enemies[enemy_index]["cell"] = next_step
	enemy_move_index = enemy_index
	enemy_move_target = cell_to_world(next_step)
	enemy_move_active = true
	add_cell_feedback(next_step, Color(0.90, 0.22, 0.18), 0.25, "")
	while enemy_move_active and enemy_move_index == enemy_index and enemy_index < enemies.size():
		await get_tree().process_frame
	if enemy_index < enemies.size():
		enemies[enemy_index]["world_position"] = enemy_move_target
	add_cell_feedback(next_step, Color(0.90, 0.22, 0.18), 0.22, "step")


func best_monster_step(enemy_index: int) -> Vector2i:
	var enemy_cell: Vector2i = enemies[enemy_index]["cell"]
	var best_cell: Vector2i = enemy_cell
	var best_distance: int = manhattan(enemy_cell, player_cell)
	var occupied: Array[Vector2i] = enemy_cells_except(enemy_index)

	for direction: Vector2i in NEIGHBORS:
		var candidate: Vector2i = enemy_cell + direction
		if not in_bounds(candidate):
			continue
		if is_blocked(candidate) or candidate == player_cell or occupied.has(candidate):
			continue
		var distance: int = manhattan(candidate, player_cell)
		if distance < best_distance:
			best_distance = distance
			best_cell = candidate
	return best_cell


func nearest_reachable_adjacent_cell(enemy_cell: Vector2i) -> Vector2i:
	var best_cell: Vector2i = Vector2i(-1, -1)
	var best_len: int = 1000000
	for direction: Vector2i in NEIGHBORS:
		var candidate: Vector2i = enemy_cell + direction
		if not in_bounds(candidate):
			continue
		if candidate == player_cell:
			return player_cell
		if is_blocked(candidate) or enemy_at(candidate) >= 0:
			continue
		var path: Array[Vector2i] = find_path(player_cell, candidate, true)
		if path.is_empty():
			continue
		if path.size() < best_len:
			best_len = path.size()
			best_cell = candidate
	return best_cell


func find_path(start: Vector2i, goal: Vector2i, avoid_enemies: bool) -> Array[Vector2i]:
	if start == goal:
		return []

	var frontier: Array[Vector2i] = [start]
	var came_from: Dictionary = {start: start}
	var index: int = 0
	while index < frontier.size():
		var current: Vector2i = frontier[index]
		index += 1
		if current == goal:
			break
		for direction: Vector2i in NEIGHBORS:
			var next_cell: Vector2i = current + direction
			if not in_bounds(next_cell):
				continue
			if is_blocked(next_cell):
				continue
			if avoid_enemies and next_cell != goal and enemy_at(next_cell) >= 0:
				continue
			if came_from.has(next_cell):
				continue
			came_from[next_cell] = current
			frontier.append(next_cell)

	if not came_from.has(goal):
		return []

	var reversed_path: Array[Vector2i] = []
	var step: Vector2i = goal
	while step != start:
		reversed_path.append(step)
		step = came_from[step]
	reversed_path.reverse()
	return reversed_path


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x - cell.y) * TILE_WIDTH * 0.5, float(cell.x + cell.y) * TILE_HEIGHT * 0.5)


func world_to_cell(world_position: Vector2) -> Vector2i:
	var approx_x: float = (world_position.y / (TILE_HEIGHT * 0.5) + world_position.x / (TILE_WIDTH * 0.5)) * 0.5
	var approx_y: float = (world_position.y / (TILE_HEIGHT * 0.5) - world_position.x / (TILE_WIDTH * 0.5)) * 0.5
	var rounded := Vector2i(roundi(approx_x), roundi(approx_y))
	var best_cell: Vector2i = rounded
	var best_distance: float = INF
	for y: int in range(rounded.y - 2, rounded.y + 3):
		for x: int in range(rounded.x - 2, rounded.x + 3):
			var candidate := Vector2i(x, y)
			if not in_bounds(candidate):
				continue
			var center: Vector2 = cell_to_world(candidate)
			var diamond_distance: float = absf(world_position.x - center.x) / (TILE_WIDTH * 0.5) + absf(world_position.y - center.y) / (TILE_HEIGHT * 0.5)
			if diamond_distance <= 1.05 and diamond_distance < best_distance:
				best_distance = diamond_distance
				best_cell = candidate
	return best_cell


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < GRID_WIDTH and cell.y < GRID_HEIGHT


func is_blocked(cell: Vector2i) -> bool:
	return trees.has(cell)


func enemy_at(cell: Vector2i) -> int:
	for i: int in enemies.size():
		if enemies[i]["cell"] == cell:
			return i
	return -1


func enemy_cells_except(except_index: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i: int in enemies.size():
		if i == except_index:
			continue
		cells.append(enemies[i]["cell"])
	return cells


func get_enemy_world_position(enemy_index: int) -> Vector2:
	if enemy_index < 0 or enemy_index >= enemies.size():
		return Vector2.ZERO
	return enemies[enemy_index].get("world_position", cell_to_world(enemies[enemy_index]["cell"]))


func is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return manhattan(a, b) == 1


func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func format_cell(cell: Vector2i) -> String:
	return "(%d, %d)" % [cell.x, cell.y]


func set_status(message: String) -> void:
	status_text = message
	update_ui()
	queue_redraw()


func update_ui() -> void:
	if turn_label == null:
		return
	turn_label.text = "Turn: %d%s" % [turn_number, " (monsters acting)" if busy and active_path.is_empty() else ""]
	hp_label.text = "Player HP: %d/%d" % [player_hp, PLAYER_MAX_HP]
	enemy_label.text = "Monsters: %d" % enemies.size()
	status_label.text = status_text


func add_cell_feedback(cell: Vector2i, color: Color, duration: float, text: String = "") -> void:
	if not in_bounds(cell):
		return
	feedback_events.append({
		"kind": "cell",
		"cell": cell,
		"color": color,
		"time": duration,
		"duration": duration,
		"text": text
	})
	queue_redraw()


func add_world_feedback(world_position: Vector2, color: Color, duration: float, text: String = "") -> void:
	feedback_events.append({
		"kind": "world",
		"world": world_position,
		"color": color,
		"time": duration,
		"duration": duration,
		"text": text
	})
	queue_redraw()


func add_attack_feedback(from_position: Vector2, to_position: Vector2, color: Color, text: String = "") -> void:
	feedback_events.append({
		"kind": "attack",
		"from": from_position,
		"to": to_position,
		"color": color,
		"time": ATTACK_FEEDBACK_DURATION,
		"duration": ATTACK_FEEDBACK_DURATION,
		"text": text
	})
	queue_redraw()


func _draw() -> void:
	draw_map()
	draw_path_highlight()
	draw_feedback_under_units()
	draw_trees()
	draw_enemies()
	draw_player()
	draw_feedback_over_units()


func draw_map() -> void:
	for y: int in GRID_HEIGHT:
		for x: int in GRID_WIDTH:
			var cell := Vector2i(x, y)
			var center: Vector2 = cell_to_world(cell)
			var points: PackedVector2Array = diamond_points(center)
			var fill := Color(0.25, 0.58, 0.34) if (x + y) % 2 == 0 else Color(0.21, 0.51, 0.31)
			draw_colored_polygon(points, fill)
			draw_polyline(points + PackedVector2Array([points[0]]), Color(0.10, 0.25, 0.16), 1.4)


func draw_path_highlight() -> void:
	for i: int in selected_path.size():
		var cell: Vector2i = selected_path[i]
		var center: Vector2 = cell_to_world(cell)
		var color: Color = Color(0.18, 0.55, 1.0, 0.18 + 0.08 * sin(float(i) + Time.get_ticks_msec() * 0.006))
		draw_colored_polygon(diamond_points(center), color)
		if i > 0:
			var previous: Vector2 = cell_to_world(selected_path[i - 1])
			draw_line(previous, center, Color(0.55, 0.86, 1.0, 0.75), 3.0)
	if selected_target_cell != Vector2i(-1, -1):
		var target_center: Vector2 = cell_to_world(selected_target_cell)
		draw_polyline(diamond_points(target_center) + PackedVector2Array([diamond_points(target_center)[0]]), Color(0.60, 0.90, 1.0, 0.90), 2.5)


func draw_feedback_under_units() -> void:
	for event: Dictionary in feedback_events:
		if String(event.get("kind", "")) == "cell":
			draw_cell_feedback(event)


func draw_trees() -> void:
	for cell: Vector2i in trees:
		var base: Vector2 = cell_to_world(cell)
		draw_rect(Rect2(base + Vector2(-6.0, -18.0), Vector2(12.0, 28.0)), Color(0.32, 0.18, 0.08))
		draw_circle(base + Vector2(0.0, -30.0), 20.0, Color(0.04, 0.35, 0.12))
		draw_circle(base + Vector2(-13.0, -21.0), 14.0, Color(0.03, 0.28, 0.10))
		draw_circle(base + Vector2(13.0, -21.0), 14.0, Color(0.05, 0.42, 0.15))


func draw_enemies() -> void:
	for enemy: Dictionary in enemies:
		var center: Vector2 = enemy.get("world_position", cell_to_world(enemy["cell"]))
		var flash_amount: float = float(enemy.get("flash_time", 0.0)) / ATTACK_FEEDBACK_DURATION
		var body_color: Color = Color(0.68, 0.12, 0.12).lerp(Color(1.0, 0.95, 0.55), clampf(flash_amount, 0.0, 1.0))
		draw_flat_ellipse(center + Vector2(-18.0, -3.0), Vector2(36.0, 13.0), Color(0.02, 0.02, 0.02, 0.22))
		draw_circle(center + Vector2(0.0, -18.0), 17.0 + 2.0 * flash_amount, body_color)
		draw_circle(center + Vector2(-6.0, -22.0), 3.0, Color(1.0, 0.85, 0.20))
		draw_circle(center + Vector2(6.0, -22.0), 3.0, Color(1.0, 0.85, 0.20))
		draw_line(center + Vector2(-10.0, -9.0), center + Vector2(10.0, -9.0), Color(0.18, 0.02, 0.02), 2.0)
		draw_string(ThemeDB.fallback_font, center + Vector2(-13.0, 10.0), str(enemy["hp"]), HORIZONTAL_ALIGNMENT_CENTER, 26.0, 14, Color.WHITE)


func draw_player() -> void:
	var moving_amount: float = 1.0 if not active_path.is_empty() else 0.0
	var pulse: float = (sin(player_step_pulse) + 1.0) * 0.5 * moving_amount
	var flash_amount: float = player_flash_time / ATTACK_FEEDBACK_DURATION
	var body_color: Color = Color(0.16, 0.36, 0.95).lerp(Color(1.0, 0.35, 0.28), clampf(flash_amount, 0.0, 1.0))
	var shadow_width: float = 34.0 + pulse * 7.0
	draw_flat_ellipse(player_position_world + Vector2(-shadow_width * 0.5, -1.0), Vector2(shadow_width, 12.0), Color(0.02, 0.02, 0.03, 0.25))
	draw_circle(player_position_world + Vector2(0.0, -20.0 - pulse * 2.0), 16.0 + flash_amount * 2.0, body_color)
	draw_circle(player_position_world + Vector2(-5.0, -24.0 - pulse * 2.0), 3.0, Color.WHITE)
	draw_circle(player_position_world + Vector2(5.0, -24.0 - pulse * 2.0), 3.0, Color.WHITE)
	draw_line(player_position_world + Vector2(-9.0, -9.0), player_position_world + Vector2(9.0, -9.0), Color(0.04, 0.08, 0.25), 2.0)


func draw_feedback_over_units() -> void:
	for event: Dictionary in feedback_events:
		var kind: String = String(event.get("kind", ""))
		if kind == "world":
			draw_world_feedback(event)
		elif kind == "attack":
			draw_attack_feedback(event)


func draw_cell_feedback(event: Dictionary) -> void:
	var cell: Vector2i = event["cell"]
	var center: Vector2 = cell_to_world(cell)
	var ratio: float = feedback_ratio(event)
	var color: Color = event["color"]
	color.a = 0.34 * (1.0 - ratio)
	draw_colored_polygon(diamond_points(center), color)
	var outline_color: Color = event["color"]
	outline_color.a = 0.92 * (1.0 - ratio)
	var scale_amount: float = 1.0 + ratio * 0.45
	var points: PackedVector2Array = diamond_points(center, scale_amount)
	draw_polyline(points + PackedVector2Array([points[0]]), outline_color, 2.5)
	var text: String = String(event.get("text", ""))
	if text != "":
		var text_color: Color = outline_color
		text_color.a = 1.0 - ratio
		draw_string(ThemeDB.fallback_font, center + Vector2(-22.0, -30.0 - ratio * 16.0), text, HORIZONTAL_ALIGNMENT_CENTER, 44.0, 13, text_color)


func draw_world_feedback(event: Dictionary) -> void:
	var center: Vector2 = event["world"]
	var ratio: float = feedback_ratio(event)
	var color: Color = event["color"]
	color.a = 0.88 * (1.0 - ratio)
	draw_arc(center, 8.0 + ratio * 24.0, 0.0, TAU, 28, color, 3.0)
	var text: String = String(event.get("text", ""))
	if text != "":
		draw_string(ThemeDB.fallback_font, center + Vector2(-18.0, -20.0 - ratio * 14.0), text, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 13, color)


func draw_attack_feedback(event: Dictionary) -> void:
	var from_position: Vector2 = event["from"]
	var to_position: Vector2 = event["to"]
	var ratio: float = feedback_ratio(event)
	var color: Color = event["color"]
	color.a = 1.0 - ratio
	var start: Vector2 = from_position + Vector2(0.0, -22.0)
	var end: Vector2 = to_position + Vector2(0.0, -22.0)
	draw_line(start, end, color, 4.0)
	draw_circle(end, 8.0 + ratio * 14.0, Color(color.r, color.g, color.b, 0.22 * (1.0 - ratio)))
	draw_arc(end, 9.0 + ratio * 18.0, 0.0, TAU, 24, color, 2.5)
	var text: String = String(event.get("text", ""))
	if text != "":
		draw_string(ThemeDB.fallback_font, end + Vector2(-16.0, -18.0 - ratio * 20.0), text, HORIZONTAL_ALIGNMENT_CENTER, 32.0, 15, color)


func feedback_ratio(event: Dictionary) -> float:
	var duration: float = maxf(0.001, float(event.get("duration", 1.0)))
	var time_left: float = clampf(float(event.get("time", 0.0)), 0.0, duration)
	return 1.0 - time_left / duration


func diamond_points(center: Vector2, scale_amount: float = 1.0) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -TILE_HEIGHT * 0.5 * scale_amount),
		center + Vector2(TILE_WIDTH * 0.5 * scale_amount, 0.0),
		center + Vector2(0.0, TILE_HEIGHT * 0.5 * scale_amount),
		center + Vector2(-TILE_WIDTH * 0.5 * scale_amount, 0.0)
	])


func draw_flat_ellipse(top_left: Vector2, size: Vector2, color: Color) -> void:
	var center: Vector2 = top_left + size * 0.5
	var points := PackedVector2Array()
	for i: int in 24:
		var angle: float = TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * size.x * 0.5, sin(angle) * size.y * 0.5))
	draw_colored_polygon(points, color)
