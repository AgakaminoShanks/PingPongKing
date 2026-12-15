class_name CampaignManager
extends RefCounted
## Central owner of PingPongKing campaign catalog, unlock progression rules,
## active world/level selection, and persistent progress coordination.

signal progress_changed
signal level_completed(world_id: String, level_id: String, unlocked_next_level_id: String)

var _worlds: Array[CampaignWorldData] = []
var _worlds_by_id: Dictionary = {}
var _levels_by_id: Dictionary = {}
var _save_store: CampaignSaveStore
var _progress: Dictionary = {}
var _current_world_id: String = CampaignSaveStore.STARTER_WORLD_ID
var _current_level_id: String = CampaignSaveStore.STARTER_LEVEL_ID


func _init(save_path: String = CampaignSaveStore.DEFAULT_SAVE_PATH) -> void:
	_save_store = CampaignSaveStore.new(save_path)
	_load_catalog()
	load_progress()


func _load_catalog() -> void:
	_worlds = CampaignCatalog.build_all_worlds()
	_worlds_by_id.clear()
	_levels_by_id.clear()
	for world in _worlds:
		_worlds_by_id[world.world_id] = world
		for level in world.levels:
			_levels_by_id[level.level_id] = level


func load_progress() -> void:
	var valid_worlds: Dictionary = {}
	for w_id in _worlds_by_id.keys():
		valid_worlds[w_id] = true
	var valid_levels: Dictionary = {}
	for l_id in _levels_by_id.keys():
		valid_levels[l_id] = true

	_progress = _save_store.load_progress(valid_worlds, valid_levels)
	_current_world_id = str(_progress.get("last_world_id", CampaignSaveStore.STARTER_WORLD_ID))
	_current_level_id = str(_progress.get("last_level_id", CampaignSaveStore.STARTER_LEVEL_ID))
	progress_changed.emit()


func reset_progress() -> bool:
	var saved := _save_store.reset_progress()
	_progress = CampaignSaveStore.create_default_data()
	_current_world_id = CampaignSaveStore.STARTER_WORLD_ID
	_current_level_id = CampaignSaveStore.STARTER_LEVEL_ID
	progress_changed.emit()
	return saved


func get_worlds() -> Array[CampaignWorldData]:
	return _worlds


func get_world(world_id: String) -> CampaignWorldData:
	return _worlds_by_id.get(world_id, null) as CampaignWorldData


func get_level(level_id: String) -> CampaignLevelData:
	return _levels_by_id.get(level_id, null) as CampaignLevelData


func get_current_world_id() -> String:
	return _current_world_id


func get_current_level_id() -> String:
	return _current_level_id


func get_current_world() -> CampaignWorldData:
	return get_world(_current_world_id)


func get_current_level() -> CampaignLevelData:
	return get_level(_current_level_id)


func is_world_unlocked(world_id: String) -> bool:
	if not _worlds_by_id.has(world_id):
		return false
	if world_id == CampaignSaveStore.STARTER_WORLD_ID:
		return true
	var unlocked: Array = _progress.get("unlocked_world_ids", [])
	return unlocked.has(world_id)


func is_level_unlocked(level_id: String) -> bool:
	if not _levels_by_id.has(level_id):
		return false
	if level_id == CampaignSaveStore.STARTER_LEVEL_ID:
		return true
	var unlocked: Array = _progress.get("unlocked_level_ids", [])
	return unlocked.has(level_id)


func is_level_completed(level_id: String) -> bool:
	if not _levels_by_id.has(level_id):
		return false
	var completed: Array = _progress.get("completed_level_ids", [])
	return completed.has(level_id)


func get_last_load_status() -> String:
	return _save_store.get_last_load_status()


func get_best_score(level_id: String) -> Dictionary:
	var scores: Dictionary = _progress.get("best_scores", {})
	var entry: Variant = scores.get(level_id, {})
	return entry as Dictionary if entry is Dictionary else {}


func get_objective_record(level_id: String) -> Dictionary:
	var records: Dictionary = _progress.get("completed_objectives", {})
	var entry: Variant = records.get(level_id, {})
	return entry as Dictionary if entry is Dictionary else {}


func has_bonus_completed(level_id: String) -> bool:
	var rec := get_objective_record(level_id)
	return bool(rec.get("bonus_completed", false))


func get_world_progress(world_id: String) -> Dictionary:
	var world := get_world(world_id)
	if world == null:
		return {"completed": 0, "total": 0, "unlocked": false}
	var completed_count := 0
	for level in world.levels:
		if is_level_completed(level.level_id):
			completed_count += 1
	return {
		"completed": completed_count,
		"total": world.levels.size(),
		"unlocked": is_world_unlocked(world_id),
	}


func get_total_progress() -> Dictionary:
	var completed_list: Array = _progress.get("completed_level_ids", [])
	return {
		"completed": completed_list.size(),
		"total": _levels_by_id.size(),
	}


func select_world(world_id: String) -> bool:
	var world := get_world(world_id)
	if world == null or not is_world_unlocked(world_id):
		return false
	_current_world_id = world_id
	_progress["last_world_id"] = world_id

	# Default current level inside this world to its next playable level.
	var fallback_level_id := ""
	var fallback_any_unlocked := ""
	for level in world.levels:
		if is_level_unlocked(level.level_id):
			if fallback_any_unlocked.is_empty():
				fallback_any_unlocked = level.level_id
			if not level.is_placeholder and fallback_level_id.is_empty():
				fallback_level_id = level.level_id
			if not level.is_placeholder and not is_level_completed(level.level_id):
				_current_level_id = level.level_id
				_progress["last_level_id"] = _current_level_id
				return true
	var chosen_fallback := fallback_level_id if not fallback_level_id.is_empty() else fallback_any_unlocked
	if not chosen_fallback.is_empty():
		_current_level_id = chosen_fallback
		_progress["last_level_id"] = chosen_fallback
	return true


func select_level(level_id: String) -> bool:
	var level := get_level(level_id)
	if level == null or not is_level_unlocked(level_id):
		return false
	_current_world_id = level.world_id
	_current_level_id = level_id
	_progress["last_world_id"] = level.world_id
	_progress["last_level_id"] = level_id
	return true


func get_next_available_level_id() -> String:
	for world in _worlds:
		if not is_world_unlocked(world.world_id):
			continue
		for level in world.levels:
			if is_level_unlocked(level.level_id) and not is_level_completed(level.level_id):
				return level.level_id
	var unlocked_levels: Array = _progress.get("unlocked_level_ids", [])
	if not unlocked_levels.is_empty():
		return str(unlocked_levels[unlocked_levels.size() - 1])
	return CampaignSaveStore.STARTER_LEVEL_ID


func record_level_completion(
	level_id: String,
	player_score: int,
	ai_score: int,
	objective_result: Dictionary = {}
) -> Dictionary:
	var result := {
		"recorded": false,
		"saved": false,
		"objective_failed": false,
		"bonus_completed": false,
		"completed_level_id": level_id,
		"newly_unlocked_level_id": "",
		"newly_unlocked_world_id": "",
	}
	if player_score <= ai_score or player_score <= 0 or ai_score < 0:
		return result
	var level := get_level(level_id)
	if level == null or not is_level_unlocked(level_id):
		return result

	if not objective_result.is_empty():
		var level_cleared := bool(objective_result.get("level_cleared", bool(objective_result.get("objective_completed", true))))
		if not level_cleared:
			result["objective_failed"] = true
			return result

	var completed: Array = _progress.get("completed_level_ids", [])
	if not completed.has(level_id):
		completed.append(level_id)
		_progress["completed_level_ids"] = completed

	var unlocked_levels: Array = _progress.get("unlocked_level_ids", [])
	if not unlocked_levels.has(level_id):
		unlocked_levels.append(level_id)
		_progress["unlocked_level_ids"] = unlocked_levels

	var unlocked_worlds: Array = _progress.get("unlocked_world_ids", [])
	if not unlocked_worlds.has(level.world_id):
		unlocked_worlds.append(level.world_id)
		_progress["unlocked_world_ids"] = unlocked_worlds

	# Update best score if first completion or better margin / player score.
	var best_scores: Dictionary = _progress.get("best_scores", {})
	var new_margin := player_score - ai_score
	var existing_variant: Variant = best_scores.get(level_id, null)
	var should_update_best := true
	if existing_variant is Dictionary:
		var existing := existing_variant as Dictionary
		var prev_margin := int(existing.get("margin", -999))
		var prev_player := int(existing.get("player_score", -1))
		should_update_best = new_margin > prev_margin or (new_margin == prev_margin and player_score > prev_player)
	if should_update_best:
		best_scores[level_id] = {
			"player_score": player_score,
			"ai_score": ai_score,
			"margin": new_margin,
		}
		_progress["best_scores"] = best_scores

	# Record objective & optional bonus mastery without losing prior mastery on replay.
	var obj_records: Dictionary = _progress.get("completed_objectives", {})
	var prev_obj_variant: Variant = obj_records.get(level_id, {})
	var prev_obj := prev_obj_variant as Dictionary if prev_obj_variant is Dictionary else {}
	var prev_bonus := bool(prev_obj.get("bonus_completed", false))
	var new_bonus := bool(objective_result.get("bonus_completed", false))
	var merged_bonus := prev_bonus or new_bonus
	var elapsed_sec := maxf(float(objective_result.get("elapsed_seconds", 0.0)), 0.0)
	var prev_best_time := float(prev_obj.get("best_time_seconds", 0.0))
	var merged_best_time := prev_best_time
	if elapsed_sec > 0.0 and (prev_best_time <= 0.0 or elapsed_sec < prev_best_time):
		merged_best_time = elapsed_sec

	var obj_data := level.get_objective_data()
	obj_records[level_id] = {
		"objective_id": str(objective_result.get("objective_id", obj_data.objective_id if obj_data != null else "")),
		"bonus_completed": merged_bonus,
		"best_time_seconds": merged_best_time,
	}
	_progress["completed_objectives"] = obj_records
	result["bonus_completed"] = new_bonus

	# Centralized unlock progression rule:
	# 1. Completing level N (N < 10) unlocks level N + 1 in the same world.
	# 2. Completing level 10 of world W (W < 10) unlocks world W + 1 and its level 1.
	var next_level_id := ""
	var next_world_id := ""
	if level.level_number < CampaignCatalog.LEVELS_PER_WORLD:
		next_level_id = CampaignCatalog.format_level_id(level.world_order, level.level_number + 1)
	elif level.world_order < CampaignCatalog.TOTAL_WORLDS:
		var next_world_order := level.world_order + 1
		next_world_id = "world_%02d" % next_world_order
		next_level_id = CampaignCatalog.format_level_id(next_world_order, 1)

	if not next_world_id.is_empty() and _worlds_by_id.has(next_world_id):
		if not unlocked_worlds.has(next_world_id):
			unlocked_worlds.append(next_world_id)
			result["newly_unlocked_world_id"] = next_world_id
		_progress["unlocked_world_ids"] = unlocked_worlds

	if not next_level_id.is_empty() and _levels_by_id.has(next_level_id):
		if not unlocked_levels.has(next_level_id):
			unlocked_levels.append(next_level_id)
			result["newly_unlocked_level_id"] = next_level_id
		_progress["unlocked_level_ids"] = unlocked_levels

	_progress["last_world_id"] = level.world_id
	_progress["last_level_id"] = level_id
	result["saved"] = _save_store.save_progress(_progress)

	result["recorded"] = true
	level_completed.emit(level.world_id, level_id, str(result["newly_unlocked_level_id"]))
	progress_changed.emit()
	return result
