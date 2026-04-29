extends Node2D

const RoguelikeEnemyScript := preload("res://scripts/roguelike_enemy.gd")
const RoguelikeItemScript := preload("res://scripts/roguelike_item.gd")
const RoguelikeFloorGenerator := preload("res://scripts/roguelike_floor_generator.gd")
const RoguelikeDifficultyDirector := preload("res://scripts/roguelike_difficulty_director.gd")

const TILE_WIDTH: float = 96.0
const TILE_HEIGHT: float = 48.0
const MOVE_SPEED: float = 380.0
const ENEMY_MOVE_SPEED: float = 360.0
const CAMERA_FOLLOW_SPEED: float = 6.0
const FEEDBACK_DURATION: float = 0.45
const ATTACK_FEEDBACK_DURATION: float = 0.28
const INVALID_FEEDBACK_DURATION: float = 0.55
const ATTACK_AP_COST: int = 1
const DEFEND_DAMAGE_REDUCTION: int = 2
const MAX_GENERATION_ATTEMPTS: int = 24
const MAIN_MENU_PATH := "res://main_menu.tscn"
const NEIGHBORS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

enum GameState { PLAYING, REWARD_SELECTION, PAUSE_MENU, GAME_OVER }

var rng := RandomNumberGenerator.new()
var game_state: GameState = GameState.PLAYING
var previous_state: GameState = GameState.PLAYING
var grid_width: int = 12
var grid_height: int = 10
var blocked_cells: Array[Vector2i] = []
var enemies: Array = []
var items: Array = []
var stairs_cell: Vector2i = Vector2i(-1, -1)
var reserved_stairs_cell: Vector2i = Vector2i(-1, -1)
var stairs_visible: bool = false
var floor_number: int = 1
var turn_number: int = 1
var player_cell: Vector2i = Vector2i.ZERO
var player_position_world: Vector2 = Vector2.ZERO
var player_stats: Dictionary = {}
var current_spawn_plan: Dictionary = {}
var previous_spawn_plan: Dictionary = {}
var player_defending: bool = false
var status_text: String = ""
var active_path: Array[Vector2i] = []
var selected_path: Array[Vector2i] = []
var selected_target_cell: Vector2i = Vector2i(-1, -1)
var action_target_enemy_cell: Vector2i = Vector2i(-1, -1)
var action_pending_attack: bool = false
var busy: bool = false
var enemy_move_active: bool = false
var enemy_move_index: int = -1
var enemy_move_target: Vector2 = Vector2.ZERO
var feedback_events: Array[Dictionary] = []
var player_flash_time: float = 0.0
var player_step_pulse: float = 0.0
var screen_shake_time: float = 0.0
var reward_choices: Array[Dictionary] = []

var camera: Camera2D
var status_label: Label
var floor_label: Label
var turn_label: Label
var hp_label: Label
var stats_label: Label
var enemy_label: Label
var action_box: HBoxContainer
var wait_button: Button
var defend_button: Button
var player_hp_bar: ProgressBar
var pause_overlay: Control
var reward_overlay: Control
var game_over_overlay: Control
var reward_box: VBoxContainer
var game_over_summary: Label


func _ready() -> void:
	name = "RoguelikeGame"
	rng.randomize()
	create_camera()
	create_ui()
	start_new_run()


func _process(delta: float) -> void:
	update_camera(delta)
	var needs_redraw: bool = update_feedback(delta)
	if not active_path.is_empty() and game_state == GameState.PLAYING:
		update_player_movement(delta)
		needs_redraw = true
	if enemy_move_active and game_state == GameState.PLAYING:
		update_enemy_movement(delta)
		needs_redraw = true
	if needs_redraw:
		queue_redraw()
	layout_overlay(pause_overlay)
	layout_overlay(reward_overlay)
	layout_overlay(game_over_overlay)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if game_state == GameState.PLAYING and not busy:
			open_pause_menu()
		elif game_state == GameState.PAUSE_MENU:
			resume_game()
		return
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	if game_state != GameState.PLAYING:
		set_status("Choose from the current menu before continuing.")
		return
	if busy:
		set_status("Wait for the current action to finish.")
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
	add_child(camera)


func create_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "UI"
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.name = "StatusPanel"
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(405, 238)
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
	title.text = "Isometric Roguelike"
	title.add_theme_font_size_override("font_size", 23)
	box.add_child(title)

	floor_label = Label.new()
	box.add_child(floor_label)
	turn_label = Label.new()
	box.add_child(turn_label)
	hp_label = Label.new()
	box.add_child(hp_label)
	player_hp_bar = ProgressBar.new()
	player_hp_bar.show_percentage = false
	player_hp_bar.custom_minimum_size = Vector2(0, 14)
	box.add_child(player_hp_bar)
	stats_label = Label.new()
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(stats_label)
	enemy_label = Label.new()
	box.add_child(enemy_label)
	action_box = HBoxContainer.new()
	action_box.add_theme_constant_override("separation", 8)
	box.add_child(action_box)
	wait_button = Button.new()
	wait_button.text = "Wait"
	wait_button.custom_minimum_size = Vector2(92, 34)
	wait_button.pressed.connect(wait_turn)
	action_box.add_child(wait_button)
	defend_button = Button.new()
	defend_button.text = "Defend"
	defend_button.custom_minimum_size = Vector2(92, 34)
	defend_button.pressed.connect(defend_turn)
	action_box.add_child(defend_button)
	status_label = Label.new()
	status_label.name = "StatusLabel"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status_label)

	create_pause_overlay(canvas)
	create_reward_overlay(canvas)
	create_game_over_overlay(canvas)


func create_pause_overlay(canvas: CanvasLayer) -> void:
	pause_overlay = build_overlay_root("PauseOverlay")
	canvas.add_child(pause_overlay)
	var box := build_overlay_box(pause_overlay, Vector2(380, 300), "Paused")
	var resume_button := add_overlay_button(box, "Resume")
	resume_button.pressed.connect(resume_game)
	var restart_button := add_overlay_button(box, "Restart")
	restart_button.pressed.connect(start_new_run)
	var menu_button := add_overlay_button(box, "Main Menu")
	menu_button.pressed.connect(return_to_main_menu)


func create_reward_overlay(canvas: CanvasLayer) -> void:
	reward_overlay = build_overlay_root("RewardOverlay")
	canvas.add_child(reward_overlay)
	reward_box = build_overlay_box(reward_overlay, Vector2(540, 390), "Choose One Upgrade")


func create_game_over_overlay(canvas: CanvasLayer) -> void:
	game_over_overlay = build_overlay_root("GameOverOverlay")
	canvas.add_child(game_over_overlay)
	var box := build_overlay_box(game_over_overlay, Vector2(460, 330), "Game Over")
	game_over_summary = Label.new()
	game_over_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(game_over_summary)
	var restart_button := add_overlay_button(box, "Restart")
	restart_button.pressed.connect(start_new_run)
	var menu_button := add_overlay_button(box, "Main Menu")
	menu_button.pressed.connect(return_to_main_menu)


func build_overlay_root(root_name: String) -> Control:
	var root := Control.new()
	root.name = root_name
	root.visible = false
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.68)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	return root


func build_overlay_box(root: Control, size: Vector2, title_text: String) -> VBoxContainer:
	var center := root.get_node("Center") as CenterContainer
	var panel := PanelContainer.new()
	panel.custom_minimum_size = size
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	return box


func add_overlay_button(box: VBoxContainer, button_text: String) -> Button:
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(220, 42)
	box.add_child(button)
	return button


func start_new_run() -> void:
	floor_number = 1
	turn_number = 1
	player_stats = {"max_hp": 16, "hp": 16, "attack": 4, "defense": 1, "max_ap": 4, "ap": 4}
	current_spawn_plan.clear()
	previous_spawn_plan.clear()
	player_defending = false
	game_state = GameState.PLAYING
	previous_state = GameState.PLAYING
	busy = false
	active_path.clear()
	selected_path.clear()
	feedback_events.clear()
	player_flash_time = 0.0
	screen_shake_time = 0.0
	set_all_overlays(false)
	generate_floor()
	set_status("Floor 1 begins. Defeat all monsters, collect items, and find the stairs.")
	update_ui()
	queue_redraw()


func set_all_overlays(should_show: bool) -> void:
	pause_overlay.visible = should_show
	reward_overlay.visible = should_show
	game_over_overlay.visible = should_show


func generate_floor() -> void:
	clear_floor_state()
	current_spawn_plan = build_spawn_plan_for_current_floor()
	var generator = RoguelikeFloorGenerator.new(rng)
	var generated: Dictionary = generator.generate(floor_number, MAX_GENERATION_ATTEMPTS, current_spawn_plan)
	apply_generated_floor(generated)
	turn_number = 1
	begin_player_turn()
	selected_path.clear()
	selected_target_cell = Vector2i(-1, -1)
	status_text = "Floor %d. Defeat all monsters to reveal stairs." % floor_number


func build_spawn_plan_for_current_floor() -> Dictionary:
	clamp_player_stats()
	var director = RoguelikeDifficultyDirector.new()
	var plan: Dictionary = director.create_spawn_plan(floor_number, player_stats, previous_spawn_plan)
	previous_spawn_plan = plan.duplicate(true)
	return plan


func begin_player_turn() -> void:
	player_defending = false
	player_stats["ap"] = int(player_stats.get("max_ap", 1))
	clamp_player_stats()
	busy = false
	if game_state == GameState.PLAYING:
		status_text = "Your turn. Spend AP on movement, attacks, wait, or defend."
	update_ui()


func clear_floor_state() -> void:
	blocked_cells.clear()
	enemies.clear()
	items.clear()
	stairs_cell = Vector2i(-1, -1)
	reserved_stairs_cell = Vector2i(-1, -1)
	stairs_visible = false
	active_path.clear()
	selected_path.clear()
	feedback_events.clear()
	enemy_move_active = false
	enemy_move_index = -1
	action_target_enemy_cell = Vector2i(-1, -1)
	action_pending_attack = false
	busy = false


func apply_generated_floor(generated: Dictionary) -> void:
	grid_width = int(generated["width"])
	grid_height = int(generated["height"])
	blocked_cells = (generated["blocked"] as Array).duplicate()
	player_cell = generated["spawn"]
	player_position_world = cell_to_world(player_cell)
	camera.position = player_position_world
	reserved_stairs_cell = generated["stairs"]
	var monster_cells: Array = generated["monsters"]
	var enemy_weights: Dictionary = current_spawn_plan.get("enemy_weights", {"Grunt": 5, "Scout": 2, "Brute": 1})
	var challenge_bonus: int = int(current_spawn_plan.get("challenge_bonus", 0))
	var elite_modifier_chance: float = clampf(float(current_spawn_plan.get("elite_modifier_chance", 0.0)), 0.0, 1.0)
	for cell in monster_cells:
		var type_name: String = choose_weighted_enemy_type(enemy_weights)
		var elite_modifier: String = choose_elite_modifier(elite_modifier_chance)
		var enemy = RoguelikeEnemyScript.create(type_name, cell, floor_number, cell_to_world(cell), challenge_bonus, elite_modifier)
		enemies.append(enemy)
	var item_cells: Array = generated["items"]
	for cell in item_cells:
		var effect: String = choose_item_effect(float(current_spawn_plan.get("support_item_bias", 0.2)))
		items.append(RoguelikeItemScript.create(effect, cell, floor_number, cell_to_world(cell)))


func choose_weighted_enemy_type(enemy_weights: Dictionary) -> String:
	var total_weight: int = 0
	for enemy_type in enemy_weights.keys():
		total_weight += max(0, int(enemy_weights[enemy_type]))
	if total_weight <= 0:
		return "Grunt"
	var roll: int = rng.randi_range(1, total_weight)
	var cumulative: int = 0
	for enemy_type in enemy_weights.keys():
		cumulative += max(0, int(enemy_weights[enemy_type]))
		if roll <= cumulative:
			return String(enemy_type)
	return "Grunt"


func choose_elite_modifier(elite_modifier_chance: float) -> String:
	if rng.randf() >= clampf(elite_modifier_chance, 0.0, 1.0):
		return ""
	var modifiers: Array[String] = ["Swift", "Fierce", "Armored", "Vital"]
	return modifiers[rng.randi_range(0, modifiers.size() - 1)]


func choose_item_effect(support_bias: float) -> String:
	var support_effects: Array[String] = ["heal", "max_hp"]
	var upgrade_effects: Array[String] = ["attack", "defense", "max_ap"]
	if rng.randf() < clampf(support_bias, 0.0, 1.0):
		return support_effects[rng.randi_range(0, support_effects.size() - 1)]
	return upgrade_effects[rng.randi_range(0, upgrade_effects.size() - 1)]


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
		spend_ap(1)
		add_cell_feedback(player_cell, Color(0.22, 0.60, 1.0), 0.22, "step")
		if active_path.is_empty():
			finish_player_action()


func update_enemy_movement(delta: float) -> void:
	if enemy_move_index < 0 or enemy_move_index >= enemies.size():
		enemy_move_active = false
		return
	var enemy = enemies[enemy_move_index]
	enemy.world_position = enemy.world_position.move_toward(enemy_move_target, ENEMY_MOVE_SPEED * delta)
	if enemy.world_position.distance_to(enemy_move_target) <= 0.5:
		enemy.world_position = enemy_move_target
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
	for enemy in enemies:
		if enemy.flash_time > 0.0:
			enemy.flash_time = maxf(0.0, enemy.flash_time - delta)
			changed = true
	for i: int in range(feedback_events.size() - 1, -1, -1):
		feedback_events[i]["time"] = float(feedback_events[i]["time"]) - delta
		changed = true
		if float(feedback_events[i]["time"]) <= 0.0:
			feedback_events.remove_at(i)
	return changed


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
	var available_ap: int = current_ap()
	if path.size() > available_ap:
		if available_ap <= 0:
			set_status("Too far: %d AP available." % available_ap)
			add_cell_feedback(target_cell, Color(1.0, 0.18, 0.12), INVALID_FEEDBACK_DURATION, "AP")
			return
		path = path.slice(0, available_ap)
		action_target_enemy_cell = Vector2i(-1, -1)
		action_pending_attack = false
		begin_player_path(path, "Target is too far; moving as far as AP allows.")
		return
	action_target_enemy_cell = Vector2i(-1, -1)
	action_pending_attack = false
	begin_player_path(path, "Player is moving to %s." % format_cell(target_cell))


func start_enemy_action(enemy_index: int) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		set_status("That monster is no longer there.")
		return
	var enemy_cell: Vector2i = enemies[enemy_index].cell
	if is_adjacent(player_cell, enemy_cell):
		if current_ap() < ATTACK_AP_COST:
			set_status("Not enough AP to attack.")
			add_cell_feedback(enemy_cell, Color(1.0, 0.18, 0.12), INVALID_FEEDBACK_DURATION, "AP")
			return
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
	var available_ap: int = current_ap()
	if path.size() + ATTACK_AP_COST > available_ap:
		if available_ap <= 0:
			set_status("Need %d AP to approach and attack; %d available." % [path.size() + ATTACK_AP_COST, available_ap])
			add_cell_feedback(enemy_cell, Color(1.0, 0.18, 0.12), INVALID_FEEDBACK_DURATION, "AP")
			return
		action_target_enemy_cell = Vector2i(-1, -1)
		action_pending_attack = false
		var steps_to_move: int = mini(path.size(), available_ap)
		var partial_path: Array[Vector2i] = path.slice(0, steps_to_move)
		begin_player_path(partial_path, "Moving closer, but not enough AP to attack this turn.")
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
	if game_state == GameState.PLAYING:
		resolve_item_pickup()
		if stairs_visible and player_cell == stairs_cell:
			open_reward_selection()
			return
	if game_state == GameState.PLAYING:
		finish_player_phase_if_ap_empty()
	else:
		busy = false
	update_ui()
	queue_redraw()


func finish_player_phase_if_ap_empty() -> void:
	clamp_player_stats()
	if current_ap() <= 0:
		start_monster_turns.call_deferred()
	else:
		busy = false
		status_text = "Player has %d/%d AP remaining." % [current_ap(), max_ap()]


func spend_ap(amount: int) -> void:
	player_stats["ap"] = clampi(current_ap() - max(0, amount), 0, max_ap())
	update_ui()


func current_ap() -> int:
	return clampi(int(player_stats.get("ap", 0)), 0, max_ap())


func max_ap() -> int:
	return max(1, int(player_stats.get("max_ap", 1)))


func wait_turn() -> void:
	if game_state != GameState.PLAYING or busy:
		return
	busy = true
	spend_ap(current_ap())
	set_status("Player waits and lets the monsters act.")
	start_monster_turns.call_deferred()


func defend_turn() -> void:
	if game_state != GameState.PLAYING or busy:
		return
	busy = true
	player_defending = true
	spend_ap(current_ap())
	set_status("Player defends, reducing damage during the next enemy phase.")
	start_monster_turns.call_deferred()


func try_player_attack() -> void:
	if current_ap() < ATTACK_AP_COST:
		set_status("Not enough AP to attack.")
		return
	var target_index: int = enemy_at(action_target_enemy_cell)
	if target_index < 0:
		set_status("The targeted monster is gone.")
		return
	var enemy = enemies[target_index]
	if not is_adjacent(player_cell, enemy.cell):
		set_status("Player reached position but the monster is no longer adjacent.")
		return
	var damage: int = enemy.take_damage(int(player_stats["attack"]))
	spend_ap(ATTACK_AP_COST)
	add_attack_feedback(player_position_world, enemy.world_position, Color(1.0, 0.92, 0.25), "-%d" % damage)
	if enemy.hp <= 0:
		add_cell_feedback(enemy.cell, Color(1.0, 0.92, 0.25), ATTACK_FEEDBACK_DURATION, "KO")
		enemies.remove_at(target_index)
		set_status("Player defeats a %s." % enemy.get_display_name())
		if enemies.is_empty():
			spawn_stairs()
	else:
		set_status("Player hits a %s for %d." % [enemy.get_display_name(), damage])


func start_monster_turns() -> void:
	if game_state != GameState.PLAYING:
		busy = false
		return
	busy = true
	await get_tree().create_timer(0.16).timeout
	var enemy_index: int = 0
	while enemy_index < enemies.size():
		if game_state != GameState.PLAYING:
			break
		await monster_act(enemy_index)
		update_ui()
		queue_redraw()
		enemy_index += 1
		await get_tree().create_timer(0.10).timeout
	if game_state == GameState.PLAYING:
		player_defending = false
		turn_number += 1
		begin_player_turn()
	busy = false
	update_ui()
	queue_redraw()


func monster_act(enemy_index: int) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		return
	var enemy = enemies[enemy_index]
	enemy.refresh_ap()
	var guard: int = max(1, enemy.max_ap + 2)
	while guard > 0 and enemy_index < enemies.size() and game_state == GameState.PLAYING:
		guard -= 1
		enemy = enemies[enemy_index]
		enemy.clamp_stats()
		if enemy.ap <= 0:
			return
		if is_adjacent(enemy.cell, player_cell):
			if not enemy.can_spend_ap(enemy.attack_ap_cost):
				return
			enemy_attack_player(enemy)
			await get_tree().create_timer(ATTACK_FEEDBACK_DURATION).timeout
			if game_state != GameState.PLAYING:
				return
			continue
		if manhattan(enemy.cell, player_cell) > enemy.aggro_range:
			return
		var path: Array[Vector2i] = find_path_for_enemy(enemy_index, player_cell)
		if path.is_empty():
			add_cell_feedback(enemy.cell, Color(1.0, 0.65, 0.16), FEEDBACK_DURATION, "stuck")
			await get_tree().create_timer(0.08).timeout
			return
		var next_step: Vector2i = path[0]
		if next_step == player_cell:
			return
		if not enemy.spend_ap(1):
			return
		var old_cell: Vector2i = enemy.cell
		await animate_enemy_step(enemy_index, next_step)
		if enemy_index >= enemies.size() or game_state != GameState.PLAYING:
			return
		if enemies[enemy_index].cell == old_cell:
			return


func enemy_attack_player(enemy) -> void:
	if not enemy.spend_ap(enemy.attack_ap_cost):
		return
	var mitigation: int = DEFEND_DAMAGE_REDUCTION if player_defending else 0
	var damage: int = max(1, enemy.attack - int(player_stats["defense"]) - mitigation)
	player_stats["hp"] = max(0, int(player_stats["hp"]) - damage)
	player_flash_time = ATTACK_FEEDBACK_DURATION
	screen_shake_time = ATTACK_FEEDBACK_DURATION
	add_attack_feedback(enemy.world_position, player_position_world, Color(1.0, 0.22, 0.16), "-%d" % damage)
	status_text = "A %s hits you for %d." % [enemy.get_display_name(), damage]
	if int(player_stats["hp"]) <= 0:
		enter_game_over()


func animate_enemy_step(enemy_index: int, next_step: Vector2i) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		return
	var enemy = enemies[enemy_index]
	if is_blocked(next_step) or next_step == player_cell or enemy_cells_except(enemy_index).has(next_step):
		add_cell_feedback(enemy.cell, Color(1.0, 0.65, 0.16), FEEDBACK_DURATION, "stuck")
		return
	enemy.cell = next_step
	enemy_move_index = enemy_index
	enemy_move_target = cell_to_world(next_step)
	enemy_move_active = true
	add_cell_feedback(next_step, Color(0.90, 0.22, 0.18), 0.25, "")
	while enemy_move_active and enemy_move_index == enemy_index and enemy_index < enemies.size():
		await get_tree().process_frame
	if enemy_index < enemies.size():
		enemies[enemy_index].world_position = enemy_move_target
	add_cell_feedback(next_step, Color(0.90, 0.22, 0.18), 0.22, "step")


func resolve_item_pickup() -> void:
	var index: int = item_at(player_cell)
	if index < 0:
		return
	var item = items[index]
	var message: String = item.apply_to(player_stats)
	clamp_player_stats()
	items.remove_at(index)
	add_cell_feedback(player_cell, Color(0.42, 1.0, 0.45), FEEDBACK_DURATION, "+")
	set_status(message)


func spawn_stairs() -> void:
	stairs_visible = true
	stairs_cell = choose_stairs_cell()
	set_status("All monsters defeated. Stairs appeared. Step onto them for a reward.")
	add_cell_feedback(stairs_cell, Color(0.8, 0.65, 1.0), 1.2, "stairs")


func choose_stairs_cell() -> Vector2i:
	var reachable: Array[Vector2i] = flood_reachable_for(grid_width, grid_height, blocked_cells, player_cell)
	if reachable.has(reserved_stairs_cell) and enemy_at(reserved_stairs_cell) < 0 and item_at(reserved_stairs_cell) < 0:
		return reserved_stairs_cell
	for cell: Vector2i in reachable:
		if cell != player_cell and enemy_at(cell) < 0 and item_at(cell) < 0:
			return cell
	return player_cell


func open_reward_selection() -> void:
	game_state = GameState.REWARD_SELECTION
	busy = false
	reward_choices = build_reward_choices()
	for child in reward_box.get_children():
		if child.get_index() == 0:
			continue
		reward_box.remove_child(child)
		child.queue_free()
	var desc := Label.new()
	desc.name = "RewardDescription"
	desc.text = "Floor %d cleared. Select exactly one upgrade." % floor_number
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_box.add_child(desc)
	for i: int in reward_choices.size():
		var choice: Dictionary = reward_choices[i]
		var button := Button.new()
		button.text = "%s\n%s" % [choice["name"], choice["description"]]
		button.custom_minimum_size = Vector2(440, 58)
		button.pressed.connect(_on_reward_selected.bind(i))
		reward_box.add_child(button)
	reward_overlay.visible = true
	layout_overlay(reward_overlay)
	layout_overlay.bind(reward_overlay).call_deferred()
	update_ui()


func layout_overlay(overlay: Control) -> void:
	if overlay == null or not overlay.visible:
		return
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for child in overlay.get_children():
		if child is Control:
			(child as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func build_reward_choices() -> Array[Dictionary]:
	var pool: Array[Dictionary] = [
		{"type": "attack", "name": "Sharpen Blade", "description": "+1 Attack"},
		{"type": "defense", "name": "Brace Armor", "description": "+1 Defense"},
		{"type": "max_hp", "name": "Deep Breath", "description": "+3 Max HP and heal 3"},
		{"type": "heal", "name": "Second Wind", "description": "Recover 6 HP"},
		{"type": "max_ap", "name": "Long Stride", "description": "+1 Max AP"}
	]
	pool.shuffle()
	return pool.slice(0, 3)


func _on_reward_selected(index: int) -> void:
	if game_state != GameState.REWARD_SELECTION or index < 0 or index >= reward_choices.size():
		return
	apply_reward(reward_choices[index])
	floor_number += 1
	game_state = GameState.PLAYING
	reward_overlay.visible = false
	generate_floor()
	set_status("Upgrade applied. Floor %d begins." % floor_number)
	update_ui()
	queue_redraw()


func apply_reward(choice: Dictionary) -> void:
	match String(choice["type"]):
		"attack":
			player_stats["attack"] = int(player_stats["attack"]) + 1
		"defense":
			player_stats["defense"] = int(player_stats["defense"]) + 1
		"max_hp":
			player_stats["max_hp"] = int(player_stats["max_hp"]) + 3
			player_stats["hp"] = int(player_stats["hp"]) + 3
		"max_ap":
			player_stats["max_ap"] = int(player_stats["max_ap"]) + 1
		_:
			player_stats["hp"] = int(player_stats["hp"]) + 6
	clamp_player_stats()


func clamp_player_stats() -> void:
	player_stats["max_hp"] = max(1, int(player_stats.get("max_hp", 1)))
	player_stats["attack"] = max(1, int(player_stats.get("attack", 1)))
	player_stats["defense"] = max(0, int(player_stats.get("defense", 0)))
	player_stats["max_ap"] = clampi(int(player_stats.get("max_ap", 1)), 1, 12)
	player_stats["hp"] = clampi(int(player_stats.get("hp", player_stats["max_hp"])), 0, int(player_stats["max_hp"]))
	player_stats["ap"] = clampi(int(player_stats.get("ap", player_stats["max_ap"])), 0, int(player_stats["max_ap"]))


func open_pause_menu() -> void:
	previous_state = game_state
	game_state = GameState.PAUSE_MENU
	pause_overlay.visible = true
	layout_overlay(pause_overlay)
	layout_overlay.bind(pause_overlay).call_deferred()
	update_ui()


func resume_game() -> void:
	if game_state != GameState.PAUSE_MENU:
		return
	game_state = previous_state if previous_state != GameState.PAUSE_MENU else GameState.PLAYING
	pause_overlay.visible = false
	update_ui()


func enter_game_over() -> void:
	game_state = GameState.GAME_OVER
	busy = false
	active_path.clear()
	selected_path.clear()
	game_over_summary.text = "You reached floor %d. Restart begins a clean floor-one run." % floor_number
	game_over_overlay.visible = true
	layout_overlay(game_over_overlay)
	layout_overlay.bind(game_over_overlay).call_deferred()
	update_ui()
	queue_redraw()


func return_to_main_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_PATH)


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
	return find_path_with_occupancy(start, goal, avoid_enemies, -1)


func find_path_for_enemy(enemy_index: int, goal: Vector2i) -> Array[Vector2i]:
	var enemy = enemies[enemy_index]
	var path: Array[Vector2i] = find_path_with_occupancy(enemy.cell, goal, true, enemy_index)
	if not path.is_empty() and path[path.size() - 1] == goal:
		path.remove_at(path.size() - 1)
	return path


func find_path_with_occupancy(start: Vector2i, goal: Vector2i, avoid_enemies: bool, moving_enemy_index: int) -> Array[Vector2i]:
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
			if not in_bounds(next_cell) or is_blocked(next_cell):
				continue
			if avoid_enemies and next_cell != goal:
				var occupied_index: int = enemy_at(next_cell)
				if occupied_index >= 0 and occupied_index != moving_enemy_index:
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
	return cell.x >= 0 and cell.y >= 0 and cell.x < grid_width and cell.y < grid_height


func is_blocked(cell: Vector2i) -> bool:
	return blocked_cells.has(cell)


func enemy_at(cell: Vector2i) -> int:
	for i: int in enemies.size():
		if enemies[i].cell == cell:
			return i
	return -1


func item_at(cell: Vector2i) -> int:
	for i: int in items.size():
		if items[i].cell == cell:
			return i
	return -1


func enemy_cells_except(except_index: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i: int in enemies.size():
		if i == except_index:
			continue
		cells.append(enemies[i].cell)
	return cells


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
	if floor_label == null:
		return
	floor_label.text = "Floor: %d" % floor_number
	turn_label.text = "Turn: %d%s" % [turn_number, " (monsters acting)" if busy and active_path.is_empty() else ""]
	hp_label.text = "Player HP: %d/%d" % [int(player_stats.get("hp", 0)), int(player_stats.get("max_hp", 1))]
	player_hp_bar.max_value = int(player_stats.get("max_hp", 1))
	player_hp_bar.value = int(player_stats.get("hp", 0))
	stats_label.text = "Atk %d  Def %d  AP %d/%d%s" % [int(player_stats.get("attack", 0)), int(player_stats.get("defense", 0)), current_ap(), max_ap(), "  Defending" if player_defending else ""]
	if wait_button != null:
		var action_enabled: bool = game_state == GameState.PLAYING and not busy and current_ap() > 0
		wait_button.disabled = not action_enabled
		defend_button.disabled = not action_enabled
	enemy_label.text = "Monsters: %d  Items: %d%s" % [enemies.size(), items.size(), "  Stairs ready" if stairs_visible else ""]
	status_label.text = status_text


func add_cell_feedback(cell: Vector2i, color: Color, duration: float, text: String = "") -> void:
	if not in_bounds(cell):
		return
	feedback_events.append({"kind": "cell", "cell": cell, "color": color, "time": duration, "duration": duration, "text": text})
	queue_redraw()


func add_world_feedback(world_position: Vector2, color: Color, duration: float, text: String = "") -> void:
	feedback_events.append({"kind": "world", "world": world_position, "color": color, "time": duration, "duration": duration, "text": text})
	queue_redraw()


func add_attack_feedback(from_position: Vector2, to_position: Vector2, color: Color, text: String = "") -> void:
	feedback_events.append({"kind": "attack", "from": from_position, "to": to_position, "color": color, "time": ATTACK_FEEDBACK_DURATION, "duration": ATTACK_FEEDBACK_DURATION, "text": text})
	queue_redraw()


func _draw() -> void:
	draw_map()
	draw_path_highlight()
	draw_feedback_under_units()
	draw_stairs()
	draw_items()
	draw_trees()
	draw_enemies()
	draw_player()
	draw_feedback_over_units()


func draw_map() -> void:
	for y: int in grid_height:
		for x: int in grid_width:
			var cell := Vector2i(x, y)
			var center: Vector2 = cell_to_world(cell)
			var points: PackedVector2Array = diamond_points(center)
			var fill := Color(0.25, 0.58, 0.34) if (x + y + floor_number) % 2 == 0 else Color(0.21, 0.51, 0.31)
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
	for cell: Vector2i in blocked_cells:
		var base: Vector2 = cell_to_world(cell)
		draw_rect(Rect2(base + Vector2(-6.0, -18.0), Vector2(12.0, 28.0)), Color(0.32, 0.18, 0.08))
		draw_circle(base + Vector2(0.0, -30.0), 20.0, Color(0.04, 0.35, 0.12))
		draw_circle(base + Vector2(-13.0, -21.0), 14.0, Color(0.03, 0.28, 0.10))
		draw_circle(base + Vector2(13.0, -21.0), 14.0, Color(0.05, 0.42, 0.15))


func draw_items() -> void:
	for item in items:
		var center: Vector2 = item.world_position
		draw_flat_ellipse(center + Vector2(-13.0, -2.0), Vector2(26.0, 9.0), Color(0.02, 0.02, 0.02, 0.20))
		var color := Color(0.2, 0.95, 0.42)
		if item.effect_type == "attack":
			color = Color(1.0, 0.65, 0.20)
		elif item.effect_type == "defense":
			color = Color(0.55, 0.75, 1.0)
		elif item.effect_type == "max_ap":
			color = Color(0.75, 0.55, 1.0)
		draw_circle(center + Vector2(0.0, -16.0), 10.0, color)
		draw_string(ThemeDB.fallback_font, center + Vector2(-28.0, 11.0), item.display_name, HORIZONTAL_ALIGNMENT_CENTER, 56.0, 11, Color.WHITE)


func draw_stairs() -> void:
	if not stairs_visible:
		return
	var center: Vector2 = cell_to_world(stairs_cell)
	var points := diamond_points(center, 0.76)
	draw_colored_polygon(points, Color(0.55, 0.35, 0.95, 0.62))
	draw_polyline(points + PackedVector2Array([points[0]]), Color(0.9, 0.8, 1.0), 3.0)
	draw_string(ThemeDB.fallback_font, center + Vector2(-24.0, -10.0), "STAIRS", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 12, Color.WHITE)


func draw_enemies() -> void:
	for enemy in enemies:
		var center: Vector2 = enemy.world_position
		var flash_amount: float = enemy.flash_time / ATTACK_FEEDBACK_DURATION
		var base_color := Color(0.68, 0.12, 0.12)
		if enemy.enemy_type == "Scout":
			base_color = Color(0.90, 0.34, 0.12)
		elif enemy.enemy_type == "Brute":
			base_color = Color(0.47, 0.08, 0.09)
		elif enemy.enemy_type == "Raider":
			base_color = Color(0.62, 0.10, 0.40)
		var body_color: Color = base_color.lerp(Color(1.0, 0.95, 0.55), clampf(flash_amount, 0.0, 1.0))
		draw_flat_ellipse(center + Vector2(-18.0, -3.0), Vector2(36.0, 13.0), Color(0.02, 0.02, 0.02, 0.22))
		draw_circle(center + Vector2(0.0, -18.0), 17.0 + 2.0 * flash_amount, body_color)
		draw_circle(center + Vector2(-6.0, -22.0), 3.0, Color(1.0, 0.85, 0.20))
		draw_circle(center + Vector2(6.0, -22.0), 3.0, Color(1.0, 0.85, 0.20))
		draw_line(center + Vector2(-10.0, -9.0), center + Vector2(10.0, -9.0), Color(0.18, 0.02, 0.02), 2.0)
		draw_hp_bar(center + Vector2(-18.0, -47.0), 36.0, enemy.hp, enemy.max_hp)
		draw_string(ThemeDB.fallback_font, center + Vector2(-34.0, 12.0), enemy.get_display_name(), HORIZONTAL_ALIGNMENT_CENTER, 68.0, 11, Color.WHITE)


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
	draw_hp_bar(player_position_world + Vector2(-20.0, -50.0), 40.0, int(player_stats["hp"]), int(player_stats["max_hp"]))


func draw_hp_bar(top_left: Vector2, width: float, hp: int, max_hp: int) -> void:
	var ratio: float = 0.0 if max_hp <= 0 else clampf(float(hp) / float(max_hp), 0.0, 1.0)
	draw_rect(Rect2(top_left, Vector2(width, 5.0)), Color(0.08, 0.02, 0.02, 0.9))
	draw_rect(Rect2(top_left + Vector2(1.0, 1.0), Vector2((width - 2.0) * ratio, 3.0)), Color(0.12, 0.9, 0.24))
	draw_rect(Rect2(top_left, Vector2(width, 5.0)), Color(1.0, 1.0, 1.0, 0.65), false, 1.0)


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
