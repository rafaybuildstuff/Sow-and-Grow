extends CanvasLayer

@export var max_seeds: int = 5
@export var max_fertilizer: int = 5

@onready var seed_label: Label = $SeedCountLabel
@onready var fertilizer_label: Label = $FertilizerCountLabel

var seeds: int = 0
var fertilizers: int = 0

func _ready() -> void:
	_refresh_ui()

func add_seed(amount: int = 1) -> void:
	seeds = clampi(seeds + amount, 0, max_seeds)
	_refresh_ui()

func add_fertilizer(amount: int = 1) -> void:
	fertilizers = clampi(fertilizers + amount, 0, max_fertilizer)
	_refresh_ui()

func _refresh_ui() -> void:
	if seed_label != null:
		seed_label.text = str(seeds)
	if fertilizer_label != null:
		fertilizer_label.text = str(fertilizers)
