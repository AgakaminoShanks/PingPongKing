class_name LevelSelect
extends Control
## Stage 4A Campaign Level Selection screen for a chosen World.
## Shows 10 level slots with locked/unlocked/completed states and launches unlocked levels.

signal level_play_requested(level_id: String)
signal back_to_worlds_requested

var _campaign_manager: CampaignManager
var _world_id: String = CampaignSaveStore.STARTER_WORLD_ID
var _selected_level_id: String = ""
var _level_buttons: Dictionary = {}

@onready var _world_title_label: Label = %WorldTitleLabel
@onready var _world_progress_label: Label = %WorldProgressLabel
@onready var _back_button: Button = %BackButton
@onready var _level_grid: GridContainer = %LevelGrid
@onready var _selected_level_title: Label = %SelectedLevelTitle
@onready var _selected_opponent_label: Label = %SelectedOpponentLabel
@onready var _selected_objective_label: Label = %SelectedObjectiveLabel
@onready var _selected_best_label: Label = %SelectedBestLabel
@onready var _play_level_button: Button = %PlayLevelButton

var _style_unlocked: StyleBoxFlat
var _style_selected: StyleBoxFlat
var _style_completed: StyleBoxFlat
var _style_locked: StyleBoxFlat


func _ready() -> void:
	_init_styles()
	if _back_button != null and not _back_button.pressed.is_connected(_on_back_pressed):
		_back_button.pressed.connect(_on_back_pressed)
	if _play_level_button != null and not _play_level_button.pressed.is_connected(_on_play_pressed):
		_play_level_button.pressed.connect(_on_play_pressed)
	if _campaign_manager != null:
		_refresh_view()


func _exit_tree() -> void:
	if _back_button != null and _back_button.pressed.is_connected(_on_back_pressed):
		_back_button.pressed.disconnect(_on_back_pressed)
	if _play_level_button != null and _play_level_button.pressed.is_connected(_on_play_pressed):
		_play_level_button.pressed.disconnect(_on_play_pressed)
	_disconnect_campaign_manager()
	_clear_level_buttons()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back_to_worlds_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		back_to_worlds_requested.emit()
		var viewport := get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()


func configure(manager: CampaignManager, world_id: String) -> void:
	_disconnect_campaign_manager()
	_campaign_manager = manager
	_world_id = world_id
	_selected_level_id = ""
	if _campaign_manager != null and not _campaign_manager.progress_changed.is_connected(_on_progress_changed):
		_campaign_manager.progress_changed.connect(_on_progress_changed)
	if is_node_ready():
		_refresh_view()


func get_level_button(level_id: String) -> Button:
	return _level_buttons.get(level_id, null) as Button


func get_selected_level_id() -> String:
	return _selected_level_id


func select_level_slot(level_id: String) -> bool:
	if _campaign_manager == null:
		return false
	var level := _campaign_manager.get_level(level_id)
	if level == null or level.is_placeholder or not _campaign_manager.is_level_unlocked(level_id):
		return false
	if not _campaign_manager.select_level(level_id):
		return false
	_selected_level_id = level_id
	_update_button_styles()
	_update_selected_info()
	return true


func play_selected_level() -> bool:
	if _campaign_manager == null or _selected_level_id.is_empty():
		return false
	var level := _campaign_manager.get_level(_selected_level_id)
	if level == null or level.is_placeholder or not _campaign_manager.is_level_unlocked(_selected_level_id):
		return false
	level_play_requested.emit(_selected_level_id)
	return true


func _disconnect_campaign_manager() -> void:
	if _campaign_manager != null and _campaign_manager.progress_changed.is_connected(_on_progress_changed):
		_campaign_manager.progress_changed.disconnect(_on_progress_changed)


func _on_progress_changed() -> void:
	if is_node_ready():
		_refresh_view()


func _on_back_pressed() -> void:
	back_to_worlds_requested.emit()


func _on_play_pressed() -> void:
	play_selected_level()


func _on_level_button_pressed(level_id: String) -> void:
	select_level_slot(level_id)


func _refresh_view() -> void:
	if _campaign_manager == null:
		return
	var world := _campaign_manager.get_world(_world_id)
	if world == null:
		return

	var progress := _campaign_manager.get_world_progress(_world_id)
	if _world_title_label != null:
		_world_title_label.text = "W%d · %s" % [world.world_order, world.world_name.to_upper()]
	if _world_progress_label != null:
		_world_progress_label.text = "%d / %d CLEARED" % [int(progress["completed"]), int(progress["total"])]

	_clear_level_buttons()
	var default_playable := ""
	var first_incomplete := ""

	if _level_grid != null:
		for level in world.levels:
			var unlocked := _campaign_manager.is_level_unlocked(level.level_id)
			var completed := _campaign_manager.is_level_completed(level.level_id)
			var playable := unlocked and not level.is_placeholder
			if playable and default_playable.is_empty():
				default_playable = level.level_id
			if playable and not completed and first_incomplete.is_empty():
				first_incomplete = level.level_id

			var btn := Button.new()
			btn.name = "LevelButton_%s" % level.level_id
			btn.custom_minimum_size = Vector2(0, 50)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.mouse_filter = Control.MOUSE_FILTER_PASS
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.disabled = not playable

			var tag := "PLANNED" if level.is_placeholder else "LOCKED"
			if completed and not level.is_placeholder:
				tag = "CLEARED"
			elif playable:
				tag = "OPEN"

			btn.text = "L%02d · %s\n[%s]" % [level.level_number, level.level_name, tag]
			btn.add_theme_font_size_override("font_size", 11)
			btn.pressed.connect(_on_level_button_pressed.bind(level.level_id))
			_level_grid.add_child(btn)
			_level_buttons[level.level_id] = btn

	var selected_lvl := world.get_level_by_id(_selected_level_id)
	if _selected_level_id.is_empty() or selected_lvl == null or selected_lvl.is_placeholder or not _campaign_manager.is_level_unlocked(_selected_level_id):
		var candidate := _campaign_manager.get_current_level_id()
		var candidate_lvl := world.get_level_by_id(candidate)
		if candidate_lvl != null and not candidate_lvl.is_placeholder and _campaign_manager.is_level_unlocked(candidate):
			_selected_level_id = candidate
		elif not first_incomplete.is_empty():
			_selected_level_id = first_incomplete
		elif not default_playable.is_empty():
			_selected_level_id = default_playable
		elif not world.levels.is_empty():
			_selected_level_id = world.levels[0].level_id

	_update_button_styles()
	_update_selected_info()


func _update_button_styles() -> void:
	if _campaign_manager == null:
		return
	for level_id_variant in _level_buttons.keys():
		var lvl_id := str(level_id_variant)
		var btn := _level_buttons[lvl_id] as Button
		if btn == null:
			continue
		var lvl := _campaign_manager.get_level(lvl_id)
		var is_placeholder := lvl != null and lvl.is_placeholder
		var unlocked := _campaign_manager.is_level_unlocked(lvl_id)
		var completed := _campaign_manager.is_level_completed(lvl_id) and not is_placeholder
		var playable := unlocked and not is_placeholder
		var is_selected := lvl_id == _selected_level_id and playable

		if not playable:
			btn.add_theme_stylebox_override("normal", _style_locked)
			btn.add_theme_stylebox_override("disabled", _style_locked)
			btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.51, 0.62, 1))
		elif is_selected:
			btn.add_theme_stylebox_override("normal", _style_selected)
			btn.add_theme_stylebox_override("hover", _style_selected)
			btn.add_theme_stylebox_override("pressed", _style_selected)
			btn.add_theme_color_override("font_color", Color(0.984314, 0.74902, 0.141176, 1))
		elif completed:
			btn.add_theme_stylebox_override("normal", _style_completed)
			btn.add_theme_stylebox_override("hover", _style_selected)
			btn.add_theme_stylebox_override("pressed", _style_selected)
			btn.add_theme_color_override("font_color", Color(0.203922, 0.827451, 0.6, 1))
		else:
			btn.add_theme_stylebox_override("normal", _style_unlocked)
			btn.add_theme_stylebox_override("hover", _style_selected)
			btn.add_theme_stylebox_override("pressed", _style_selected)
			btn.add_theme_color_override("font_color", Color(0.972549, 0.980392, 0.988235, 1))


func _update_selected_info() -> void:
	if _campaign_manager == null:
		return
	var level := _campaign_manager.get_level(_selected_level_id)
	var unlocked := level != null and _campaign_manager.is_level_unlocked(level.level_id)
	var playable := unlocked and level != null and not level.is_placeholder
	if level == null:
		if _selected_level_title != null:
			_selected_level_title.text = "NO LEVEL SELECTED"
		if _selected_opponent_label != null:
			_selected_opponent_label.text = ""
		if _selected_objective_label != null:
			_selected_objective_label.text = ""
		if _selected_best_label != null:
			_selected_best_label.text = ""
		if _play_level_button != null:
			_play_level_button.disabled = true
		return

	if _selected_level_title != null:
		_selected_level_title.text = "LEVEL %d · %s" % [level.level_number, level.level_name.to_upper()]
	if _selected_opponent_label != null:
		_selected_opponent_label.text = "VS %s · DIFFICULTY %d · FIRST TO %d" % [
			level.get_opponent_name(),
			level.difficulty,
			level.target_score,
		]
	if _selected_objective_label != null:
		var obj_data := level.get_objective_data()
		var obj_line := "%s: %s" % [level.get_objective_title(), level.get_objective_description()]
		if obj_data != null and obj_data.has_bonus_challenge():
			obj_line += "\nBONUS: %s" % obj_data.get_bonus_description()
		if level.has_rally_acceleration():
			obj_line += " · [ENERGY ACCEL]"
		if level.has_environment_mechanic():
			var env_cfg := level.get_environment_mechanic_config()
			var env_tag := str(env_cfg.get("display_name", "POWER SURGE")).to_upper()
			obj_line += " · [%s]" % env_tag
		if level.has_boss():
			var boss := level.get_boss_data()
			if boss != null:
				obj_line += " · [BOSS: %s]" % boss.display_name
		if level.is_powerups_enabled():
			obj_line += " · [POWER-UPS ACTIVE]"
		_selected_objective_label.text = obj_line
	if _selected_best_label != null:
		if level.is_placeholder:
			_selected_best_label.text = "STATUS: PLANNED (COMING SOON)"
		else:
			var best := _campaign_manager.get_best_score(level.level_id)
			if best.is_empty():
				_selected_best_label.text = "STATUS: READY TO PLAY" if playable else "STATUS: LOCKED"
			else:
				var bonus_tag := " · BONUS MASTERED" if _campaign_manager.has_bonus_completed(level.level_id) else ""
				_selected_best_label.text = "CLEARED · BEST %d - %d%s" % [
					int(best.get("player_score", 0)),
					int(best.get("ai_score", 0)),
					bonus_tag,
				]
	if _play_level_button != null:
		_play_level_button.disabled = not playable


func _clear_level_buttons() -> void:
	for btn_variant in _level_buttons.values():
		var btn := btn_variant as Button
		if btn != null and is_instance_valid(btn):
			for conn in btn.pressed.get_connections():
				btn.pressed.disconnect(conn["callable"])
			if btn.get_parent() != null:
				btn.get_parent().remove_child(btn)
			btn.queue_free()
	_level_buttons.clear()


func _init_styles() -> void:
	if _style_unlocked != null:
		return
	_style_unlocked = StyleBoxFlat.new()
	_style_unlocked.bg_color = Color(0.0862745, 0.12549, 0.227451, 1)
	_style_unlocked.set_border_width_all(2)
	_style_unlocked.border_color = Color(0.219608, 0.741176, 0.972549, 1)
	_style_unlocked.set_content_margin_all(8)

	_style_selected = StyleBoxFlat.new()
	_style_selected.bg_color = Color(0.141176, 0.2, 0.34902, 1)
	_style_selected.set_border_width_all(2)
	_style_selected.border_color = Color(0.984314, 0.74902, 0.141176, 1)
	_style_selected.set_content_margin_all(8)

	_style_completed = StyleBoxFlat.new()
	_style_completed.bg_color = Color(0.0705882, 0.145098, 0.184314, 1)
	_style_completed.set_border_width_all(2)
	_style_completed.border_color = Color(0.203922, 0.827451, 0.6, 1)
	_style_completed.set_content_margin_all(8)

	_style_locked = StyleBoxFlat.new()
	_style_locked.bg_color = Color(0.0588235, 0.0784314, 0.141176, 1)
	_style_locked.set_border_width_all(1)
	_style_locked.border_color = Color(0.184314, 0.231373, 0.333333, 1)
	_style_locked.set_content_margin_all(8)
