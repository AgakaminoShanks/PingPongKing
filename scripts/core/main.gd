extends Node
## Main application coordinator for PingPongKing.
## Owns top-level screen transitions between MainMenu and PongMatch
## without leaking nodes, duplicating screens, or duplicating signal connections.

const MAIN_MENU_SCENE := preload("res://scenes/menus/main_menu.tscn")
const PONG_MATCH_SCENE := preload("res://scenes/game/pong_match.tscn")

enum ScreenType {
	NONE,
	MAIN_MENU,
	PONG_MATCH,
}

var _active_screen: Node
var _active_screen_type: ScreenType = ScreenType.NONE
var _is_transitioning: bool = false


func _ready() -> void:
	print("PingPongKing booted. Active input provider: %s" % InputManager.get_active_provider_name())
	var existing_menu := get_node_or_null("MainMenu")
	if existing_menu != null:
		_attach_main_menu(existing_menu)
	else:
		show_main_menu()


func _exit_tree() -> void:
	_detach_active_screen(false)


func show_main_menu() -> void:
	if _is_transitioning or _active_screen_type == ScreenType.MAIN_MENU:
		return
	_is_transitioning = true
	_detach_active_screen(true)
	var menu := MAIN_MENU_SCENE.instantiate()
	add_child(menu)
	_attach_main_menu(menu)
	_is_transitioning = false


func show_pong_match() -> void:
	if _is_transitioning or _active_screen_type == ScreenType.PONG_MATCH:
		return
	_is_transitioning = true
	_detach_active_screen(true)
	var match_scene := PONG_MATCH_SCENE.instantiate()
	add_child(match_scene)
	_attach_pong_match(match_scene)
	_is_transitioning = false


func get_active_screen() -> Node:
	return _active_screen


func get_active_screen_type() -> ScreenType:
	return _active_screen_type


func _attach_main_menu(menu: Node) -> void:
	_active_screen = menu
	_active_screen_type = ScreenType.MAIN_MENU
	if menu.has_signal("quick_match_requested") and not menu.quick_match_requested.is_connected(_on_quick_match_requested):
		menu.quick_match_requested.connect(_on_quick_match_requested)


func _attach_pong_match(match_scene: Node) -> void:
	_active_screen = match_scene
	_active_screen_type = ScreenType.PONG_MATCH
	if match_scene.has_signal("exit_to_menu_requested") and not match_scene.exit_to_menu_requested.is_connected(_on_exit_to_menu_requested):
		match_scene.exit_to_menu_requested.connect(_on_exit_to_menu_requested)


func _detach_active_screen(free_node: bool) -> void:
	if _active_screen == null:
		_active_screen_type = ScreenType.NONE
		return
	if _active_screen.has_signal("quick_match_requested") and _active_screen.quick_match_requested.is_connected(_on_quick_match_requested):
		_active_screen.quick_match_requested.disconnect(_on_quick_match_requested)
	if _active_screen.has_signal("exit_to_menu_requested") and _active_screen.exit_to_menu_requested.is_connected(_on_exit_to_menu_requested):
		_active_screen.exit_to_menu_requested.disconnect(_on_exit_to_menu_requested)
	var old_screen := _active_screen
	_active_screen = null
	_active_screen_type = ScreenType.NONE
	if free_node and is_instance_valid(old_screen):
		if old_screen.get_parent() == self:
			remove_child(old_screen)
		old_screen.queue_free()


func _on_quick_match_requested() -> void:
	show_pong_match()


func _on_exit_to_menu_requested() -> void:
	show_main_menu()
