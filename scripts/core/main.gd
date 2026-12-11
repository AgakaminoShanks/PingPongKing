extends Node
## Main application entry point for PingPongKing.
## Remains the top-level owner of screen navigation; Stage 3B will wire full match transitions.

var _main_menu: Node


func _ready() -> void:
	print("PingPongKing booted. Active input provider: %s" % InputManager.get_active_provider_name())
	_attach_main_menu(get_node_or_null("MainMenu"))


func _exit_tree() -> void:
	_detach_main_menu()


func _attach_main_menu(menu: Node) -> void:
	if menu == null:
		return
	_main_menu = menu
	if _main_menu.has_signal("quick_match_requested") and not _main_menu.quick_match_requested.is_connected(_on_quick_match_requested):
		_main_menu.quick_match_requested.connect(_on_quick_match_requested)


func _detach_main_menu() -> void:
	if _main_menu == null:
		return
	if _main_menu.has_signal("quick_match_requested") and _main_menu.quick_match_requested.is_connected(_on_quick_match_requested):
		_main_menu.quick_match_requested.disconnect(_on_quick_match_requested)
	_main_menu = null


func _on_quick_match_requested() -> void:
	# Stage 3A checkpoint exposes the navigation signal without transitioning into PongMatch yet.
	print("MainMenu: quick_match_requested emitted (match transition deferred to Stage 3B).")
