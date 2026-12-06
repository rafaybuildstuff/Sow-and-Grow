extends Area2D

@export var seed_price: int = 5
@export var fertilizer_price: int = 10
@export var sell_prompt_font_size: int = 8
@export var sell_prompt_scale: Vector2 = Vector2(0.25, 0.25)

@onready var prompt_label: Label = get_node_or_null("Label")
var shop_ui: Node = null
var shop_panel: Control = null
var seed_btn: Button = null
var fertilizer_btn: Button = null
var close_btn: Button = null

var sell_prompt_label: Label = null
var player_inside: Node = null
var _connected_hud: Node = null
var _is_closing: bool = false

func _ready() -> void:
	get_tree().paused = false
	_is_closing = false

	shop_ui = _find_shop_ui()
	shop_panel = find_child("ShopPanel", true, false) as Control
	seed_btn = find_child("SeedButton", true, false) as Button
	fertilizer_btn = find_child("FertilizerButton", true, false) as Button
	close_btn = find_child("CloseButton", true, false) as Button

	_set_shop_visible(false)

	if prompt_label != null:
		prompt_label.text = "[E]"
		prompt_label.visible = false

	_setup_sell_prompt_label()

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	if seed_btn != null and not seed_btn.pressed.is_connected(_on_seed_pressed):
		seed_btn.pressed.connect(_on_seed_pressed)
	if fertilizer_btn != null and not fertilizer_btn.pressed.is_connected(_on_fertilizer_pressed):
		fertilizer_btn.pressed.connect(_on_fertilizer_pressed)
	if close_btn != null and not close_btn.pressed.is_connected(_on_close_pressed):
		close_btn.pressed.connect(_on_close_pressed)

	_connect_hud_signal()
	_refresh_prompts()

func _find_shop_ui() -> Node:
	var n: Node = get_node_or_null("ShopUI")
	if n != null:
		return n
	n = find_child("ShopUI", true, false)
	if n != null:
		return n
	for child in get_children():
		if child is CanvasLayer:
			return child
	return null

func _set_shop_visible(is_open: bool) -> void:
	if shop_ui != null:
		shop_ui.process_mode = Node.PROCESS_MODE_ALWAYS
		if shop_ui is CanvasItem:
			(shop_ui as CanvasItem).visible = is_open
		elif shop_ui is CanvasLayer:
			(shop_ui as CanvasLayer).visible = is_open
	if shop_panel != null:
		shop_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		shop_panel.visible = is_open

func _is_shop_open() -> bool:
	if shop_ui != null:
		if shop_ui is CanvasItem and (shop_ui as CanvasItem).visible:
			return true
		if shop_ui is CanvasLayer and (shop_ui as CanvasLayer).visible:
			return true
	if shop_panel != null and shop_panel.visible:
		return true
	return false

func _setup_sell_prompt_label() -> void:
	sell_prompt_label = get_node_or_null("SellPromptLabel") as Label
	if sell_prompt_label == null:
		sell_prompt_label = Label.new()
		sell_prompt_label.name = "SellPromptLabel"
		add_child(sell_prompt_label)

	sell_prompt_label.text = "sell crop [f]"
	sell_prompt_label.visible = false
	sell_prompt_label.add_theme_font_size_override("font_size", sell_prompt_font_size)
	sell_prompt_label.scale = sell_prompt_scale

	if prompt_label != null:
		sell_prompt_label.position = prompt_label.position + Vector2(0.0, 10.0)

func _connect_hud_signal() -> void:
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud == _connected_hud:
		return
	if _connected_hud != null and is_instance_valid(_connected_hud) and _connected_hud.has_signal("stats_changed"):
		if _connected_hud.stats_changed.is_connected(_refresh_prompts):
			_connected_hud.stats_changed.disconnect(_refresh_prompts)
	_connected_hud = hud
	if _connected_hud != null and _connected_hud.has_signal("stats_changed"):
		if not _connected_hud.stats_changed.is_connected(_refresh_prompts):
			_connected_hud.stats_changed.connect(_refresh_prompts)

func _get_harvest_count() -> int:
	_connect_hud_signal()
	if _connected_hud != null and is_instance_valid(_connected_hud):
		var val: Variant = _connected_hud.get("harvested_crops")
		if val != null:
			return max(0, int(val))
	return 0

func _refresh_prompts() -> void:
	var can_show: bool = player_inside != null and is_instance_valid(player_inside) and not _is_shop_open()

	if prompt_label != null:
		prompt_label.visible = can_show

	if sell_prompt_label != null:
		sell_prompt_label.visible = can_show and _get_harvest_count() > 0

func _unhandled_input(event: InputEvent) -> void:
	if _is_shop_open():
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			close_shop()
			get_viewport().set_input_as_handled()
		return

	if player_inside == null or not is_instance_valid(player_inside):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		if _get_harvest_count() > 0:
			_sell_harvested_crops()
			get_viewport().set_input_as_handled()

func _sell_harvested_crops() -> void:
	_connect_hud_signal()
	if _connected_hud != null and is_instance_valid(_connected_hud) and _connected_hud.has_method("sell_all_harvested"):
		_connected_hud.sell_all_harvested()
	_refresh_prompts()

func _on_body_entered(body: Node) -> void:
	if body.has_method("set_nearby_shop"):
		player_inside = body
		body.set_nearby_shop(self)
		_refresh_prompts()

func _on_body_exited(body: Node) -> void:
	if body == player_inside:
		player_inside = null
	if is_instance_valid(body) and body.has_method("set_nearby_shop") and body.get("nearby_shop") == self:
		body.set_nearby_shop(null)
	_refresh_prompts()

func open_shop() -> void:
	_is_closing = false
	_set_shop_visible(true)
	if prompt_label != null:
		prompt_label.visible = false
	if sell_prompt_label != null:
		sell_prompt_label.visible = false
	get_tree().paused = true

func close_shop() -> void:
	_is_closing = false
	_set_shop_visible(false)
	get_tree().paused = false
	_refresh_prompts()

func _flash_button(btn: Control) -> void:
	if btn == null:
		return
	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0.0, 0.0, 0.0, 0.42)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.process_mode = Node.PROCESS_MODE_ALWAYS
	btn.add_child(shade)

	var tween := shade.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(shade, "color:a", 0.0, 0.16)
	tween.finished.connect(shade.queue_free)

func _on_seed_pressed() -> void:
	_flash_button(seed_btn)
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	var cur_seeds: int = int(hud.get("seeds")) if hud.get("seeds") != null else 0
	var max_s: int = int(hud.get("max_seeds")) if hud.get("max_seeds") != null else 5
	if cur_seeds >= max_s:
		return
	if hud.has_method("spend_money") and bool(hud.spend_money(seed_price)):
		if hud.has_method("add_seeds"):
			hud.add_seeds(1)

func _on_fertilizer_pressed() -> void:
	_flash_button(fertilizer_btn)
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	var cur_fert: int = int(hud.get("fertilizer")) if hud.get("fertilizer") != null else 0
	var max_f: int = int(hud.get("max_fertilizer")) if hud.get("max_fertilizer") != null else 5
	if cur_fert >= max_f:
		return
	if hud.has_method("spend_money") and bool(hud.spend_money(fertilizer_price)):
		if hud.has_method("add_fertilizer"):
			hud.add_fertilizer(1)

func _on_close_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	_flash_button(close_btn)
	close_shop()
