extends CanvasLayer
class_name ShopUI

## Shop and upgrade interface - FIXED: no doubling, single instance only

signal closed

@onready var money_label: Label = $Panel/MoneyLabel
@onready var upgrade_container: VBoxContainer = $Panel/ScrollContainer/UpgradeContainer
@onready var close_button: Button = $Panel/CloseButton

var created_buttons: Dictionary = {}  # Track created buttons to prevent duplication

func _ready() -> void:
	close_button.pressed.connect(_on_close_pressed)
	GameManager.money_changed.connect(_on_money_changed)
	
	setup_upgrades()
	update_money_display()

func setup_upgrades() -> void:
	# Clear existing COMPLETELY
	created_buttons.clear()
	for child in upgrade_container.get_children():
		child.queue_free()
	
	await get_tree().process_frame  # Wait for children to be freed
	
	# Add upgrade buttons for each upgrade type (only once!)
	for upgrade_data in GameManager.all_upgrades:
		var upgrade_id = upgrade_data.upgrade_name
		
		# Check if already created (prevent doubling)
		if created_buttons.has(upgrade_id):
			continue
		
		var button_container = create_upgrade_button(upgrade_data)
		upgrade_container.add_child(button_container)
		created_buttons[upgrade_id] = button_container

func create_upgrade_button(upgrade_data: UpgradeData) -> HBoxContainer:
	var container = HBoxContainer.new()
	container.custom_minimum_size = Vector2(0, 80)
	
	# Icon
	var icon = TextureRect.new()
	icon.texture = upgrade_data.icon
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	container.add_child(icon)
	
	# Spacing
	var spacer1 = Control.new()
	spacer1.custom_minimum_size = Vector2(10, 0)
	container.add_child(spacer1)
	
	# Info
	var info = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var name_label = Label.new()
	name_label.text = upgrade_data.upgrade_name
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 1.0))
	info.add_child(name_label)
	
	var desc_label = Label.new()
	desc_label.text = upgrade_data.description
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_label.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 1.0))
	desc_label.add_theme_font_size_override("font_size", 14)
	info.add_child(desc_label)
	
	var level_label = Label.new()
	level_label.name = "LevelLabel"
	var current_level = get_current_level(upgrade_data)
	level_label.text = "Level: %d / %d" % [current_level, upgrade_data.max_level]
	level_label.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 1.0))
	level_label.add_theme_font_size_override("font_size", 14)
	info.add_child(level_label)
	
	container.add_child(info)
	
	# Spacing
	var spacer2 = Control.new()
	spacer2.custom_minimum_size = Vector2(10, 0)
	container.add_child(spacer2)
	
	# Buy button
	var buy_button = Button.new()
	buy_button.custom_minimum_size = Vector2(100, 70)
	
	var current_level_check = get_current_level(upgrade_data)
	if current_level_check >= upgrade_data.max_level:
		buy_button.text = "MAX"
		buy_button.disabled = true
	else:
		var cost = get_upgrade_cost(upgrade_data)
		buy_button.text = "Buy\n$" + str(cost)
		buy_button.disabled = GameManager.money < cost
		buy_button.pressed.connect(func(): _on_upgrade_pressed(upgrade_data))
	
	container.add_child(buy_button)
	
	return container

func get_current_level(upgrade_data: UpgradeData) -> int:
	match upgrade_data.upgrade_type:
		UpgradeData.UpgradeType.BAIT_QUALITY:
			return GameManager.bait_quality
		UpgradeData.UpgradeType.HOOK_STRENGTH:
			return GameManager.hook_strength
		UpgradeData.UpgradeType.WEIGHT:
			return GameManager.hook_weight
		UpgradeData.UpgradeType.STAMINA:
			return GameManager.stamina
		UpgradeData.UpgradeType.MAGNET:
			return GameManager.magnet_strength
	return 1

func get_upgrade_cost(upgrade_data: UpgradeData) -> int:
	var current_level = get_current_level(upgrade_data)
	return int(upgrade_data.base_cost * pow(upgrade_data.cost_multiplier, current_level - 1))

func _on_upgrade_pressed(upgrade_data: UpgradeData) -> void:
	var cost = get_upgrade_cost(upgrade_data)
	
	if GameManager.spend_money(cost):
		# Upgrade
		match upgrade_data.upgrade_type:
			UpgradeData.UpgradeType.BAIT_QUALITY:
				GameManager.bait_quality += 1
			UpgradeData.UpgradeType.HOOK_STRENGTH:
				GameManager.hook_strength += 1
			UpgradeData.UpgradeType.WEIGHT:
				GameManager.hook_weight += 1
			UpgradeData.UpgradeType.STAMINA:
				GameManager.stamina += 1
			UpgradeData.UpgradeType.MAGNET:
				GameManager.magnet_strength += 1
		
		SoundManager.play_sound("buy")
		
		# Rebuild entire shop (clean way to refresh)
		setup_upgrades()

func _on_money_changed(_amount: int) -> void:
	update_money_display()
	refresh_button_states()

func refresh_button_states() -> void:
	# Refresh affordability of all buttons
	for child in upgrade_container.get_children():
		if child is HBoxContainer and child.get_child_count() >= 5:
			var buy_button = child.get_child(4) as Button  # Last child is buy button
			if buy_button and not buy_button.text == "MAX":
				var cost_text = buy_button.text.split("$")
				if cost_text.size() > 1:
					var cost = int(cost_text[1].strip_edges())
					buy_button.disabled = GameManager.money < cost

func update_money_display() -> void:
	if money_label:
		money_label.text = "$" + str(GameManager.money)

func _on_close_pressed() -> void:
	closed.emit()
	queue_free()
