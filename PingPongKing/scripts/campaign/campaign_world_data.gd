class_name CampaignWorldData
extends Resource
## Reusable data definition for a single campaign world chapter (10 levels per world).

@export var world_id: String = ""
@export var world_name: String = ""
@export var world_description: String = ""
@export var world_order: int = 1
@export var theme_id: String = ""
@export var required_world_id: String = ""
@export var required_level_id: String = ""
@export var levels: Array[CampaignLevelData] = []
@export var is_placeholder: bool = false


func get_level_count() -> int:
	return levels.size()


func get_level_by_id(level_id: String) -> CampaignLevelData:
	for level in levels:
		if level != null and level.level_id == level_id:
			return level
	return null


func get_level_by_number(level_number: int) -> CampaignLevelData:
	for level in levels:
		if level != null and level.level_number == level_number:
			return level
	return null
