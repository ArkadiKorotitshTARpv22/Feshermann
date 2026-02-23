extends Node2D

## Main game controller

@onready var hook: Hook = $Hook
@onready var spawner: FishSpawner = $FishSpawner
@onready var camera: Camera2D = $Camera
@onready var ui_layer: CanvasLayer = $UILayer
@onready var money_label: Label = $UILayer/MoneyLabel
@onready var catches_label: Label = $UILayer/CatchesLabel
@onready var shop_button: Button = $UILayer/ShopButton
@onready var index_button: Button = $UILayer/IndexButton
@onready var fisherman: Sprite2D = $Fisherman

var shop_scene: PackedScene
var index_scene: PackedScene
var current_catches: Array = []
var shop_instance: ShopUI = null
var index_instance: FishIndex = null

func _ready() -> void:
	shop_scene = preload("res://scenes/shop.tscn")
	index_scene = preload("res://scenes/fish_index.tscn")
	
	hook.caught_fish.connect(_on_fish_caught)
	hook.caught_relic.connect(_on_relic_caught)
	hook.reel_complete.connect(_on_reel_complete)
	hook.state_changed.connect(_on_hook_state_changed)
	shop_button.pressed.connect(_on_shop_pressed)
	index_button.pressed.connect(_on_index_pressed)
	GameManager.money_changed.connect(_on_money_changed)
	GameManager.game_won.connect(_on_game_won)
	
	update_ui()
	update_button_visibility()
	

func _process(_delta: float) -> void:
	if hook.current_state == Hook.State.SINKING or hook.current_state == Hook.State.UNDERWATER or hook.current_state == Hook.State.REELING:
		var target_y = clamp(hook.global_position.y, 0, hook.global_position.y)
		camera.global_position.y = lerp(camera.global_position.y, target_y, 0.1)
	else:
		camera.global_position.y = lerp(camera.global_position.y, 0.0, 0.1)
	
	camera.global_position.x = 360

func _on_fish_caught(fish_data: FishData) -> void:
	current_catches.append(fish_data)
	update_catches_display()

func _on_relic_caught(relic_data: RelicData) -> void:
	current_catches.append(relic_data)
	update_catches_display()

func _on_reel_complete(total_value: int) -> void:
	if catches_label:
		if total_value > 0:
			catches_label.text = "Caught $" + str(total_value) + "!"
		else:
			catches_label.text = "Nothing caught..."
		
		await get_tree().create_timer(2.0).timeout
		catches_label.text = ""
	
	current_catches.clear()
	update_catches_display()

func update_catches_display() -> void:
	if not catches_label:
		return
	
	if current_catches.is_empty():
		catches_label.text = ""
		return
	
	var text = "Hook: "
	for item in current_catches:
		if item is FishData:
			text += item.fish_name + ", "
		elif item is RelicData:
			text += item.relic_name + ", "
	
	catches_label.text = text.trim_suffix(", ")

func _on_money_changed(_amount: int) -> void:
	update_ui()

func update_ui() -> void:
	if money_label:
		money_label.text = "$" + str(GameManager.money) + " / $" + str(GameManager.win_goal)

func _on_hook_state_changed(_new_state: Hook.State) -> void:
	update_button_visibility()

func update_button_visibility() -> void:
	var at_surface = hook.is_at_surface()
	shop_button.visible = at_surface
	index_button.visible = at_surface

func _on_shop_pressed() -> void:
	if shop_instance and is_instance_valid(shop_instance):
		return
	
	if not hook.is_at_surface():
		return
	
	shop_instance = shop_scene.instantiate()
	add_child(shop_instance)
	shop_instance.closed.connect(func(): shop_instance = null)

func _on_index_pressed() -> void:
	if index_instance and is_instance_valid(index_instance):
		return
	
	if not hook.is_at_surface():
		return
	
	index_instance = index_scene.instantiate()
	add_child(index_instance)
	index_instance.closed.connect(func(): index_instance = null)

func _on_game_won() -> void:
	if catches_label:
		catches_label.text = "YOU WIN! Goal Reached!"
	
	SoundManager.play_sound("game_end")
	
	await get_tree().create_timer(3.0).timeout
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
