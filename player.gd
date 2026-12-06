extends CharacterBody2D

enum BucketState { NONE, EMPTY, FULL }

@export var speed: float = 160.0
@export var double_tap_window: float = 0.55

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var dig_sound: AudioStreamPlayer2D = get_node_or_null("DigSound") as AudioStreamPlayer2D

var facing_dir: String = "down"
var bucket_state: BucketState = BucketState.NONE
var has_shoval: bool = false

var nearby_bucket: Node = null
var nearby_well: Node = null
var nearby_shop: Node = null

var _last_click_time: float = -10.0
var _was_mouse_pressed: bool = false

func _ready() -> void:
	add_to_group("player")
	_update_animation(false)

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("shoval"):
		has_shoval = not has_shoval
		if has_shoval:
			bucket_state = BucketState.NONE
		_update_animation(velocity != Vector2.ZERO)

	var mouse_down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if mouse_down and not _was_mouse_pressed:
		if has_shoval:
			var now: float = Time.get_ticks_msec() / 1000.0
			if now - _last_click_time <= double_tap_window:
				if dig_sound != null and dig_sound.stream != null:
					dig_sound.pitch_scale = randf_range(0.95, 1.05)
					dig_sound.play()
				_last_click_time = -10.0
			else:
				_last_click_time = now
	_was_mouse_pressed = mouse_down

	if Input.is_action_just_pressed("interact"):
		if nearby_shop != null and nearby_shop.has_method("open_shop"):
			nearby_shop.open_shop()
			return
		if nearby_well != null and bucket_state == BucketState.EMPTY:
			fill_bucket()
			return
		if bucket_state != BucketState.NONE or nearby_bucket != null:
			_handle_bucket_interact()
			return

	var input_vec := _get_move_input()
	velocity = input_vec * speed
	move_and_slide()

	var is_moving := input_vec != Vector2.ZERO
	if is_moving:
		if abs(input_vec.x) > abs(input_vec.y):
			facing_dir = "right" if input_vec.x > 0.0 else "left"
		else:
			facing_dir = "down" if input_vec.y > 0.0 else "up"

	_update_animation(is_moving)

func _get_move_input() -> Vector2:
	var x := Input.get_axis("ui_left", "ui_right")
	var y := Input.get_axis("ui_up", "ui_down")
	if x == 0.0 and y == 0.0:
		if Input.is_key_pressed(KEY_A): x -= 1.0
		if Input.is_key_pressed(KEY_D): x += 1.0
		if Input.is_key_pressed(KEY_W): y -= 1.0
		if Input.is_key_pressed(KEY_S): y += 1.0
	return Vector2(x, y).normalized()

func _handle_bucket_interact() -> void:
	if bucket_state == BucketState.NONE and nearby_bucket != null:
		has_shoval = false
		if nearby_bucket.has_method("pick_up"):
			nearby_bucket.pick_up(self)
		elif nearby_bucket.has_method("pickup"):
			nearby_bucket.pickup(self)
		elif nearby_bucket.has_method("on_interact"):
			nearby_bucket.on_interact(self)
		bucket_state = BucketState.EMPTY
		_update_animation(false)

	elif bucket_state != BucketState.NONE:
		var is_full := bucket_state == BucketState.FULL
		if nearby_bucket != null:
			if nearby_bucket.has_method("put_back"):
				nearby_bucket.put_back(is_full)
			elif nearby_bucket.has_method("put_down"):
				nearby_bucket.put_down(is_full)
			elif nearby_bucket.has_method("drop_bucket"):
				nearby_bucket.drop_bucket(is_full)
		bucket_state = BucketState.NONE
		_update_animation(false)

func fill_bucket() -> void:
	if bucket_state == BucketState.EMPTY:
		var sfx: Node = find_child("fill_bucket_sound", true, false)
		if sfx == null:
			sfx = find_child("FillSound", true, false)
		if sfx == null and nearby_well != null:
			sfx = nearby_well.find_child("FillSound", true, false)
		if sfx != null and sfx.has_method("play"):
			sfx.play()

		if nearby_well != null:
			if nearby_well.has_method("fill_bucket"):
				nearby_well.fill_bucket()
			elif nearby_well.has_method("use_well"):
				nearby_well.use_well(self)

		bucket_state = BucketState.FULL
		_update_animation(false)

func set_nearby_bucket(bucket: Node) -> void:
	nearby_bucket = bucket

func set_nearby_well(well: Node) -> void:
	nearby_well = well

func set_nearby_shop(shop: Node) -> void:
	nearby_shop = shop

func _update_animation(is_moving: bool) -> void:
	if anim == null or anim.sprite_frames == null:
		return

	var target := ""
	if has_shoval:
		if is_moving:
			target = "walking " + facing_dir + " with shoval"
			if not anim.sprite_frames.has_animation(target):
				target = "walking " + facing_dir
		else:
			if facing_dir == "left" and anim.sprite_frames.has_animation("idle shoval left"):
				target = "idle shoval left"
			elif facing_dir == "right" and anim.sprite_frames.has_animation("idle shovel right"):
				target = "idle shovel right"
			elif anim.sprite_frames.has_animation("idle shoval"):
				target = "idle shoval"
			else:
				target = facing_dir + " idle"
	else:
		if is_moving:
			var suffix := ""
			if bucket_state == BucketState.EMPTY:
				suffix = " with e bucket"
			elif bucket_state == BucketState.FULL:
				suffix = " with f bucket"
			target = "walking " + facing_dir + suffix
		else:
			if bucket_state == BucketState.NONE:
				target = facing_dir + " idle"
			else:
				var suffix := " with e bucket" if bucket_state == BucketState.EMPTY else " with f bucket"
				target = "walking " + facing_dir + suffix

	if anim.sprite_frames.has_animation(target):
		if anim.animation != target:
			anim.play(target)
		if has_shoval or is_moving:
			if not anim.is_playing():
				anim.play()
		else:
			anim.stop()
			anim.frame = 0
