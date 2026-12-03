extends CharacterBody2D

@export var speed: float = 160.0
@export var shovel_action_duration: float = 0.35

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var last_dir: Vector2 = Vector2.DOWN
var is_using_shovel: bool = false
var shovel_timer: float = 0.0

func _physics_process(delta: float) -> void:
	if is_using_shovel:
		velocity = Vector2.ZERO
		shovel_timer -= delta
		if shovel_timer <= 0.0:
			is_using_shovel = false
			_play_idle_animation(last_dir)
		move_and_slide()
		return

	if Input.is_action_just_pressed("shoval"):
		_start_shovel_animation()
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var input_dir: Vector2 = Input.get_vector("left", "right", "up", "down")

	if input_dir != Vector2.ZERO:
		velocity = input_dir.normalized() * speed
		last_dir = _snap_to_cardinal(input_dir)
		_play_walk_animation(last_dir)
	else:
		velocity = Vector2.ZERO
		_play_idle_animation(last_dir)

	move_and_slide()

func _start_shovel_animation() -> void:
	is_using_shovel = true
	shovel_timer = shovel_action_duration
	if last_dir.x < 0.0:
		anim.play("with shoval left")
	elif last_dir.x > 0.0:
		anim.play("with shovel right")
	else:
		anim.play("with shovel right")

func _play_walk_animation(dir: Vector2) -> void:
	if abs(dir.x) > abs(dir.y):
		if dir.x < 0.0:
			anim.play("walking left")
		else:
			anim.play("walking right")
	else:
		if dir.y < 0.0:
			anim.play("walking up")
		else:
			anim.play("walking down")

func _play_idle_animation(dir: Vector2) -> void:
	if abs(dir.x) > abs(dir.y):
		if dir.x < 0.0:
			anim.play("left idle")
		else:
			anim.play("right idle")
	else:
		if dir.y < 0.0:
			anim.play("up idle")
		else:
			anim.play("down idle")

func _snap_to_cardinal(vec: Vector2) -> Vector2:
	if abs(vec.x) > abs(vec.y):
		return Vector2.LEFT if vec.x < 0.0 else Vector2.RIGHT
	else:
		return Vector2.UP if vec.y < 0.0 else Vector2.DOWN
