extends Area2D

enum Stage { GRASS, DIRT, SEEDED, GROWING, GROWN }

@export var hits_needed: int = 2
@export var grow_time_sec: float = 5.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var prompt_label: Label = get_node_or_null("PromptLabel")

var fertilize_label: Label = null
var stage: Stage = Stage.GRASS
var hit_count: int = 0
var is_fertilized: bool = false
var player_in_plot: Node = null
var _e_handled_this_frame: int = -1
var _z_handled_this_frame: int = -1

func _ready() -> void:
	input_pickable = true
	if prompt_label != null:
		prompt_label.add_theme_font_size_override("font_size", 10)
		prompt_label.visible = false
	_setup_fertilize_label()
	_apply_stage_visual()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	input_event.connect(_on_input_event)

func _setup_fertilize_label() -> void:
	fertilize_label = get_node_or_null("FertilizeLabel") as Label
	if fertilize_label == null:
		fertilize_label = Label.new()
		fertilize_label.name = "FertilizeLabel"
		add_child(fertilize_label)

	fertilize_label.text = "fertilize [z]"
	fertilize_label.visible = false
	fertilize_label.add_theme_font_size_override("font_size", 10)

	if prompt_label != null:
		fertilize_label.position = prompt_label.position + Vector2(0.0, -12.0)

func _unhandled_input(event: InputEvent) -> void:
	if player_in_plot == null or not is_instance_valid(player_in_plot):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			try_interact()
		elif event.keycode == KEY_Z:
			try_fertilize()

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not _is_player_in_shovel_anim():
		return
	if stage != Stage.GRASS:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hit_count += 1
		if hit_count >= hits_needed:
			hit_count = 0
			is_fertilized = false
			stage = Stage.DIRT
			_apply_stage_visual()
			_update_prompt()

func _is_player_in_shovel_anim() -> bool:
	var p: Node = _get_active_player()
	if p == null or not is_instance_valid(p):
		return false

	if p.get("has_shoval") == true or p.get("is_shoveling") == true:
		return true

	var p_anim: AnimatedSprite2D = p.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if p_anim != null and p_anim.animation != null:
		var lower_name: String = String(p_anim.animation).to_lower()
		if "shoval" in lower_name or "shovel" in lower_name:
			return true

	return false

func _get_active_player() -> Node:
	if player_in_plot != null and is_instance_valid(player_in_plot):
		return player_in_plot
	return get_tree().get_first_node_in_group("player")

func _on_body_entered(body: Node) -> void:
	if body is CharacterBody2D:
		player_in_plot = body
		if body.has_method("set_nearby_plot"):
			body.set_nearby_plot(self)
		_update_prompt()

func _on_body_exited(body: Node) -> void:
	if body == player_in_plot:
		player_in_plot = null
	if is_instance_valid(body) and body.has_method("set_nearby_plot") and body.get("nearby_plot") == self:
		body.set_nearby_plot(null)
	if prompt_label != null:
		prompt_label.visible = false
	if fertilize_label != null:
		fertilize_label.visible = false

func _get_hud() -> Node:
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud != null and is_instance_valid(hud):
		return hud
	return null

func _get_seed_count(hud: Node) -> int:
	if hud == null or not is_instance_valid(hud):
		return 0
	var val: Variant = hud.get("seeds")
	if val != null:
		return max(0, int(val))
	val = hud.get("seed_count")
	if val != null:
		return max(0, int(val))
	return 0

func _get_fertilizer_count(hud: Node) -> int:
	if hud == null or not is_instance_valid(hud):
		return 0
	var val: Variant = hud.get("fertilizer")
	if val != null:
		return max(0, int(val))
	return 0

func _use_one_seed(hud: Node) -> bool:
	if hud == null or not is_instance_valid(hud):
		return false
	if _get_seed_count(hud) <= 0:
		return false
	if hud.has_method("consume_seed"):
		return bool(hud.consume_seed(1))
	if hud.has_method("use_seed"):
		return bool(hud.use_seed(1))
	if hud.get("seeds") != null:
		hud.set("seeds", int(hud.get("seeds")) - 1)
		return true
	if hud.get("seed_count") != null:
		hud.set("seed_count", int(hud.get("seed_count")) - 1)
		return true
	return false

func try_fertilize() -> void:
	if player_in_plot == null or not is_instance_valid(player_in_plot):
		return

	var frame_now: int = Engine.get_process_frames()
	if _z_handled_this_frame == frame_now:
		return
	_z_handled_this_frame = frame_now

	if stage != Stage.SEEDED or is_fertilized:
		return

	var hud: Node = _get_hud()
	if hud != null and _get_fertilizer_count(hud) > 0 and hud.has_method("consume_fertilizer"):
		if bool(hud.consume_fertilizer(1)):
			is_fertilized = true
			_apply_stage_visual()
			_update_prompt()

func try_interact() -> void:
	if player_in_plot == null or not is_instance_valid(player_in_plot):
		return

	var frame_now: int = Engine.get_process_frames()
	if _e_handled_this_frame == frame_now:
		return
	_e_handled_this_frame = frame_now

	var hud: Node = _get_hud()

	if stage == Stage.DIRT:
		if not _use_one_seed(hud):
			_update_prompt()
			return
		is_fertilized = false
		stage = Stage.SEEDED
		_apply_stage_visual()
		_update_prompt()

	elif stage == Stage.SEEDED:
		var b_state: Variant = player_in_plot.get("bucket_state")
		if b_state != null and int(b_state) == 2:
			if player_in_plot.has_method("set_bucket_empty"):
				player_in_plot.set_bucket_empty()
			stage = Stage.GROWING
			_update_prompt()
			await get_tree().create_timer(grow_time_sec).timeout
			stage = Stage.GROWN
			_apply_stage_visual()
			_update_prompt()

	elif stage == Stage.GROWN:
		if hud != null and hud.has_method("add_harvested_crop"):
			hud.add_harvested_crop(1, is_fertilized)
		hit_count = 0
		is_fertilized = false
		stage = Stage.GRASS
		_apply_stage_visual()
		_update_prompt()

func _apply_stage_visual() -> void:
	if anim == null or anim.sprite_frames == null:
		return
	match stage:
		Stage.GRASS:
			if anim.sprite_frames.has_animation("grass"):
				anim.play("grass")
		Stage.DIRT:
			if anim.sprite_frames.has_animation("dirt"):
				anim.play("dirt")
		Stage.SEEDED, Stage.GROWING:
			if anim.sprite_frames.has_animation("seeded"):
				anim.play("seeded")
		Stage.GROWN:
			if anim.sprite_frames.has_animation("grown"):
				anim.play("grown")

func _update_prompt() -> void:
	if fertilize_label != null:
		fertilize_label.visible = false
	if prompt_label == null:
		return
	if player_in_plot == null or not is_instance_valid(player_in_plot):
		prompt_label.visible = false
		return

	var hud: Node = _get_hud()
	match stage:
		Stage.GRASS:
			prompt_label.visible = false
		Stage.DIRT:
			var has_seeds: bool = _get_seed_count(hud) > 0
			prompt_label.text = "[E]" if has_seeds else "No seeds"
			prompt_label.visible = true
		Stage.SEEDED:
			prompt_label.text = "Water needed [E]"
			prompt_label.visible = true
			if fertilize_label != null and not is_fertilized and _get_fertilizer_count(hud) > 0:
				fertilize_label.visible = true
		Stage.GROWING:
			prompt_label.text = "Growing..."
			prompt_label.visible = true
		Stage.GROWN:
			prompt_label.text = "Harvest [E]"
			prompt_label.visible = true
