extends Area2D
class_name Hook

## Hook physics - proper bait/weight system, auto-reel when full

signal caught_fish(fish_data: FishData)
signal caught_relic(relic_data: RelicData)
signal reel_complete(total_value: int)
signal state_changed(new_state: State)

@export var horizontal_speed: float = 150.0
@export var horizontal_damping: float = 0.92
@export var max_horizontal_offset: float = 280.0
@export var auto_reel_speed: float = 750.0
@export var catch_range: float = 50.0

enum State { IDLE, SINKING, UNDERWATER, REELING }
var current_state: State = State.IDLE

var velocity: Vector2 = Vector2.ZERO
var target_depth: float = 0.0
var sink_speed: float = 100.0
var center_x: float = 360.0

var caught_items: Array = []
var caught_fish_nodes: Array = []
var current_weight: float = 0.0
var max_weight: float = 1.0

var stamina_timer: float = 0.0
var max_stamina: float = 10.0
var stamina_active: bool = false

var line_segments: Array[Vector2] = []
var line_segment_length: float = 20.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	max_weight = float(GameManager.get_hook_strength())
	max_stamina = GameManager.get_stamina_duration()
	target_depth = GameManager.get_max_depth()
	print(target_depth)
	update_sink_speed()
	create_animations()

func _physics_process(delta: float) -> void:
	match current_state:
		State.IDLE:
			handle_idle()
		State.SINKING:
			handle_sinking(delta)
		State.UNDERWATER:
			handle_underwater(delta)
		State.REELING:
			handle_reeling(delta)
	
	# Check for nearby fish/relics to catch
	if current_state == State.SINKING or current_state == State.UNDERWATER:
		check_nearby_catches()
	
	# Update attached fish positions
	update_attached_fish()

func handle_idle() -> void:
	if Input.is_action_just_pressed("cast_hook"):
		cast_hook()

func cast_hook() -> void:
	max_weight = float(GameManager.get_hook_strength())
	max_stamina = GameManager.get_stamina_duration()
	target_depth = GameManager.get_max_depth()
	print(target_depth)
	update_sink_speed()
	change_state(State.SINKING)
	velocity = Vector2.ZERO
	caught_items.clear()
	caught_fish_nodes.clear()
	current_weight = 0.0
	stamina_active = false
	stamina_timer = 0.0
	line_segments.clear()
	
	# Update max weight from upgrades
	max_weight = float(GameManager.get_hook_strength())
	
	SoundManager.play_sound("hook_water")
	if animation_player:
		animation_player.play("swing")

func handle_sinking(delta: float) -> void:
	var depth = abs(global_position.y - 150)
	var progress = depth / target_depth
	var adjusted_speed = sink_speed * (1.0 - progress * 0.6)
	velocity.y = adjusted_speed
	
	handle_horizontal_movement(delta)
	global_position += velocity * delta
	
	var offset_from_center = global_position.x - center_x
	if abs(offset_from_center) > max_horizontal_offset:
		global_position.x = center_x + sign(offset_from_center) * max_horizontal_offset
		velocity.x = 0
	
	update_line_physics()
	
	if depth >= target_depth:
		start_auto_reel()

func handle_underwater(delta: float) -> void:
	handle_horizontal_movement(delta)
	global_position.x += velocity.x * delta
	
	var offset_from_center = global_position.x - center_x
	if abs(offset_from_center) > max_horizontal_offset:
		global_position.x = center_x + sign(offset_from_center) * max_horizontal_offset
		velocity.x = 0
	
	update_line_physics()
	
	if stamina_active:
		stamina_timer += delta
		if stamina_timer >= max_stamina:
			start_auto_reel()
	
	# AUTO-REEL WHEN FULL
	if current_weight >= max_weight:
		start_auto_reel()

func handle_horizontal_movement(delta: float) -> void:
	var input_dir: float = 0.0
	if Input.is_action_pressed("move_left"):
		input_dir = -2.5
	elif Input.is_action_pressed("move_right"):
		input_dir = 2.5
	
	if input_dir != 0:
		velocity.x += input_dir * horizontal_speed * delta
	
	velocity.x *= horizontal_damping
	velocity.x = clamp(velocity.x, -200, 200)

func start_auto_reel() -> void:
	change_state(State.REELING)
	velocity.x = 0

func handle_reeling(delta: float) -> void:
	velocity.y = -auto_reel_speed 
	global_position.y += velocity.y * delta
	update_line_physics()
	
	if global_position.y <= 150:
		complete_catch()

func complete_catch() -> void:
	change_state(State.IDLE)
	
	var total_value: int = 0
	for item in caught_items:
		if item is FishData:
			total_value += item.sell_price
			var discovery_bonus = GameManager.discover_fish(item)
			if discovery_bonus > 0:
				SoundManager.play_sound("new_discovery")
				total_value += discovery_bonus
		elif item is RelicData:
			total_value += item.sell_price
			var discovery_bonus = GameManager.discover_relic(item)
			if discovery_bonus > 0:
				SoundManager.play_sound("new_discovery")
				total_value += discovery_bonus
	
	GameManager.add_money(total_value)
	reel_complete.emit(total_value)
	
	# Clean up attached fish
	for fish_node in caught_fish_nodes:
		if is_instance_valid(fish_node):
			fish_node.queue_free()
	caught_fish_nodes.clear()
	
	global_position = Vector2(center_x, 85)
	line_segments.clear()
	queue_redraw()

func check_nearby_catches() -> void:
	var fish_spawner = get_tree().get_first_node_in_group("fish_spawner")
	if not fish_spawner:
		return
	
	for child in fish_spawner.get_children():
		if child is Fish:
			var fish = child as Fish
			var distance = global_position.distance_to(fish.global_position)
			
			# Check if fish is close enough and interested
			if distance <= catch_range and fish.is_interested and not fish.is_caught:
				try_catch_fish(fish)
		
		elif child is Relic:
			var relic = child as Relic
			var distance = global_position.distance_to(relic.global_position)
			
			if distance <= catch_range and not relic.is_caught:
				try_catch_relic(relic)

func try_catch_fish(fish: Fish) -> void:
	if caught_fish_nodes.has(fish):
		return
	
	# Check capacity BEFORE catching
	if current_weight + fish.fish_data.weight > max_weight:
		return
	
	catch_fish_visual(fish)

func catch_fish_visual(fish: Fish) -> void:
	caught_items.append(fish.fish_data)
	current_weight += fish.fish_data.weight
	caught_fish_nodes.append(fish)
	
	fish.get_caught()
	
	SoundManager.play_sound("fish_nom")
	caught_fish.emit(fish.fish_data)
	
	if not stamina_active:
		stamina_active = true
		stamina_timer = 0.0
	
	if animation_player and animation_player.has_animation("catch"):
		animation_player.play("catch")
	
	# Check if now full - auto-reel
	if current_weight >= max_weight:
		start_auto_reel()

func try_catch_relic(relic: Relic) -> void:
	if current_weight + relic.relic_data.weight > max_weight:
		return
	
	caught_items.append(relic.relic_data)
	current_weight += relic.relic_data.weight
	
	relic.get_caught()
	
	SoundManager.play_sound("fish_nom")
	caught_relic.emit(relic.relic_data)
	
	# Check if now full - auto-reel
	if current_weight >= max_weight:
		start_auto_reel()

func get_current_bait_quality() -> int:
	return GameManager.get_bait_quality()

func has_capacity_for(weight: float) -> bool:
	return (current_weight + weight) <= max_weight

func update_attached_fish() -> void:
	var index = 0
	for fish_node in caught_fish_nodes:
		if is_instance_valid(fish_node):
			var angle = (float(index) / float(max(1, caught_fish_nodes.size()))) * TAU
			var offset = Vector2(cos(angle), sin(angle)) * 25.0
			fish_node.global_position = global_position + offset
			index += 1

func update_sink_speed() -> void:
	var weight = GameManager.get_hook_weight()
	sink_speed = 100.0 + (weight - 1) * 50.0

func update_line_physics() -> void:
	var rod_position = Vector2(center_x, 85)
	var distance = global_position.distance_to(rod_position)
	var segments_needed = int(distance / line_segment_length)
	
	line_segments.clear()
	line_segments.append(rod_position)
	
	for i in range(1, segments_needed):
		var t = float(i) / float(segments_needed)
		var point = rod_position.lerp(global_position, t)
		var curve_offset = sin(t * PI) * abs(velocity.x) * 0.1
		point.x += curve_offset
		line_segments.append(point)
	
	line_segments.append(global_position)
	queue_redraw()

func _draw() -> void:
	if line_segments.size() > 1:
		for i in range(line_segments.size() - 1):
			var start = to_local(line_segments[i])
			var end = to_local(line_segments[i + 1])
			draw_line(start, end, Color(0.4, 0.3, 0.2), 2.0)

func change_state(new_state: State) -> void:
	current_state = new_state
	state_changed.emit(new_state)

func create_animations() -> void:
	if not animation_player:
		animation_player = AnimationPlayer.new()
		add_child(animation_player)
	
	var swing_anim = Animation.new()
	var track_idx = swing_anim.add_track(Animation.TYPE_VALUE)
	swing_anim.track_set_path(track_idx, "Sprite2D:rotation")
	swing_anim.track_insert_key(track_idx, 0.0, -0.2)
	swing_anim.track_insert_key(track_idx, 0.3, 0.2)
	swing_anim.track_insert_key(track_idx, 0.6, 0.0)
	swing_anim.length = 0.6
	
	var anim_library = AnimationLibrary.new()
	anim_library.add_animation("swing", swing_anim)
	
	var catch_anim = Animation.new()
	var scale_track = catch_anim.add_track(Animation.TYPE_VALUE)
	catch_anim.track_set_path(scale_track, "Sprite2D:scale")
	catch_anim.track_insert_key(scale_track, 0.0, Vector2(0.08, 0.08))
	catch_anim.track_insert_key(scale_track, 0.1, Vector2(0.1, 0.1))
	catch_anim.track_insert_key(scale_track, 0.2, Vector2(0.08, 0.08))
	catch_anim.length = 0.2
	
	anim_library.add_animation("catch", catch_anim)
	animation_player.add_animation_library("", anim_library)

func is_at_surface() -> bool:
	return current_state == State.IDLE
