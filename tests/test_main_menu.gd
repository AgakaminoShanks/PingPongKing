extends SceneTree
## Headless verification script for Stage 3A MainMenu scene and behaviour.
## Run with: godot --headless --path . --script res://tests/test_main_menu.gd

const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"
const MAIN_MENU_SCENE_PATH := "res://scenes/menus/main_menu.tscn"


func _init() -> void:
	var passed := _run_all_tests()
	quit(0 if passed else 1)


func _run_all_tests() -> bool:
	if not _test_main_menu_scene():
		return false
	if not _test_main_scene_hosts_main_menu():
		return false
	print("All Stage 3A main menu tests passed.")
	return true


func _test_main_menu_scene() -> bool:
	var packed := load(MAIN_MENU_SCENE_PATH) as PackedScene
	if packed == null:
		push_error("Failed to load %s" % MAIN_MENU_SCENE_PATH)
		return false

	var menu := packed.instantiate()
	if menu == null:
		push_error("Failed to instantiate MainMenu scene.")
		return false

	menu.quit_on_request = false
	root.add_child(menu)

	var title_label := menu.get_node_or_null("%TitleLabel") as Label
	var subtitle_label := menu.get_node_or_null("%SubtitleLabel") as Label
	var quick_match_btn := menu.get_node_or_null("%QuickMatchButton") as Button
	var how_to_play_btn := menu.get_node_or_null("%HowToPlayButton") as Button
	var quit_btn := menu.get_node_or_null("%QuitButton") as Button
	var overlay := menu.get_node_or_null("%HowToPlayOverlay") as Control
	var close_btn := menu.get_node_or_null("%CloseInstructionsButton") as Button

	if title_label == null or subtitle_label == null:
		push_error("Missing TitleLabel or SubtitleLabel in MainMenu.")
		menu.free()
		return false
	if title_label.text != "PINGPONGKING" or subtitle_label.text != "ARCADE TABLE TENNIS":
		push_error("Unexpected title or subtitle text in MainMenu.")
		menu.free()
		return false
	if quick_match_btn == null or how_to_play_btn == null or quit_btn == null or overlay == null or close_btn == null:
		push_error("Missing required MainMenu UI nodes.")
		menu.free()
		return false

	# 1. Quick Match signal emission
	var quick_match_count := [0]
	menu.quick_match_requested.connect(func() -> void:
		quick_match_count[0] += 1
	)
	quick_match_btn.pressed.emit()
	if quick_match_count[0] != 1:
		push_error("Expected quick_match_requested signal when QuickMatchButton pressed.")
		menu.free()
		return false

	# 2. How To Play starts closed, opens on button press, closes on close button
	if overlay.visible:
		push_error("Expected HowToPlayOverlay to start hidden.")
		menu.free()
		return false

	var opened_count := [0]
	var closed_count := [0]
	menu.how_to_play_opened.connect(func() -> void:
		opened_count[0] += 1
	)
	menu.how_to_play_closed.connect(func() -> void:
		closed_count[0] += 1
	)

	how_to_play_btn.pressed.emit()
	if not overlay.visible or opened_count[0] != 1:
		push_error("Expected HowToPlayOverlay to open and emit how_to_play_opened.")
		menu.free()
		return false

	close_btn.pressed.emit()
	if overlay.visible or closed_count[0] != 1:
		push_error("Expected HowToPlayOverlay to close and emit how_to_play_closed.")
		menu.free()
		return false

	# 3. Quit visibility desktop-only & quit signal emission
	menu.apply_platform_visibility(false)
	if quit_btn.visible:
		push_error("Expected QuitButton hidden on mobile/Android platforms.")
		menu.free()
		return false

	menu.apply_platform_visibility(true)
	if not quit_btn.visible:
		push_error("Expected QuitButton visible on desktop platforms.")
		menu.free()
		return false

	var quit_count := [0]
	menu.menu_quit_requested.connect(func() -> void:
		quit_count[0] += 1
	)
	quit_btn.pressed.emit()
	if quit_count[0] != 1:
		push_error("Expected menu_quit_requested signal when QuitButton pressed.")
		menu.free()
		return false

	root.remove_child(menu)
	menu.free()
	return true


func _test_main_scene_hosts_main_menu() -> bool:
	var packed := load(MAIN_SCENE_PATH) as PackedScene
	if packed == null:
		push_error("Failed to load %s" % MAIN_SCENE_PATH)
		return false
	var main_node := packed.instantiate()
	if main_node == null:
		push_error("Failed to instantiate %s" % MAIN_SCENE_PATH)
		return false
	if main_node.get_node_or_null("MainMenu") == null:
		push_error("Expected Main scene to host MainMenu child node.")
		main_node.free()
		return false
	if main_node.get_node_or_null("PongMatch") != null:
		push_error("Stage 3A Main scene must not instantiate PongMatch yet.")
		main_node.free()
		return false
	main_node.free()
	return true
