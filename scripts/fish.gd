extends CharacterBody2D
class_name Fish

## Fish behavior - fade in/out, proper bait/weight checking

var fish_data: FishData:
	set(value):
		fish_data = value
		if sprite:
			sprite.texture = fish_data.sprite
			sprite.scale = Vector2(0.08,0.08)*fish_data.weight
		if animation_player and not animation_player.has_animation_library(""):
			create_swim_animation()

@export var swim_pattern: int = 0
@export var left_boundary: float = 80.0
@export var right_boundary: float = 640.0
@export var detection_range: float = 120.0
@export var fade_duration: float = 0.5

var time: float = 0.0
var start_position: Vector2
var direction: int = 1
var hook_reference: Hook = null
var is_interested: bool = false
var is_caught: bool = false
var has_checked_interest: bool = false
var fade_timer: float = 0.0
var is_fading_in: bool = true
var is_fading_out: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	start_position = global_position
	swim_pattern = randi() % 3
	direction = 1 if randf() > 0.5 else -1
	
	collision_layer = 2
	collision_mask = 0
	
	# Start invisible for fade-in
	modulate.a = 0.0
	
	if not has_node("AnimationPlayer"):
		animation_player = AnimationPlayer.new()
		add_child(animation_player)
	
	if not animation_player.has_animation_library(""):
		create_swim_animation()
	
	call_deferred("find_hook")

func find_hook() -> void:
	var hooks = get_tree().get_nodes_in_group("hook")
	if hooks.size() > 0:
		hook_reference = hooks[0]

func _physics_process(delta: float) -> void:
	if not fish_data:
		return
	
	if is_caught:
		return
	
	# Handle fade in
	if is_fading_in:
		fade_timer += delta
		modulate.a = min(1.0, fade_timer / fade_duration)
		if fade_timer >= fade_duration:
			is_fading_in = false
			modulate.a = 1.0
	
	# Handle fade out
	if is_fading_out:
		fade_timer += delta
		modulate.a = max(0.0, 1.0 - (fade_timer / fade_duration))
		if fade_timer >= fade_duration:
			queue_free()
			return
	
	time += delta
	
	# Check interest ONLY ONCE when hook gets near
	if hook_reference and is_instance_valid(hook_reference) and not has_checked_interest:
		var distance = global_position.distance_to(hook_reference.global_position)
		
		if distance < detection_range and (hook_reference.current_state == Hook.State.SINKING or hook_reference.current_state == Hook.State.UNDERWATER):
			check_bait_interest()
			has_checked_interest = true
	
	# Swim behavior
	if is_interested and hook_reference and is_instance_valid(hook_reference):
		var direction_to_hook = (hook_reference.global_position - global_position).normalized()
		velocity = direction_to_hook * fish_data.swim_speed * 2.0
	else:
		swim_normal_pattern()
	
	# Fix sprite direction
	if abs(velocity.x) > 0.1:
		if velocity.x > 0:
			sprite.scale.x = -abs(sprite.scale.x)
		else:
			sprite.scale.x = abs(sprite.scale.x)
	
	move_and_slide()
	
	# Boundaries
	if global_position.x < left_boundary:
		global_position.x = left_boundary
		direction *= -1
		velocity.x = abs(velocity.x)
	elif global_position.x > right_boundary:
		global_position.x = right_boundary
		direction *= -1
		velocity.x = -abs(velocity.x)
	
	# Check if should despawn
	if abs(global_position.y - start_position.y) > 80000 or global_position.y < 235:
		start_fade_out()

func start_fade_out() -> void:
	if is_fading_out:
		return
	is_fading_out = true
	is_fading_in = false
	is_interested = false
	fade_timer = 0.0

func swim_normal_pattern() -> void:
	match swim_pattern:
		0:
			velocity.x = fish_data.swim_speed * direction
			velocity.y = sin(time * 2.0) * 15.0
		1:
			velocity.x = cos(time * fish_data.swim_speed * 0.04) * 40.0
			velocity.y = sin(time * fish_data.swim_speed * 0.04) * 40.0
		2:
			velocity.x = sin(time * 1.2) * 25.0
			velocity.y = fish_data.swim_speed * 0.4 * direction

func check_bait_interest() -> void:
	if not hook_reference:
		return
	
	# FIRST: Check if fish can fit on hook
	if not hook_reference.has_capacity_for(fish_data.weight):
		is_interested = false
		return
	
	# THEN: Check bait quality
	var bait_quality = hook_reference.get_current_bait_quality()
	var interest_chance: float
	
	if bait_quality >= fish_data.difficulty:
		interest_chance = 1.0
	else:
		interest_chance = float(bait_quality) / float(fish_data.difficulty) * 0.5
	
	if randf() < interest_chance:
		is_interested = true

func get_caught() -> void:
	is_caught = true
	is_interested = false
	is_fading_in = false
	is_fading_out = false
	modulate.a = 1.0
	set_physics_process(false)
	
	if animation_player:
		animation_player.stop()

func create_swim_animation() -> void:
	var anim = Animation.new()
	var track_idx = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track_idx, "Sprite2D:rotation")
	anim.track_insert_key(track_idx, 0.0, -0.05)
	anim.track_insert_key(track_idx, 0.5, 0.05)
	anim.track_insert_key(track_idx, 1.0, -0.05)
	anim.length = 1.0
	anim.loop_mode = Animation.LOOP_LINEAR
	
	var anim_library = AnimationLibrary.new()
	anim_library.add_animation("swim", anim)
	
	animation_player.add_animation_library("", anim_library)
	animation_player.play("swim")
