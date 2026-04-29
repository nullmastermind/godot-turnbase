extends Control

const GAME_SCENE_PATH := "res://roguelike_game.tscn"

var how_to_play_panel: PanelContainer


func _ready() -> void:
	name = "MainMenu"
	_build_ui()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.055, 0.075, 0.10)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root := CenterContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 420)
	root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Isometric Roguelike"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Clear monsters, claim upgrades, descend forever."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(subtitle)

	var start_button := Button.new()
	start_button.text = "Start"
	start_button.custom_minimum_size = Vector2(260, 46)
	start_button.pressed.connect(_on_start_pressed)
	box.add_child(start_button)

	var how_button := Button.new()
	how_button.text = "How to Play"
	how_button.custom_minimum_size = Vector2(260, 46)
	how_button.pressed.connect(_on_how_to_play_pressed)
	box.add_child(how_button)

	var exit_button := Button.new()
	exit_button.text = "Exit"
	exit_button.custom_minimum_size = Vector2(260, 46)
	exit_button.pressed.connect(_on_exit_pressed)
	box.add_child(exit_button)

	_build_how_to_play_panel()


func _build_how_to_play_panel() -> void:
	how_to_play_panel = PanelContainer.new()
	how_to_play_panel.visible = false
	how_to_play_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(how_to_play_panel)

	var overlay_bg := ColorRect.new()
	overlay_bg.color = Color(0.0, 0.0, 0.0, 0.72)
	overlay_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	how_to_play_panel.add_child(overlay_bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	how_to_play_panel.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 500)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "How to Play"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = "Movement: click a reachable ground tile to spend 1 AP per step; actions continue while AP remains.\nCombat: click adjacent monsters, or click a monster to approach and attack when you have enough AP for both. Damage uses Attack minus Defense and always deals at least 1.\nWait/Defend: wait spends remaining AP; defend spends remaining AP and reduces damage during the next monster phase only.\nItems: step onto pickups to immediately heal or improve stats.\nStairs: defeat every monster on the floor to reveal stairs, then step onto them.\nUpgrades: choose exactly one of three rewards to improve max AP, attack, defense, max HP, or recovery before the next floor.\nPause: press Escape during play for Resume, Restart, or Main Menu.\nGame Over: if HP reaches 0, choose Restart for a clean floor-one run or Main Menu to discard the run."
	box.add_child(body)

	var close_button := Button.new()
	close_button.text = "Back"
	close_button.custom_minimum_size = Vector2(180, 42)
	close_button.pressed.connect(_on_how_to_play_close_pressed)
	box.add_child(close_button)


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE_PATH)


func _on_how_to_play_pressed() -> void:
	how_to_play_panel.visible = true


func _on_how_to_play_close_pressed() -> void:
	how_to_play_panel.visible = false


func _on_exit_pressed() -> void:
	get_tree().quit()
