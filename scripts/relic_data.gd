extends Resource
class_name RelicData

@export var relic_name: String = "Old Boot"
@export var sprite: Texture2D
@export var sell_price: int = 100
@export var weight: float = 2.0
@export var sink_speed: float = 20.0
@export var min_depth: float = 500.0
@export var max_depth: float = 1000.0
@export var magnet_strength_required: int = 1
@export var attraction_range: float = 150.0
@export var rarity: String = "uncommon"
@export var discovery_bonus: int = 200
@export_multiline var description: String = "Someone's lost boot."
