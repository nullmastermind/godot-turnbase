extends Node2D

const BOARD_SIZE := 8
const EMPTY := 0
const BLACK := 1
const WHITE := 2
const CELL_SIZE := 64.0
const BOARD_ORIGIN := Vector2(320, 64)
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

var board: Array = []
var current_player := BLACK
var human_player := BLACK
var ai_player := WHITE
var game_over := false
var ai_thinking := false
var status_text := "Your move"

var score_label: Label
var turn_label: Label
var status_label: Label


func _ready() -> void:
	create_ui()
	init_board()


func create_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.position = Vector2(32, 64)
	panel.custom_minimum_size = Vector2(220, 160)
	canvas.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Reversi"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)

	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 20)
	box.add_child(score_label)

	turn_label = Label.new()
	turn_label.add_theme_font_size_override("font_size", 18)
	box.add_child(turn_label)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status_label)

	var restart_button := Button.new()
	restart_button.text = "Restart"
	restart_button.pressed.connect(init_board)
	box.add_child(restart_button)


func init_board() -> void:
	board.clear()
	for y: int in BOARD_SIZE:
		var row: Array[int] = []
		for x: int in BOARD_SIZE:
			row.append(EMPTY)
		board.append(row)

	board[3][3] = WHITE
	board[3][4] = BLACK
	board[4][3] = BLACK
	board[4][4] = WHITE

	current_player = BLACK
	game_over = false
	ai_thinking = false
	status_text = "Your move"
	update_ui()
	queue_redraw()


func _draw() -> void:
	var board_rect := Rect2(BOARD_ORIGIN, Vector2(CELL_SIZE * BOARD_SIZE, CELL_SIZE * BOARD_SIZE))
	draw_rect(board_rect, Color(0.08, 0.45, 0.18))

	for i: int in BOARD_SIZE + 1:
		var offset := i * CELL_SIZE
		draw_line(BOARD_ORIGIN + Vector2(offset, 0), BOARD_ORIGIN + Vector2(offset, CELL_SIZE * BOARD_SIZE), Color.BLACK, 2.0)
		draw_line(BOARD_ORIGIN + Vector2(0, offset), BOARD_ORIGIN + Vector2(CELL_SIZE * BOARD_SIZE, offset), Color.BLACK, 2.0)

	if not game_over and current_player == human_player and not ai_thinking:
		for move: Vector2i in get_valid_moves(human_player):
			var hint_center := cell_center(move.x, move.y)
			draw_circle(hint_center, 8.0, Color(1.0, 0.88, 0.18, 0.8))

	for y: int in BOARD_SIZE:
		for x: int in BOARD_SIZE:
			var piece: int = board[y][x]
			if piece == EMPTY:
				continue
			var center := cell_center(x, y)
			var color := Color.BLACK if piece == BLACK else Color.WHITE
			var outline := Color(0.04, 0.04, 0.04) if piece == WHITE else Color(0.85, 0.85, 0.85)
			draw_circle(center, CELL_SIZE * 0.38, outline)
			draw_circle(center, CELL_SIZE * 0.34, color)


func _unhandled_input(event: InputEvent) -> void:
	if game_over or current_player != human_player or ai_thinking:
		return
	if not event is InputEventMouseButton:
		return

	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return

	var cell := position_to_cell(mouse_event.position)
	if cell.x < 0:
		return

	if apply_move(cell.x, cell.y, human_player):
		advance_turn()


func position_to_cell(mouse_position: Vector2) -> Vector2i:
	var local := mouse_position - BOARD_ORIGIN
	if local.x < 0.0 or local.y < 0.0:
		return Vector2i(-1, -1)
	var x := int(local.x / CELL_SIZE)
	var y := int(local.y / CELL_SIZE)
	if x >= BOARD_SIZE or y >= BOARD_SIZE:
		return Vector2i(-1, -1)
	return Vector2i(x, y)


func cell_center(x: int, y: int) -> Vector2:
	return BOARD_ORIGIN + Vector2((x + 0.5) * CELL_SIZE, (y + 0.5) * CELL_SIZE)


func get_valid_moves(player: int) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	for y: int in BOARD_SIZE:
		for x: int in BOARD_SIZE:
			if is_valid_move(x, y, player):
				moves.append(Vector2i(x, y))
	return moves


func is_valid_move(x: int, y: int, player: int) -> bool:
	return not get_flips_for_move(x, y, player).is_empty()


func get_flips_for_move(x: int, y: int, player: int) -> Array[Vector2i]:
	var flips: Array[Vector2i] = []
	if not in_bounds(x, y) or board[y][x] != EMPTY:
		return flips

	var opponent := other_player(player)
	for direction: Vector2i in DIRECTIONS:
		var path: Array[Vector2i] = []
		var cx := x + direction.x
		var cy := y + direction.y

		while in_bounds(cx, cy) and board[cy][cx] == opponent:
			path.append(Vector2i(cx, cy))
			cx += direction.x
			cy += direction.y

		if not path.is_empty() and in_bounds(cx, cy) and board[cy][cx] == player:
			flips.append_array(path)

	return flips


func apply_move(x: int, y: int, player: int) -> bool:
	var flips := get_flips_for_move(x, y, player)
	if flips.is_empty():
		status_text = "Invalid move"
		update_ui()
		return false

	board[y][x] = player
	for cell: Vector2i in flips:
		board[cell.y][cell.x] = player

	status_text = "Black moved" if player == BLACK else "White moved"
	update_ui()
	queue_redraw()
	return true


func advance_turn() -> void:
	if game_over:
		return

	current_player = other_player(current_player)
	var moves := get_valid_moves(current_player)
	if moves.is_empty():
		var skipped_player := current_player
		current_player = other_player(current_player)
		if get_valid_moves(current_player).is_empty():
			end_game()
			return
		status_text = "%s passes" % player_name(skipped_player)

	update_ui()
	queue_redraw()

	if current_player == ai_player:
		play_ai_turn()
	else:
		status_text = "Your move"
		update_ui()


func play_ai_turn() -> void:
	if game_over or ai_thinking:
		return
	ai_thinking = true
	status_text = "AI thinking..."
	update_ui()
	queue_redraw()

	await get_tree().create_timer(0.4).timeout
	if game_over:
		return

	var move := choose_ai_move()
	ai_thinking = false
	if move.x >= 0 and apply_move(move.x, move.y, ai_player):
		advance_turn()
	else:
		advance_turn()


func choose_ai_move() -> Vector2i:
	var moves := get_valid_moves(ai_player)
	if moves.is_empty():
		return Vector2i(-1, -1)

	var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(7, 0), Vector2i(0, 7), Vector2i(7, 7)]
	for corner: Vector2i in corners:
		if moves.has(corner):
			return corner

	var best_move := moves[0]
	var best_flips := -1
	for move: Vector2i in moves:
		var flip_count := get_flips_for_move(move.x, move.y, ai_player).size()
		if flip_count > best_flips:
			best_flips = flip_count
			best_move = move
	return best_move


func end_game() -> void:
	game_over = true
	var scores := count_pieces()
	if scores[BLACK] > scores[WHITE]:
		status_text = "Game Over - Black wins"
	elif scores[WHITE] > scores[BLACK]:
		status_text = "Game Over - White wins"
	else:
		status_text = "Game Over - Draw"
	update_ui()
	queue_redraw()


func count_pieces() -> Dictionary:
	var scores := {BLACK: 0, WHITE: 0}
	for y: int in BOARD_SIZE:
		for x: int in BOARD_SIZE:
			var piece: int = board[y][x]
			if piece == BLACK or piece == WHITE:
				scores[piece] += 1
	return scores


func update_ui() -> void:
	if score_label == null:
		return

	var scores := count_pieces()
	score_label.text = "Black: %d   White: %d" % [scores[BLACK], scores[WHITE]]
	turn_label.text = "Turn: %s" % player_name(current_player)
	status_label.text = status_text


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < BOARD_SIZE and y >= 0 and y < BOARD_SIZE


func other_player(player: int) -> int:
	return WHITE if player == BLACK else BLACK


func player_name(player: int) -> String:
	return "Black" if player == BLACK else "White"
