extends Resource
class_name FishData

@export var fish_name: String = "Common Fish"
@export var sprite: Texture2D
@export var difficulty: int = 1
@export var sell_price: int = 10
@export var weight: float = 1.0
@export var swim_speed: float = 50.0
@export var min_depth: float = 0.0
@export var max_depth: float = 500.0
@export var rarity: String = "common"
@export var discovery_bonus: int = 50
@export_multiline var description: String = "A common fish."
