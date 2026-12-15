class_name MainMenu
extends Control
## Stage 3A Arcade Main Menu for PingPongKing.
## Owns menu presentation, How To Play instructions overlay, and desktop Quit action.
## Navigation transitions are delegated via signals to the top-level coordinator (main.gd).

signal quick_match_requested
signal campaign_requested
signal how_to_play_opened
signal how_to_play_closed
signal menu_quit_requested

## Allows automated tests to verify menu_quit_requested without closing the SceneTree runner.
var quit_on_request: bool = true

@onready var _title_label: Label = %TitleLabel
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _quick_match_button: Button = %QuickMatchButton
@onready var _campaign_button: Button = %CampaignButton
@onready var _how_to_play_button: Button = %HowToPlayButton
@onready var _quit_button: Button = %QuitButton
@onready var _how_to_play_overlay: Control = %HowToPlayOverlay
@onready var _close_instructions_button: Button = %CloseInstructionsButton


func _ready() -> void:
	_connect_signals()
	apply_platform_visibility(is_desktop_platform())
	_set_how_to_play_visible(false)


func _exit_tree() -> void:
	_disconnect_signals()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_how_to_play_open():
		close_how_to_play()


func _unhandled_input(event: InputEvent) -> void:
	if is_how_to_play_open() and event.is_action_pressed("ui_cancel"):
		close_how_to_play()
		var viewport := get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()


static func is_desktop_platform() -> bool:
	if OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web"):
		return false
	return OS.has_feature("pc") or OS.get_name() in [
		"Windows",
		"macOS",
		"Linux",
		"FreeBSD",
		"NetBSD",
		"OpenBSD",
		"BSD",
	]


func apply_platform_visibility(is_desktop: bool) -> void:
	if _quit_button != null:
		_quit_button.visible = is_desktop
		_quit_button.disabled = not is_desktop


func open_how_to_play() -> void:
	if is_how_to_play_open():
		return
	_set_how_to_play_visible(true)
	if _close_instructions_button != null and _close_instructions_button.is_inside_tree():
		_close_instructions_button.grab_focus()
	how_to_play_opened.emit()


func close_how_to_play() -> void:
	if not is_how_to_play_open():
		return
	_set_how_to_play_visible(false)
	if _how_to_play_button != null and _how_to_play_button.is_inside_tree():
		_how_to_play_button.grab_focus()
	how_to_play_closed.emit()


func is_how_to_play_open() -> bool:
	return _how_to_play_overlay != null and _how_to_play_overlay.visible


func trigger_quick_match() -> void:
	quick_match_requested.emit()


func trigger_campaign() -> void:
	campaign_requested.emit()


func trigger_quit() -> void:
	menu_quit_requested.emit()
	if quit_on_request and is_desktop_platform():
		var tree := get_tree()
		if tree != null:
			tree.quit()


func get_title_text() -> String:
	return _title_label.text if _title_label != null else ""


func get_subtitle_text() -> String:
	return _subtitle_label.text if _subtitle_label != null else ""


func _set_how_to_play_visible(should_show: bool) -> void:
	if _how_to_play_overlay != null:
		_how_to_play_overlay.visible = should_show


func _connect_signals() -> void:
	if _quick_match_button != null and not _quick_match_button.pressed.is_connected(_on_quick_match_pressed):
		_quick_match_button.pressed.connect(_on_quick_match_pressed)
	if _campaign_button != null and not _campaign_button.pressed.is_connected(_on_campaign_pressed):
		_campaign_button.pressed.connect(_on_campaign_pressed)
	if _how_to_play_button != null and not _how_to_play_button.pressed.is_connected(_on_how_to_play_pressed):
		_how_to_play_button.pressed.connect(_on_how_to_play_pressed)
	if _quit_button != null and not _quit_button.pressed.is_connected(_on_quit_pressed):
		_quit_button.pressed.connect(_on_quit_pressed)
	if _close_instructions_button != null and not _close_instructions_button.pressed.is_connected(_on_close_instructions_pressed):
		_close_instructions_button.pressed.connect(_on_close_instructions_pressed)
	if _how_to_play_overlay != null and not _how_to_play_overlay.gui_input.is_connected(_on_overlay_gui_input):
		_how_to_play_overlay.gui_input.connect(_on_overlay_gui_input)


func _disconnect_signals() -> void:
	if _quick_match_button != null and _quick_match_button.pressed.is_connected(_on_quick_match_pressed):
		_quick_match_button.pressed.disconnect(_on_quick_match_pressed)
	if _campaign_button != null and _campaign_button.pressed.is_connected(_on_campaign_pressed):
		_campaign_button.pressed.disconnect(_on_campaign_pressed)
	if _how_to_play_button != null and _how_to_play_button.pressed.is_connected(_on_how_to_play_pressed):
		_how_to_play_button.pressed.disconnect(_on_how_to_play_pressed)
	if _quit_button != null and _quit_button.pressed.is_connected(_on_quit_pressed):
		_quit_button.pressed.disconnect(_on_quit_pressed)
	if _close_instructions_button != null and _close_instructions_button.pressed.is_connected(_on_close_instructions_pressed):
		_close_instructions_button.pressed.disconnect(_on_close_instructions_pressed)
	if _how_to_play_overlay != null and _how_to_play_overlay.gui_input.is_connected(_on_overlay_gui_input):
		_how_to_play_overlay.gui_input.disconnect(_on_overlay_gui_input)


func _on_quick_match_pressed() -> void:
	trigger_quick_match()


func _on_campaign_pressed() -> void:
	trigger_campaign()


func _on_how_to_play_pressed() -> void:
	open_how_to_play()


func _on_close_instructions_pressed() -> void:
	close_how_to_play()


func _on_quit_pressed() -> void:
	trigger_quit()


func _on_overlay_gui_input(event: InputEvent) -> void:
	if not is_how_to_play_open():
		return
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			close_how_to_play()
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			close_how_to_play()
