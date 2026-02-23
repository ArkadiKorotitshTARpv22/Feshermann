extends Node

## Global game state manager

signal money_changed(new_amount: int)
signal fish_discovered(fish_data: FishData)
signal relic_discovered(relic_data: RelicData)
signal game_won

# Game state
var money: int = 90000:
	set(value):
		money = value
		money_changed.emit(money)
		if money >= win_goal:
			game_won.emit()

var win_goal: int = 100000

# Upgrade levels
var bait_quality: int = 1
var hook_strength: int = 1
var hook_weight: int = 1
var stamina: int = 1
var magnet_strength: int = 0

# Discovery tracking
var discovered_fish: Dictionary = {}
var discovered_relics: Dictionary = {}

# Pity system tracking
var spawn_attempts: Dictionary = {}

# All available content
var all_fish: Array[FishData] = []
var all_relics: Array[RelicData] = []
var all_upgrades: Array[UpgradeData] = []

func _ready() -> void:
	load_all_data()

func load_all_data() -> void:
	all_fish.clear()
	all_relics.clear()
	all_upgrades.clear()

	var fish_files = DirAccess.get_files_at("res://resources/fish/")
	for file in fish_files:
		if file.ends_with(".tres"):
			var fish = load("res://resources/fish/" + file) as FishData
			if fish:
				all_fish.append(fish)
				spawn_attempts[fish.fish_name] = 0

	var relic_files = DirAccess.get_files_at("res://resources/relics/")
	for file in relic_files:
		if file.ends_with(".tres"):
			var relic = load("res://resources/relics/" + file) as RelicData
			if relic:
				all_relics.append(relic)
				spawn_attempts[relic.relic_name] = 0

	var upgrade_files = DirAccess.get_files_at("res://resources/upgrades/")
	for file in upgrade_files:
		if file.ends_with(".tres"):
			var upgrade = load("res://resources/upgrades/" + file) as UpgradeData
			if upgrade:
				all_upgrades.append(upgrade)

func add_money(amount: int) -> void:
	money += amount

func spend_money(amount: int) -> bool:
	if money >= amount:
		money -= amount
		return true
	return false

func discover_fish(fish_data: FishData) -> int:
	if not discovered_fish.has(fish_data.fish_name):
		discovered_fish[fish_data.fish_name] = true
		fish_discovered.emit(fish_data)
		return fish_data.discovery_bonus
	return 0

func discover_relic(relic_data: RelicData) -> int:
	if not discovered_relics.has(relic_data.relic_name):
		discovered_relics[relic_data.relic_name] = true
		relic_discovered.emit(relic_data)
		return relic_data.discovery_bonus
	return 0

func get_bait_quality() -> int:
	return bait_quality

func get_hook_strength() -> int:
	return hook_strength

func get_hook_weight() -> float:
	return float(hook_weight)

func get_max_depth() -> float:
	return 500.0 * hook_weight

func get_stamina_duration() -> float:
	return 10.0 + (stamina - 1) * 5.0

func get_magnet_strength() -> int:
	return magnet_strength

func reset_game() -> void:
	money = 90000
	bait_quality = 1
	hook_strength = 1
	hook_weight = 1
	stamina = 1
	magnet_strength = 0
	discovered_fish.clear()
	discovered_relics.clear()
	spawn_attempts.clear()
	load_all_data()
