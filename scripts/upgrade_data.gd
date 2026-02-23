extends Resource
class_name UpgradeData

enum UpgradeType {
	BAIT_QUALITY,
	HOOK_STRENGTH,
	WEIGHT,
	STAMINA,
	MAGNET
}

@export var upgrade_name: String = "Better Bait"
@export var upgrade_type: UpgradeType = UpgradeType.BAIT_QUALITY
@export var icon: Texture2D
@export var base_cost: int = 50
@export var cost_multiplier: float = 1.5
@export var base_value: float = 1.0
@export var value_per_level: float = 1.0
@export var max_level: int = 10
@export_multiline var description: String = "Attract better fish."
