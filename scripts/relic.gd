extends CharacterBody2D
class_name Relic

## Relic behavior - sinks, attracted by magnet, caught by range

var relic_data: RelicData:
	set(value):
		relic_data = value
		if sprite:
			sprite.texture = relic_data.sprite if relic_data.sprite else null

@export var left_boundary: float = 80.0
@export var right_boundary: float = 640.0

var hook_reference: Hook = null
var is_caught: bool = false

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	call_deferred("find_hook")

func find_hook() -> void:
	var hooks = get_tree().get_nodes_in_group("hook")
	if hooks.size() > 0:
		hook_reference = hooks[0]

func _physics_process(delta: float) -> void:
	if not relic_data:
		return
	
	# If caught, don't process
	if is_caught:
		return
	
	# Sink slowly
	velocity.y = relic_data.sink_speed
	
	# Magnet attraction
	if hook_reference and is_instance_valid(hook_reference):
		var distance = global_position.distance_to(hook_reference.global_position)
		var magnet_strength = GameManager.get_magnet_strength()
		
		if magnet_strength >= relic_data.magnet_strength_required:
			if distance < relic_data.attraction_range:
				var direction = (hook_reference.global_position - global_position).normalized()
				var pull_strength = (1.0 - distance / relic_data.attraction_range) * 150.0
				velocity += direction * pull_strength * delta
	
	move_and_slide()
	
	# Clamp to boundaries
	if global_position.x < left_boundary:
		global_position.x = left_boundary
	elif global_position.x > right_boundary:
		global_position.x = right_boundary
	
	# Despawn if too deep or above surface
	if global_position.y > GameManager.get_max_depth() + 500 or global_position.y < 150:
		queue_free()

func get_caught() -> void:
	# Called by hook when relic is caught (range-based)
	is_caught = true
	
	# Disable physics
	set_physics_process(false)
	
	# Hide the relic (it was collected)
	visible = false
	
	# Delete after a moment
	await get_tree().create_timer(0.1).timeout
	queue_free()
