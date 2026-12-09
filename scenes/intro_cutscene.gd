extends Node2D

@export var play_on_start: bool = true
@export var pan_duration: float = 1.0

var cam: Camera2D = null
var ui_layer: CanvasLayer = null
var dialogue_label: Label = null
var _enter_hint: Label = null

var _player: Node = null
var _player_cam: Camera2D = null
var _is_playing: bool = false
var _advance_requested: bool = false
var _skip_all_requested: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	cam = find_child("Camera2D", true, false) as Camera2D
	ui_layer = find_child("CanvasLayer", true, false) as CanvasLayer
	if ui_layer != null:
		ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		dialogue_label = ui_layer.find_child("DialogueLabel", true, false) as Label
		if dialogue_label == null:
			dialogue_label = ui_layer.find_child("Label", true, false) as Label
		call_deferred("_create_enter_hint")

	if not play_on_start:
		if ui_layer != null:
			ui_layer.visible = false
		return

	call_deferred("_start_intro")

func _create_enter_hint() -> void:
	if ui_layer == null:
		return

	var panel: Control = ui_layer.find_child("PanelContainer", true, false) as Control
	if panel == null:
		panel = ui_layer.find_child("Panel", true, false) as Control

	_enter_hint = Label.new()
	_enter_hint.text = "[Enter]"
	_enter_hint.add_theme_font_size_override("font_size", 11)
	_enter_hint.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.85))
	_enter_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_enter_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

	ui_layer.add_child(_enter_hint)
	await get_tree().process_frame
	await get_tree().process_frame

	if not is_instance_valid(_enter_hint):
		return

	var hint_size: Vector2 = _enter_hint.get_combined_minimum_size()
	if panel != null and is_instance_valid(panel):
		var rect: Rect2 = panel.get_global_rect()
		_enter_hint.position = Vector2(
			rect.end.x - hint_size.x - 10.0,
			rect.end.y - hint_size.y - 8.0
		)
	else:
		var vp_size: Vector2 = get_viewport().get_visible_rect().size
		_enter_hint.position = Vector2(
			vp_size.x - hint_size.x - 16.0,
			vp_size.y - hint_size.y - 10.0
		)

func _find_target_pos(keywords: Array[String], fallback: Vector2) -> Vector2:
	var root: Node = get_tree().current_scene
	if root == null:
		root = get_parent()
	if root == null:
		return fallback
	for node in root.find_children("*", "Node2D", true, false):
		if node == self or node == cam:
			continue
		var lower: String = node.name.to_lower()
		for kw in keywords:
			if kw in lower:
				return (node as Node2D).global_position
	return fallback

func _start_intro() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player == null and get_tree().current_scene != null:
		_player = get_tree().current_scene.find_child("player", true, false)

	if _player != null:
		_player_cam = _player.find_child("Camera2D", true, false) as Camera2D

	if cam != null:
		cam.process_mode = Node.PROCESS_MODE_ALWAYS
		if _player_cam != null:
			cam.global_position = _player_cam.global_position
			cam.zoom = _player_cam.zoom
			_player_cam.enabled = false
		elif _player is Node2D:
			cam.global_position = (_player as Node2D).global_position
		cam.enabled = true
		cam.make_current()

	if ui_layer != null:
		ui_layer.visible = true

	if dialogue_label != null:
		dialogue_label.visible = true
		dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if dialogue_label.get_theme_font_size("font_size") < 14:
			dialogue_label.add_theme_font_size_override("font_size", 16)
		dialogue_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))

	get_tree().paused = true
	_is_playing = true
	await _run_sequence()
	_finish_intro()

func _run_sequence() -> void:
	var start_pos: Vector2 = cam.global_position if cam != null else global_position
	var beats: Array[Dictionary] = [
		{
			"speaker": "Me",
			"target": start_pos,
			"text": "Alright... Grandpa's old farm. Not much to look at, but if I hustle hard enough, this place might actually buy me that laptop."
		},
		{
			"speaker": "Me",
			"target": _find_target_pos(["farm_plot", "farm plot", "farm"], start_pos),
			"text": "This patch of dirt is my money-maker. Dig it up, drop some seeds, and let nature do the rest."
		},
		{
			"speaker": "Me",
			"target": _find_target_pos(["seed_shop", "shop"], start_pos),
			"text": "That stall over there runs the whole economy—grab seeds and fertilizer, then flip the harvest for cash."
		},
		{
			"speaker": "Me",
			"target": _find_target_pos(["bucket"], start_pos),
			"text": "Step one of not letting everything die: grab that bucket."
		},
		{
			"speaker": "Me",
			"target": _find_target_pos(["well"], start_pos),
			"text": "And keep it topped up right here at the well. No water, no payday."
		},
		{
			"speaker": "Game Maker",
			"target": start_pos,
			"text": "Oh, and before you start—we slipped 1 free seed into your pocket so you can actually start the business. First one's on us."
		}
	]

	for beat in beats:
		if _skip_all_requested:
			return
		if dialogue_label != null:
			dialogue_label.text = String(beat["speaker"]) + ": " + String(beat["text"])
		await _pan_to(beat["target"] as Vector2)
		if _skip_all_requested:
			return
		await _wait_for_advance()

func _pan_to(target_pos: Vector2) -> void:
	if cam == null:
		return
	if cam.global_position.distance_to(target_pos) < 2.0:
		return
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(cam, "global_position", target_pos, pan_duration)
	while tween.is_running():
		if _skip_all_requested or _advance_requested:
			tween.kill()
			cam.global_position = target_pos
			_advance_requested = false
			return
		await get_tree().process_frame

func _wait_for_advance() -> void:
	_advance_requested = false
	while not _advance_requested and not _skip_all_requested:
		await get_tree().process_frame
	_advance_requested = false

func _unhandled_input(event: InputEvent) -> void:
	if not _is_playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_skip_all_requested = true
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_E or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_advance_requested = true
			get_viewport().set_input_as_handled()

func _finish_intro() -> void:
	_is_playing = false
	if ui_layer != null and is_instance_valid(ui_layer):
		ui_layer.visible = false
	if is_instance_valid(_player_cam):
		_player_cam.enabled = true
		_player_cam.make_current()
	if cam != null and is_instance_valid(cam):
		cam.enabled = false
	get_tree().paused = false
	queue_free()
