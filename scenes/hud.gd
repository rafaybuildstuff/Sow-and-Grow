extends CanvasLayer

signal stats_changed

@export var starting_seeds: int = 1
@export var starting_fertilizer: int = 0
@export var starting_money: int = 0
@export var max_seeds: int = 5
@export var max_fertilizer: int = 5
@export var crop_sell_price: int = 20
@export var fertilized_crop_sell_price: int = 25

@export var seed_label_path: NodePath = ^"SeedIcon/Label"
@export var fertilizer_label_path: NodePath = ^"FertilizerIcon/Label"
@export var harvest_label_path: NodePath = ^"HarvestLabel/Label"
@export var money_label_path: NodePath = ^"MoneyLabel/Label"

var seed_label: Label = null
var fertilizer_label: Label = null
var harvest_label: Label = null
var money_label: Label = null

var seeds: int = 0
var fertilizer: int = 0
var harvested_crops: int = 0
var fertilized_harvested_crops: int = 0
var money: int = 0

func _ready() -> void:
	add_to_group("hud")
	seeds = clampi(starting_seeds, 0, max_seeds)
	fertilizer = clampi(starting_fertilizer, 0, max_fertilizer)
	money = max(0, starting_money)

	seed_label = _get_label_safe(seed_label_path)
	fertilizer_label = _get_label_safe(fertilizer_label_path)
	harvest_label = _get_label_safe(harvest_label_path)
	money_label = _get_label_safe(money_label_path)

	_refresh_ui()

func _get_label_safe(path: NodePath) -> Label:
	if path.is_empty():
		return null
	var node: Node = get_node_or_null(path)
	if node is Label:
		return node as Label
	if node != null:
		var child_label: Node = node.get_node_or_null("Label")
		if child_label is Label:
			return child_label as Label
	return null

func add_seed(amount: int = 1) -> void:
	add_seeds(amount)

func add_seeds(amount: int) -> void:
	if amount <= 0:
		return
	var new_val: int = mini(max_seeds, seeds + amount)
	if new_val == seeds:
		return
	seeds = new_val
	_refresh_ui()
	stats_changed.emit()

func consume_seed(amount: int = 1) -> bool:
	if amount <= 0 or seeds < amount:
		return false
	seeds -= amount
	_refresh_ui()
	stats_changed.emit()
	return true

func add_fertilizer(amount: int = 1) -> void:
	if amount <= 0:
		return
	var new_val: int = mini(max_fertilizer, fertilizer + amount)
	if new_val == fertilizer:
		return
	fertilizer = new_val
	_refresh_ui()
	stats_changed.emit()

func consume_fertilizer(amount: int = 1) -> bool:
	if amount <= 0 or fertilizer < amount:
		return false
	fertilizer -= amount
	_refresh_ui()
	stats_changed.emit()
	return true

func add_harvested_crop(amount: int = 1, was_fertilized: bool = false) -> void:
	if amount <= 0:
		return
	harvested_crops += amount
	if was_fertilized:
		fertilized_harvested_crops = mini(harvested_crops, fertilized_harvested_crops + amount)
	_refresh_ui()
	stats_changed.emit()

func sell_all_harvested() -> int:
	if harvested_crops <= 0:
		return 0
	var fert_count: int = mini(fertilized_harvested_crops, harvested_crops)
	var normal_count: int = harvested_crops - fert_count
	var earned: int = (normal_count * crop_sell_price) + (fert_count * fertilized_crop_sell_price)
	harvested_crops = 0
	fertilized_harvested_crops = 0
	money += earned
	_refresh_ui()
	stats_changed.emit()
	return earned

func spend_money(amount: int) -> bool:
	if amount <= 0 or money < amount:
		return false
	money -= amount
	_refresh_ui()
	stats_changed.emit()
	return true

func _refresh_ui() -> void:
	if seed_label != null:
		seed_label.text = str(seeds)
	if fertilizer_label != null:
		fertilizer_label.text = str(fertilizer)
	if harvest_label != null:
		harvest_label.text = str(harvested_crops)
	if money_label != null:
		money_label.text = str(money)
