extends Node

@export var target_money: int = 50
@export var fade_duration: float = 1.2

var _triggered: bool = false
var _hud: Node = null
var _ui_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _content_box: VBoxContainer = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_find_hud")

func _find_hud() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		root = get_parent()
	if root != null:
		_hud = root.find_child("hud", true, false)
		if _hud == null:
			_hud = root.find_child("HUD", true, false)

func _process(_delta: float) -> void:
	if _triggered:
		return
	if _hud == null:
		_find_hud()
		return

	var current_money: int = _get_current_money()
	if current_money >= target_money:
		_triggered = true
		_start_ending()

func _get_current_money() -> int:
	if _hud == null:
		return 0
	for prop in ["money", "coins", "cash", "balance"]:
		var val: Variant = _hud.get(prop)
		if val != null and (typeof(val) == TYPE_INT or typeof(val) == TYPE_FLOAT):
			return int(val)
	# Fallback: parse digits from a Money/Cash Label if the variable name differs
	for lbl in _hud.find_children("*", "Label", true, false):
		var lower: String = lbl.name.to_lower()
		if "money" in lower or "cash" in lower or "coin" in lower or "$" in lbl.text:
			var digits: String = ""
			for ch in lbl.text:
				if ch >= "0" and ch <= "9":
					digits += ch
			if digits != "":
				return int(digits)
	return 0

func _start_ending() -> void:
	get_tree().paused = true
	_build_end_ui()

	# Fade screen to black
	var fade_tween: Tween = create_tween()
	fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_tween.tween_property(_fade_rect, "color:a", 1.0, fade_duration)
	await fade_tween.finished

	# Reveal "THE END" and the outro story
	var text_tween: Tween = create_tween()
	text_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	text_tween.tween_property(_content_box, "modulate:a", 1.0, 0.8)

func _build_end_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 120
	_ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(_ui_layer)

	var root_ctrl := Control.new()
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(root_ctrl)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	root_ctrl.add_child(_fade_rect)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.add_child(center)

	_content_box = VBoxContainer.new()
	_content_box.custom_minimum_size = Vector2(560, 0)
	_content_box.add_theme_constant_override("separation", 18)
	_content_box.modulate.a = 0.0
	center.add_child(_content_box)

	var title := Label.new()
	title.text = "THE END"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	_content_box.add_child(title)

	var story := Label.new()
	story.text = "From one free starter seed and a rusty bucket, we turned Grandpa's old patch of dirt into a real hustle—and finally saved up enough to buy that brand-new laptop!"
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 18)
	story.add_theme_color_override("font_color", Color(0.96, 0.96, 0.96))
	_content_box.add_child(story)

	var note := Label.new()
	note.text = "(This idea was not copied—it was originally made by us!)"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color(0.72, 0.85, 1.0))
	_content_box.add_child(note)

	var btn_holder := CenterContainer.new()
	_content_box.add_child(btn_holder)

	var replay_btn := Button.new()
	replay_btn.text = "Play Again"
	replay_btn.custom_minimum_size = Vector2(150, 38)
	replay_btn.pressed.connect(_on_replay_pressed)
	btn_holder.add_child(replay_btn)

func _on_replay_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
