extends Node2D
class_name FishSpawner

## Spawns fish throughout their depth ranges

@export var spawn_interval: float = 1.5
@export var max_entities: int = 45
@export var pity_increase_rate: float = 0.1
@export var left_spawn_boundary: float = 80.0
@export var right_spawn_boundary: float = 640.0

var fish_scene: PackedScene
var relic_scene: PackedScene
var spawn_timer: float = 0.0
var active_entities: Array = []

func _ready() -> void:
	fish_scene = preload("res://scenes/fish.tscn")
	relic_scene = preload("res://scenes/relic.tscn")
	
	# Add to group so hook can find us
	add_to_group("fish_spawner")

func _process(delta: float) -> void:
	spawn_timer += delta
	if spawn_timer >= spawn_interval:
		spawn_timer = 0.0
		attempt_spawn()
	
	active_entities = active_entities.filter(func(e): return is_instance_valid(e))

func attempt_spawn() -> void:
	if active_entities.size() >= max_entities:
		return
	
	# Decide: fish or relic?
	var spawn_relic = randf() < 0.15 and GameManager.get_magnet_strength() > 0
	
	if spawn_relic:
		spawn_random_relic()
	else:
		spawn_random_fish()

func spawn_random_fish() -> void:
	# Get ALL fish that can spawn at current max depth
	var max_depth = GameManager.get_max_depth() * 2
	var eligible_fish: Array[FishData] = []
	
	for fish_data in GameManager.all_fish:
		# Fish is eligible if its min_depth is reachable
		if fish_data.min_depth <= max_depth:
			eligible_fish.append(fish_data)
	
	if eligible_fish.is_empty():
		return
	
	# Select fish with pity system
	var chosen_fish = select_with_pity(eligible_fish)
	if not chosen_fish:
		return
	
	# Spawn at random depth WITHIN the fish's range
	var spawn_min = max(chosen_fish.min_depth * 2, 250.0)  # At least below surface
	var spawn_max = min(chosen_fish.max_depth * 2, max_depth * 2)  # Not deeper than reachable
	var spawn_depth = randf_range(spawn_min, spawn_max)
	
	var fish = fish_scene.instantiate()
	add_child(fish)
	
	var x_pos = randf_range(left_spawn_boundary, right_spawn_boundary)
	fish.global_position = Vector2(x_pos, spawn_depth)
	fish.fish_data = chosen_fish
	fish.left_boundary = left_spawn_boundary
	fish.right_boundary = right_spawn_boundary
	
	active_entities.append(fish)
	
	# Reset pity for this fish
	GameManager.spawn_attempts[chosen_fish.fish_name] = 0
	
	# Increase pity for others
	for other_fish in GameManager.all_fish:
		if other_fish != chosen_fish:
			GameManager.spawn_attempts[other_fish.fish_name] += 1

func spawn_random_relic() -> void:
	var max_depth = GameManager.get_max_depth() * 2
	var eligible_relics: Array[RelicData] = []
	
	for relic_data in GameManager.all_relics:
		if relic_data.min_depth <= max_depth:
			if GameManager.get_magnet_strength() >= relic_data.magnet_strength_required:
				eligible_relics.append(relic_data)
	
	if eligible_relics.is_empty():
		return
	
	var chosen_relic = select_with_pity(eligible_relics)
	if not chosen_relic:
		return
	
	# Spawn within relic's range
	var spawn_min = max(chosen_relic.min_depth, 250.0) 
	var spawn_max = min(chosen_relic.max_depth, max_depth)
	var spawn_depth = randf_range(spawn_min, spawn_max)
	
	var relic = relic_scene.instantiate()
	add_child(relic)
	
	var x_pos = randf_range(left_spawn_boundary, right_spawn_boundary)
	relic.global_position = Vector2(x_pos, spawn_depth)
	relic.relic_data = chosen_relic
	relic.left_boundary = left_spawn_boundary
	relic.right_boundary = right_spawn_boundary
	
	active_entities.append(relic)
	
	GameManager.spawn_attempts[chosen_relic.relic_name] = 0
	
	for other_relic in GameManager.all_relics:
		if other_relic != chosen_relic:
			GameManager.spawn_attempts[other_relic.relic_name] += 1

func select_with_pity(candidates: Array) -> Resource:
	if candidates.is_empty():
		return null
	
	var weights: Array[float] = []
	var total_weight: float = 0.0
	
	for candidate in candidates:
		var species_name = candidate.fish_name if candidate is FishData else candidate.relic_name
		var pity = GameManager.spawn_attempts.get(species_name, 0)
		var weight = 1.0 + (pity * pity_increase_rate)
		weights.append(weight)
		total_weight += weight
	
	var random = randf() * total_weight
	var cumulative = 0.0
	
	for i in range(candidates.size()):
		cumulative += weights[i]
		if random <= cumulative:
			return candidates[i]
	
	return candidates[0]
