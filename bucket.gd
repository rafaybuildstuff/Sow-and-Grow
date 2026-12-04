extends Area2D

@onready var prompt_label: Label = $Label
@onready var body_shape: CollisionShape2D = $StaticBody2D/CollisionShape2D

var is_taken: bool = false
var player_inside: Node = null

func _ready() -> void:
	prompt_label.text = "[E]"
	prompt_label.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.has_method("set_nearby_bucket"):
		player_inside = body
		body.set_nearby_bucket(self)
		_update_prompt()

func _on_body_exited(body: Node) -> void:
	if body == player_inside:
		player_inside = null
	if body.has_method("set_nearby_bucket") and body.nearby_bucket == self:
		body.set_nearby_bucket(null)
	prompt_label.visible = false

func _update_prompt() -> void:
	if player_inside == null:
		prompt_label.visible = false
		return

	if not is_taken and player_inside.bucket_state == player_inside.BucketState.NONE:
		prompt_label.visible = true
	elif is_taken and player_inside.bucket_state != player_inside.BucketState.NONE:
		prompt_label.visible = true
	else:
		prompt_label.visible = false

func take_bucket() -> void:
	is_taken = true
	visible = false
	prompt_label.visible = false
	if body_shape != null:
		body_shape.set_deferred("disabled", true)

func return_bucket() -> void:
	is_taken = false
	visible = true
	if body_shape != null:
		body_shape.set_deferred("disabled", false)
	_update_prompt()
