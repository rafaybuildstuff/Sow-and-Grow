extends Area2D

@onready var prompt_label: Label = $Label
@onready var shop_ui: CanvasLayer = $ShopUI
@onready var seed_btn: Button = $ShopUI/ShopPanel/SeedButton
@onready var fertilizer_btn: Button = $ShopUI/ShopPanel/FertilizerButton
@onready var close_btn: Button = $ShopUI/ShopPanel/CloseButton

var player_inside: Node = null

func _ready() -> void:
	prompt_label.text = "[E]"
	prompt_label.visible = false
	shop_ui.visible = false

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	seed_btn.pressed.connect(_on_seed_pressed)
	fertilizer_btn.pressed.connect(_on_fertilizer_pressed)
	close_btn.pressed.connect(close_shop)

func _on_body_entered(body: Node) -> void:
	if body.has_method("set_nearby_shop"):
		player_inside = body
		body.set_nearby_shop(self)
		prompt_label.visible = true

func _on_body_exited(body: Node) -> void:
	if body == player_inside:
		player_inside = null
	if body.has_method("set_nearby_shop") and body.nearby_shop == self:
		body.set_nearby_shop(null)
	prompt_label.visible = false

func open_shop() -> void:
	shop_ui.visible = true
	prompt_label.visible = false
	get_tree().paused = true

func close_shop() -> void:
	shop_ui.visible = false
	get_tree().paused = false
	if player_inside != null:
		prompt_label.visible = true

func _on_seed_pressed() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("add_seed"):
		hud.add_seed(1)

func _on_fertilizer_pressed() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("add_fertilizer"):
		hud.add_fertilizer(1)
