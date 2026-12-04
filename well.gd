extends Area2D

@onready var prompt_label: Label = $Label

var player_inside: Node = null

func _ready() -> void:
	prompt_label.text = "[E]"
	prompt_label.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.has_method("set_nearby_well"):
		player_inside = body
		body.set_nearby_well(self)
		_update_prompt()

func _on_body_exited(body: Node) -> void:
	if body == player_inside:
		player_inside = null
	if body.has_method("set_nearby_well") and body.nearby_well == self:
		body.set_nearby_well(null)
	prompt_label.visible = false

func _update_prompt() -> void:
	if player_inside == null:
		prompt_label.visible = false
		return
	# Only show [E] when the player is holding an empty (E) bucket
	prompt_label.visible = player_inside.bucket_state == player_inside.BucketState.EMPTY

func on_bucket_filled() -> void:
	prompt_label.visible = false
