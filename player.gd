extends CharacterBody2D

enum BucketState { NONE, EMPTY, FULL }

@export var speed: float = 160.0
@export var interact_action: StringName = &"interact"

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var last_dir: Vector2 = Vector2.DOWN
var bucket_state: BucketState = BucketState.NONE

var nearby_bucket: Node = null
var nearby_well: Node = null
var nearby_shop: Node = null

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(interact_action):
		_try_interact()

	var input_dir: Vector2 = Input.get_vector("left", "right", "up", "down")

	if input_dir != Vector2.ZERO:
		velocity = input_dir.normalized() * speed
		last_dir = _snap_to_cardinal(input_dir)
		_play_walk_animation(last_dir)
	else:
		velocity = Vector2.ZERO
		_play_idle_animation(last_dir)

	move_and_slide()

func _try_interact() -> void:
	# Open Seed Shop if standing near it
	if nearby_shop != null and nearby_shop.has_method("open_shop"):
		nearby_shop.open_shop()
		return

	# Put bucket back if already holding one and standing at the bucket spot
	if bucket_state != BucketState.NONE and nearby_bucket != null and nearby_bucket.is_taken:
		bucket_state = BucketState.NONE
		nearby_bucket.return_bucket()
		_refresh_current_animation()
		return

	# Pick up bucket if not holding one
	if bucket_state == BucketState.NONE and nearby_bucket != null and not nearby_bucket.is_taken:
		bucket_state = BucketState.EMPTY
		nearby_bucket.take_bucket()
		_refresh_current_animation()
		return

	# Fill empty bucket at well -> turns into F (full) bucket
	if bucket_state == BucketState.EMPTY and nearby_well != null:
		bucket_state = BucketState.FULL
		if nearby_well.has_method("on_bucket_filled"):
			nearby_well.on_bucket_filled()
		_refresh_current_animation()
		return

func _refresh_current_animation() -> void:
	if velocity.length() > 0.01:
		_play_walk_animation(last_dir)
	else:
		_play_idle_animation(last_dir)

func _play_walk_animation(dir: Vector2) -> void:
	var target_anim := _get_movement_anim_name(dir, true)
	if not anim.sprite_frames.has_animation(target_anim):
		target_anim = _get_movement_anim_name(dir, false)
	anim.play(target_anim)

func _play_idle_animation(dir: Vector2) -> void:
	var target_anim := _get_movement_anim_name(dir, false)
	if not anim.sprite_frames.has_animation(target_anim):
		target_anim = _get_movement_anim_name(dir, false)
	anim.play(target_anim)

func _get_movement_anim_name(dir: Vector2, is_walk: bool) -> String:
	var dir_word := "down"
	if abs(dir.x) > abs(dir.y):
		dir_word = "left" if dir.x < 0.0 else "right"
	else:
		dir_word = "up" if dir.y < 0.0 else "down"

	if bucket_state == BucketState.NONE:
		return ("walking %s" if is_walk else "%s idle") % dir_word

	var bucket_letter := "e" if bucket_state == BucketState.EMPTY else "f"
	if is_walk:
		return "walking %s with %s bucket" % [dir_word, bucket_letter]
	else:
		return "idle with %s bucket" % bucket_letter

func _snap_to_cardinal(vec: Vector2) -> Vector2:
	if abs(vec.x) > abs(vec.y):
		return Vector2.LEFT if vec.x < 0.0 else Vector2.RIGHT
	else:
		return Vector2.UP if vec.y < 0.0 else Vector2.DOWN

func set_nearby_bucket(bucket: Node) -> void:
	nearby_bucket = bucket

func set_nearby_well(well: Node) -> void:
	nearby_well = well

func set_nearby_shop(shop: Node) -> void:
	nearby_shop = shop
