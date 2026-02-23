extends CanvasLayer
class_name FishIndex

## Fish encyclopedia - FIXED doubling issue

signal closed

@onready var close_button: Button = $Panel/CloseButton
@onready var tab_container: TabContainer = $Panel/TabContainer
@onready var fish_list: VBoxContainer = $Panel/TabContainer/Fish/ScrollContainer/FishList
@onready var relic_list: VBoxContainer = $Panel/TabContainer/Relics/ScrollContainer/RelicList

var entries_created: bool = false

func _ready() -> void:
	close_button.pressed.connect(_on_close_pressed)
	
	# Only populate once
	if not entries_created:
		populate_index()
		entries_created = true

func populate_index() -> void:
	# Clear existing completely
	for child in fish_list.get_children():
		child.queue_free()
	for child in relic_list.get_children():
		child.queue_free()
	
	await get_tree().process_frame
	
	# Add all fish (only once)
	for fish_data in GameManager.all_fish:
		var entry = create_fish_entry(fish_data)
		fish_list.add_child(entry)
	
	# Add all relics (only once)
	for relic_data in GameManager.all_relics:
		var entry = create_relic_entry(relic_data)
		relic_list.add_child(entry)

func create_fish_entry(fish_data: FishData) -> PanelContainer:
	var container = PanelContainer.new()
	container.custom_minimum_size = Vector2(0, 120)
	
	var hbox = HBoxContainer.new()
	container.add_child(hbox)
	
	var discovered = GameManager.discovered_fish.has(fish_data.fish_name)
	
	var sprite_rect = TextureRect.new()
	sprite_rect.custom_minimum_size = Vector2(80, 80)
	sprite_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	
	if discovered:
		sprite_rect.texture = fish_data.sprite
	else:
		sprite_rect.modulate = Color(0.2, 0.2, 0.2)
		sprite_rect.texture = fish_data.sprite
	
	hbox.add_child(sprite_rect)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var name_label = Label.new()
	name_label.text = fish_data.fish_name if discovered else "???"
	name_label.add_theme_font_size_override("font_size", 20)
	vbox.add_child(name_label)
	
	if discovered:
		var rarity_label = Label.new()
		rarity_label.text = "Rarity: " + fish_data.rarity.capitalize()
		rarity_label.add_theme_font_size_override("font_size", 14)
		vbox.add_child(rarity_label)
		
		var price_label = Label.new()
		price_label.text = "Value: $" + str(fish_data.sell_price)
		price_label.add_theme_font_size_override("font_size", 14)
		vbox.add_child(price_label)
		
		var difficulty_label = Label.new()
		difficulty_label.text = "Difficulty: " + str(fish_data.difficulty) + "/5"
		difficulty_label.add_theme_font_size_override("font_size", 14)
		vbox.add_child(difficulty_label)
		
		var weight_label = Label.new()
		weight_label.text = "Weight: " + str(fish_data.weight)
		weight_label.add_theme_font_size_override("font_size", 14)
		vbox.add_child(weight_label)
		
		var depth_label = Label.new()
		depth_label.text = "Depth: %.0f-%.0fm" % [fish_data.min_depth, fish_data.max_depth]
		depth_label.add_theme_font_size_override("font_size", 12)
		vbox.add_child(depth_label)
	else:
		var unknown_label = Label.new()
		unknown_label.text = "Not discovered yet"
		unknown_label.add_theme_font_size_override("font_size", 14)
		vbox.add_child(unknown_label)
	
	hbox.add_child(vbox)
	return container

func create_relic_entry(relic_data: RelicData) -> PanelContainer:
	var container = PanelContainer.new()
	container.custom_minimum_size = Vector2(0, 120)
	
	var hbox = HBoxContainer.new()
	container.add_child(hbox)
	
	var discovered = GameManager.discovered_relics.has(relic_data.relic_name)
	
	var sprite_rect = TextureRect.new()
	sprite_rect.custom_minimum_size = Vector2(80, 80)
	sprite_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	
	if discovered:
		sprite_rect.texture = relic_data.sprite if relic_data.sprite else null
	else:
		sprite_rect.modulate = Color(0.2, 0.2, 0.2)
	
	hbox.add_child(sprite_rect)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var name_label = Label.new()
	name_label.text = relic_data.relic_name if discovered else "???"
	name_label.add_theme_font_size_override("font_size", 20)
	vbox.add_child(name_label)
	
	if discovered:
		var price_label = Label.new()
		price_label.text = "Value: $" + str(relic_data.sell_price)
		price_label.add_theme_font_size_override("font_size", 14)
		vbox.add_child(price_label)
		
		var weight_label = Label.new()
		weight_label.text = "Weight: " + str(relic_data.weight)
		weight_label.add_theme_font_size_override("font_size", 14)
		vbox.add_child(weight_label)
		
		var magnet_label = Label.new()
		magnet_label.text = "Magnet Required: " + str(relic_data.magnet_strength_required)
		magnet_label.add_theme_font_size_override("font_size", 14)
		vbox.add_child(magnet_label)
		
		var depth_label = Label.new()
		depth_label.text = "Depth: %.0f-%.0fm" % [relic_data.min_depth, relic_data.max_depth]
		depth_label.add_theme_font_size_override("font_size", 12)
		vbox.add_child(depth_label)
	else:
		var unknown_label = Label.new()
		unknown_label.text = "Not discovered yet"
		unknown_label.add_theme_font_size_override("font_size", 14)
		vbox.add_child(unknown_label)
	
	hbox.add_child(vbox)
	return container

func _on_close_pressed() -> void:
	closed.emit()
	queue_free()
