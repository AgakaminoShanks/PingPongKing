class_name WorldSelect
extends Control
## Stage 4A Campaign World Selection screen.
## Displays all 10 campaign worlds with locked/unlocked states and completion progress.

signal world_selected(world_id: String)
signal back_to_menu_requested

var _campaign_manager: CampaignManager
var _world_buttons: Dictionary = {}

@onready var _total_progress_label: Label = %TotalProgressLabel
@onready var _back_button: Button = %BackButton
@onready var _world_list: VBoxContainer = %WorldList

var _style_unlocked: StyleBoxFlat
var _style_unlocked_hover: StyleBoxFlat
var _style_completed: StyleBoxFlat
var _style_locked: StyleBoxFlat


func _ready() -> void:
	_init_styles()
	if _back_button != null and not _back_button.pressed.is_connected(_on_back_pressed):
		_back_button.pressed.connect(_on_back_pressed)
	if _campaign_manager != null:
		_refresh_view()


func _exit_tree() -> void:
	if _back_button != null and _back_button.pressed.is_connected(_on_back_pressed):
		_back_button.pressed.disconnect(_on_back_pressed)
	_disconnect_campaign_manager()
	_clear_world_buttons()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back_to_menu_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		back_to_menu_requested.emit()
		var viewport := get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()


func set_campaign_manager(manager: CampaignManager) -> void:
	_disconnect_campaign_manager()
	_campaign_manager = manager
	if _campaign_manager != null and not _campaign_manager.progress_changed.is_connected(_on_progress_changed):
		_campaign_manager.progress_changed.connect(_on_progress_changed)
	if is_node_ready():
		_refresh_view()


func get_world_button(world_id: String) -> Button:
	return _world_buttons.get(world_id, null) as Button


func select_world_by_id(world_id: String) -> bool:
	if _campaign_manager == null or not _campaign_manager.is_world_unlocked(world_id):
		return false
	world_selected.emit(world_id)
	return true


func _disconnect_campaign_manager() -> void:
	if _campaign_manager != null and _campaign_manager.progress_changed.is_connected(_on_progress_changed):
		_campaign_manager.progress_changed.disconnect(_on_progress_changed)


func _on_progress_changed() -> void:
	if is_node_ready():
		_refresh_view()


func _on_back_pressed() -> void:
	back_to_menu_requested.emit()


func _on_world_button_pressed(world_id: String) -> void:
	select_world_by_id(world_id)


func _refresh_view() -> void:
	if _campaign_manager == null:
		return
	var total := _campaign_manager.get_total_progress()
	if _total_progress_label != null:
		_total_progress_label.text = "%d / %d LEVELS CLEARED" % [int(total["completed"]), int(total["total"])]

	_clear_world_buttons()
	if _world_list == null:
		return

	for world in _campaign_manager.get_worlds():
		var progress := _campaign_manager.get_world_progress(world.world_id)
		var unlocked := bool(progress["unlocked"])
		var completed := int(progress["completed"])
		var total_levels := int(progress["total"])
		var is_all_clear := unlocked and completed >= total_levels and total_levels > 0

		var btn := Button.new()
		btn.name = "WorldButton_%s" % world.world_id
		btn.custom_minimum_size = Vector2(0, 62)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.disabled = not unlocked

		var status_text := "LOCKED"
		if is_all_clear:
			status_text = "CLEARED %d/%d" % [completed, total_levels]
		elif unlocked:
			status_text = "OPEN  %d/%d" % [completed, total_levels]

		btn.text = "W%02d · %s  [%s]\n%s" % [
			world.world_order,
			world.world_name.to_upper(),
			status_text,
			world.world_description,
		]
		btn.add_theme_font_size_override("font_size", 12)

		if is_all_clear:
			btn.add_theme_stylebox_override("normal", _style_completed)
			btn.add_theme_stylebox_override("hover", _style_unlocked_hover)
			btn.add_theme_stylebox_override("pressed", _style_unlocked_hover)
			btn.add_theme_color_override("font_color", Color(0.984314, 0.74902, 0.141176, 1))
		elif unlocked:
			btn.add_theme_stylebox_override("normal", _style_unlocked)
			btn.add_theme_stylebox_override("hover", _style_unlocked_hover)
			btn.add_theme_stylebox_override("pressed", _style_unlocked_hover)
			btn.add_theme_color_override("font_color", Color(0.972549, 0.980392, 0.988235, 1))
		else:
			btn.add_theme_stylebox_override("normal", _style_locked)
			btn.add_theme_stylebox_override("disabled", _style_locked)
			btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.51, 0.62, 1))

		btn.pressed.connect(_on_world_button_pressed.bind(world.world_id))
		_world_list.add_child(btn)
		_world_buttons[world.world_id] = btn


func _clear_world_buttons() -> void:
	for btn_variant in _world_buttons.values():
		var btn := btn_variant as Button
		if btn != null and is_instance_valid(btn):
			for conn in btn.pressed.get_connections():
				btn.pressed.disconnect(conn["callable"])
			if btn.get_parent() != null:
				btn.get_parent().remove_child(btn)
			btn.queue_free()
	_world_buttons.clear()


func _init_styles() -> void:
	if _style_unlocked != null:
		return
	_style_unlocked = StyleBoxFlat.new()
	_style_unlocked.bg_color = Color(0.0862745, 0.12549, 0.227451, 1)
	_style_unlocked.set_border_width_all(2)
	_style_unlocked.border_color = Color(0.219608, 0.741176, 0.972549, 1)
	_style_unlocked.set_content_margin_all(10)

	_style_unlocked_hover = StyleBoxFlat.new()
	_style_unlocked_hover.bg_color = Color(0.141176, 0.2, 0.34902, 1)
	_style_unlocked_hover.set_border_width_all(2)
	_style_unlocked_hover.border_color = Color(0.984314, 0.74902, 0.141176, 1)
	_style_unlocked_hover.set_content_margin_all(10)

	_style_completed = StyleBoxFlat.new()
	_style_completed.bg_color = Color(0.0941176, 0.145098, 0.235294, 1)
	_style_completed.set_border_width_all(2)
	_style_completed.border_color = Color(0.984314, 0.74902, 0.141176, 1)
	_style_completed.set_content_margin_all(10)

	_style_locked = StyleBoxFlat.new()
	_style_locked.bg_color = Color(0.0588235, 0.0784314, 0.141176, 1)
	_style_locked.set_border_width_all(1)
	_style_locked.border_color = Color(0.184314, 0.231373, 0.333333, 1)
	_style_locked.set_content_margin_all(10)
