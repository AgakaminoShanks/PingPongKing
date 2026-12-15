class_name CampaignSaveStore
extends RefCounted
## Handles persistent campaign progression storage under user:// using validated JSON.
## Preserves recoverable backups before replacing valid saves, validates save versions
## and field types, enforces unlock/completion consistency, and never overwrites
## corrupted files with default progress during failed loads.

const DEFAULT_SAVE_PATH: String = "user://campaign_save.json"
const SAVE_VERSION: int = 1
const MIN_SUPPORTED_VERSION: int = 1
const STARTER_WORLD_ID: String = "world_01"
const STARTER_LEVEL_ID: String = "w1_l01"

var _save_path: String = DEFAULT_SAVE_PATH
var _last_load_status: String = "unloaded"


func _init(save_path: String = DEFAULT_SAVE_PATH) -> void:
	_save_path = save_path if not save_path.is_empty() else DEFAULT_SAVE_PATH


func get_save_path() -> String:
	return _save_path


func get_backup_path() -> String:
	return "%s.bak" % _save_path


func get_temp_path() -> String:
	return "%s.tmp" % _save_path


func get_last_load_status() -> String:
	return _last_load_status


static func create_default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"unlocked_world_ids": [STARTER_WORLD_ID],
		"unlocked_level_ids": [STARTER_LEVEL_ID],
		"completed_level_ids": [],
		"best_scores": {},
		"completed_objectives": {},
		"last_world_id": STARTER_WORLD_ID,
		"last_level_id": STARTER_LEVEL_ID,
	}


func load_progress(valid_world_ids: Dictionary, valid_level_ids: Dictionary) -> Dictionary:
	if not FileAccess.file_exists(_save_path):
		var backup_when_missing := _try_load_validated_file(get_backup_path())
		if not backup_when_missing.is_empty():
			_last_load_status = "recovered_from_backup"
			return sanitize_loaded_data(backup_when_missing, valid_world_ids, valid_level_ids)
		_last_load_status = "missing"
		return create_default_data()

	var primary_result := _read_and_validate_json(_save_path)
	if bool(primary_result["ok"]):
		_last_load_status = "ok"
		return sanitize_loaded_data(primary_result["data"] as Dictionary, valid_world_ids, valid_level_ids)

	var failure_reason := str(primary_result["status"])
	push_warning("CampaignSaveStore: primary save '%s' failed validation (%s); attempting backup recovery." % [_save_path, failure_reason])

	var backup_data := _try_load_validated_file(get_backup_path())
	if not backup_data.is_empty():
		_last_load_status = "recovered_from_backup"
		return sanitize_loaded_data(backup_data, valid_world_ids, valid_level_ids)

	_last_load_status = failure_reason
	return create_default_data()


func save_progress(data: Dictionary) -> bool:
	if not _is_valid_save_payload(data):
		push_error("CampaignSaveStore: refused to write invalid or empty progress payload.")
		return false

	var payload := JSON.stringify(data, "\t")
	if payload.strip_edges().is_empty():
		push_error("CampaignSaveStore: serialized payload is empty.")
		return false

	# Preserve previous valid primary save as backup before replacing it.
	if FileAccess.file_exists(_save_path):
		var existing := _read_and_validate_json(_save_path)
		if bool(existing["ok"]):
			var existing_raw := _read_raw_text(_save_path)
			if not existing_raw.is_empty():
				_write_text_file(get_backup_path(), existing_raw)

	return _write_primary_atomically(payload)


func reset_progress() -> bool:
	var clean := create_default_data()
	if not _is_valid_save_payload(clean):
		return false
	var payload := JSON.stringify(clean, "\t")
	if payload.strip_edges().is_empty():
		return false

	# Replace primary save atomically first without recreating .bak from the old primary file.
	var saved := _write_primary_atomically(payload)
	var temp_path := get_temp_path()
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	if saved:
		var backup_path := get_backup_path()
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
		_last_load_status = "reset"
	return saved


func _write_primary_atomically(payload: String) -> bool:
	var temp_path := get_temp_path()
	if not _write_text_file(temp_path, payload):
		push_error("CampaignSaveStore: failed writing temporary save '%s'." % temp_path)
		return false

	var global_tmp := ProjectSettings.globalize_path(temp_path)
	var global_dst := ProjectSettings.globalize_path(_save_path)
	var rename_err := DirAccess.rename_absolute(global_tmp, global_dst)
	if rename_err != OK:
		# Fallback write if platform path does not permit cross-file rename; remove temp file after.
		var direct_ok := _write_text_file(_save_path, payload)
		if FileAccess.file_exists(temp_path):
			DirAccess.remove_absolute(global_tmp)
		if not direct_ok:
			push_error("CampaignSaveStore: failed writing '%s' (rename err %d)." % [_save_path, rename_err])
			return false

	return true


func sanitize_loaded_data(
	raw: Dictionary,
	valid_world_ids: Dictionary,
	valid_level_ids: Dictionary
) -> Dictionary:
	var clean := create_default_data()

	var unlocked_worlds := _filter_unique_strings(raw.get("unlocked_world_ids", []), valid_world_ids)
	if not unlocked_worlds.has(STARTER_WORLD_ID):
		unlocked_worlds.insert(0, STARTER_WORLD_ID)

	var completed_levels := _filter_unique_strings(raw.get("completed_level_ids", []), valid_level_ids)
	var unlocked_levels := _filter_unique_strings(raw.get("unlocked_level_ids", []), valid_level_ids)
	if not unlocked_levels.has(STARTER_LEVEL_ID):
		unlocked_levels.insert(0, STARTER_LEVEL_ID)

	# Enforce consistency: every completed level must be unlocked, and completing a level
	# guarantees its sequential unlock target (next level or next world + level 1) is unlocked.
	for lvl_id in completed_levels:
		if not unlocked_levels.has(lvl_id):
			unlocked_levels.append(lvl_id)
		var parsed := _parse_level_id(lvl_id)
		if not parsed.is_empty():
			var w_order := int(parsed["world_order"])
			var l_num := int(parsed["level_number"])
			var own_world := "world_%02d" % w_order
			if (valid_world_ids.is_empty() or valid_world_ids.has(own_world)) and not unlocked_worlds.has(own_world):
				unlocked_worlds.append(own_world)
			if l_num < CampaignCatalog.LEVELS_PER_WORLD:
				var next_lvl := CampaignCatalog.format_level_id(w_order, l_num + 1)
				if (valid_level_ids.is_empty() or valid_level_ids.has(next_lvl)) and not unlocked_levels.has(next_lvl):
					unlocked_levels.append(next_lvl)
			elif w_order < CampaignCatalog.TOTAL_WORLDS:
				var next_world := "world_%02d" % (w_order + 1)
				var next_world_lvl := CampaignCatalog.format_level_id(w_order + 1, 1)
				if (valid_world_ids.is_empty() or valid_world_ids.has(next_world)) and not unlocked_worlds.has(next_world):
					unlocked_worlds.append(next_world)
				if (valid_level_ids.is_empty() or valid_level_ids.has(next_world_lvl)) and not unlocked_levels.has(next_world_lvl):
					unlocked_levels.append(next_world_lvl)

	# Ensure every unlocked level belongs to an unlocked world, and every unlocked world has L01 unlocked.
	for lvl_id in unlocked_levels:
		var parsed := _parse_level_id(lvl_id)
		if not parsed.is_empty():
			var w_id := "world_%02d" % int(parsed["world_order"])
			if (valid_world_ids.is_empty() or valid_world_ids.has(w_id)) and not unlocked_worlds.has(w_id):
				unlocked_worlds.append(w_id)

	for w_id in unlocked_worlds:
		var w_order := _parse_world_order(w_id)
		if w_order > 0:
			var first_lvl := CampaignCatalog.format_level_id(w_order, 1)
			if (valid_level_ids.is_empty() or valid_level_ids.has(first_lvl)) and not unlocked_levels.has(first_lvl):
				unlocked_levels.append(first_lvl)

	clean["unlocked_world_ids"] = unlocked_worlds
	clean["unlocked_level_ids"] = unlocked_levels
	clean["completed_level_ids"] = completed_levels

	# Only retain valid win records for genuinely completed levels.
	var raw_scores: Variant = raw.get("best_scores", {})
	var clean_scores: Dictionary = {}
	if raw_scores is Dictionary:
		for key_variant in (raw_scores as Dictionary).keys():
			if not (key_variant is String):
				continue
			var lvl_key := key_variant as String
			if not completed_levels.has(lvl_key):
				continue
			var entry_variant: Variant = (raw_scores as Dictionary)[key_variant]
			if not (entry_variant is Dictionary):
				continue
			var entry := entry_variant as Dictionary
			var p_val: Variant = entry.get("player_score", null)
			var a_val: Variant = entry.get("ai_score", null)
			if not _is_number(p_val) or not _is_number(a_val):
				continue
			var p_score := int(p_val)
			var a_score := int(a_val)
			if p_score <= 0 or a_score < 0 or p_score <= a_score:
				continue
			clean_scores[lvl_key] = {
				"player_score": p_score,
				"ai_score": a_score,
				"margin": p_score - a_score,
			}
	clean["best_scores"] = clean_scores

	# Backward-compatible Stage 4D objective/bonus records; missing field defaults to {}.
	var raw_objectives: Variant = raw.get("completed_objectives", {})
	var clean_objectives: Dictionary = {}
	if raw_objectives is Dictionary:
		for key_variant in (raw_objectives as Dictionary).keys():
			if not (key_variant is String):
				continue
			var lvl_key := key_variant as String
			if not completed_levels.has(lvl_key):
				continue
			var rec_variant: Variant = (raw_objectives as Dictionary)[key_variant]
			if not (rec_variant is Dictionary):
				continue
			var rec := rec_variant as Dictionary
			clean_objectives[lvl_key] = {
				"objective_id": str(rec.get("objective_id", "")),
				"bonus_completed": bool(rec.get("bonus_completed", false)),
				"best_time_seconds": maxf(float(rec.get("best_time_seconds", 0.0)), 0.0),
			}
	clean["completed_objectives"] = clean_objectives

	var last_world_val: Variant = raw.get("last_world_id", STARTER_WORLD_ID)
	var last_world := str(last_world_val) if last_world_val is String else STARTER_WORLD_ID
	if unlocked_worlds.has(last_world):
		clean["last_world_id"] = last_world

	var last_level_val: Variant = raw.get("last_level_id", STARTER_LEVEL_ID)
	var last_level := str(last_level_val) if last_level_val is String else STARTER_LEVEL_ID
	if unlocked_levels.has(last_level):
		clean["last_level_id"] = last_level

	clean["version"] = SAVE_VERSION
	return clean


func _try_load_validated_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var res := _read_and_validate_json(path)
	if bool(res["ok"]):
		return res["data"] as Dictionary
	return {}


func _read_and_validate_json(path: String) -> Dictionary:
	var raw_text := _read_raw_text(path)
	if raw_text.strip_edges().is_empty():
		return {"ok": false, "status": "empty_or_unreadable", "data": {}}

	var json := JSON.new()
	var parse_err := json.parse(raw_text)
	if parse_err != OK:
		return {"ok": false, "status": "corrupted_json", "data": {}}

	if not (json.data is Dictionary):
		return {"ok": false, "status": "invalid_root_type", "data": {}}

	var parsed := json.data as Dictionary
	if parsed.has("version"):
		var ver_val: Variant = parsed["version"]
		if not _is_number(ver_val):
			return {"ok": false, "status": "invalid_version", "data": {}}
		var ver := int(ver_val)
		if ver < MIN_SUPPORTED_VERSION or ver > SAVE_VERSION:
			return {"ok": false, "status": "incompatible_version", "data": {}}
	elif not parsed.has("unlocked_world_ids") and not parsed.has("unlocked_level_ids") and not parsed.has("completed_level_ids"):
		return {"ok": false, "status": "missing_structure", "data": {}}

	return {"ok": true, "status": "ok", "data": parsed}


func _read_raw_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


func _write_text_file(path: String, contents: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(contents)
	var err := file.get_error()
	file.flush()
	file.close()
	return err == OK


static func _is_valid_save_payload(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	if not data.has("unlocked_world_ids") or not data.has("unlocked_level_ids"):
		return false
	if not (data["unlocked_world_ids"] is Array) or not (data["unlocked_level_ids"] is Array):
		return false
	return true


static func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


static func _parse_level_id(level_id: String) -> Dictionary:
	if not level_id.begins_with("w"):
		return {}
	var parts := level_id.substr(1).split("_l")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return {}
	var w_order := parts[0].to_int()
	var l_num := parts[1].to_int()
	if w_order < 1 or w_order > CampaignCatalog.TOTAL_WORLDS or l_num < 1 or l_num > CampaignCatalog.LEVELS_PER_WORLD:
		return {}
	return {"world_order": w_order, "level_number": l_num}


static func _parse_world_order(world_id: String) -> int:
	if not world_id.begins_with("world_"):
		return 0
	var suffix := world_id.substr(6)
	if not suffix.is_valid_int():
		return 0
	var order := suffix.to_int()
	if order < 1 or order > CampaignCatalog.TOTAL_WORLDS:
		return 0
	return order


static func _filter_unique_strings(raw_list: Variant, valid_set: Dictionary) -> Array[String]:
	var result: Array[String] = []
	if not (raw_list is Array):
		return result
	for item in (raw_list as Array):
		if item is String:
			var id_str := item as String
			if (valid_set.is_empty() or valid_set.has(id_str)) and not result.has(id_str):
				result.append(id_str)
	return result
