extends Node
## Main application coordinator for PingPongKing.
## Owns top-level screen transitions (MainMenu, WorldSelect, LevelSelect, PongMatch),
## CampaignManager lifecycle, and clean separation between Quick Match and Campaign flows.

const MAIN_MENU_SCENE := preload("res://scenes/menus/main_menu.tscn")
const WORLD_SELECT_SCENE := preload("res://scenes/menus/world_select.tscn")
const LEVEL_SELECT_SCENE := preload("res://scenes/menus/level_select.tscn")
const PONG_MATCH_SCENE := preload("res://scenes/game/pong_match.tscn")

enum ScreenType {
	NONE,
	MAIN_MENU,
	WORLD_SELECT,
	LEVEL_SELECT,
	PONG_MATCH,
}

var _campaign_manager: CampaignManager
var _active_screen: Node
var _active_screen_type: ScreenType = ScreenType.NONE
var _active_match_mode: int = MatchController.MatchMode.QUICK_MATCH
var _active_campaign_world_id: String = ""
var _active_campaign_level_id: String = ""
var _is_transitioning: bool = false


func _ready() -> void:
	_ensure_campaign_manager()
	var input_mgr := get_node_or_null("/root/InputManager")
	var provider_name := str(input_mgr.call("get_active_provider_name")) if input_mgr != null else "Unknown"
	print("PingPongKing booted. Active input provider: %s" % provider_name)
	var existing_menu := get_node_or_null("MainMenu")
	if existing_menu != null:
		_attach_main_menu(existing_menu)
	else:
		show_main_menu()


func _exit_tree() -> void:
	_detach_active_screen(false)


func get_campaign_manager() -> CampaignManager:
	_ensure_campaign_manager()
	return _campaign_manager


func configure_campaign_save_path(save_path: String) -> CampaignManager:
	_campaign_manager = CampaignManager.new(save_path)
	if _active_screen != null:
		if _active_screen is WorldSelect:
			(_active_screen as WorldSelect).set_campaign_manager(_campaign_manager)
		elif _active_screen is LevelSelect:
			(_active_screen as LevelSelect).configure(_campaign_manager, _campaign_manager.get_current_world_id())
	return _campaign_manager


func show_main_menu() -> void:
	if _is_transitioning or _active_screen_type == ScreenType.MAIN_MENU:
		return
	_is_transitioning = true
	_clear_active_match_context()
	_detach_active_screen(true)
	var menu := MAIN_MENU_SCENE.instantiate()
	add_child(menu)
	_attach_main_menu(menu)
	_is_transitioning = false


func show_world_select() -> void:
	if _is_transitioning or _active_screen_type == ScreenType.WORLD_SELECT:
		return
	_ensure_campaign_manager()
	_is_transitioning = true
	_clear_active_match_context()
	_detach_active_screen(true)
	var world_select := WORLD_SELECT_SCENE.instantiate() as WorldSelect
	world_select.set_campaign_manager(_campaign_manager)
	add_child(world_select)
	_attach_world_select(world_select)
	_is_transitioning = false


func show_level_select(world_id: String = "") -> bool:
	_ensure_campaign_manager()
	var target_world_id := world_id if not world_id.is_empty() else _campaign_manager.get_current_world_id()
	if not _campaign_manager.is_world_unlocked(target_world_id):
		return false
	if not _campaign_manager.select_world(target_world_id):
		return false
	if _is_transitioning:
		return false

	_clear_active_match_context()
	if _active_screen_type == ScreenType.LEVEL_SELECT and _active_screen is LevelSelect:
		(_active_screen as LevelSelect).configure(_campaign_manager, target_world_id)
		return true

	_is_transitioning = true
	_detach_active_screen(true)
	var level_select := LEVEL_SELECT_SCENE.instantiate() as LevelSelect
	level_select.configure(_campaign_manager, target_world_id)
	add_child(level_select)
	_attach_level_select(level_select)
	_is_transitioning = false
	return true


func show_pong_match() -> void:
	show_quick_match()


func show_quick_match() -> void:
	if _is_transitioning or _active_screen_type == ScreenType.PONG_MATCH:
		return
	_is_transitioning = true
	_detach_active_screen(true)
	_active_match_mode = MatchController.MatchMode.QUICK_MATCH
	_active_campaign_world_id = ""
	_active_campaign_level_id = ""
	var match_scene := PONG_MATCH_SCENE.instantiate() as MatchController
	match_scene.configure_quick_match()
	add_child(match_scene)
	_attach_pong_match(match_scene)
	_is_transitioning = false


func show_campaign_match(level_id: String) -> bool:
	_ensure_campaign_manager()
	var level := _campaign_manager.get_level(level_id)
	if level == null or level.is_placeholder or not _campaign_manager.is_world_unlocked(level.world_id) or not _campaign_manager.is_level_unlocked(level_id):
		return false
	if _is_transitioning or _active_screen_type == ScreenType.PONG_MATCH:
		return false
	if not _campaign_manager.select_level(level_id):
		return false

	var world := _campaign_manager.get_world(level.world_id)
	_is_transitioning = true
	_detach_active_screen(true)
	_active_match_mode = MatchController.MatchMode.CAMPAIGN_MATCH
	_active_campaign_world_id = level.world_id
	_active_campaign_level_id = level.level_id
	var match_scene := PONG_MATCH_SCENE.instantiate() as MatchController
	match_scene.configure_campaign_level(world, level)
	add_child(match_scene)
	_attach_pong_match(match_scene)
	_is_transitioning = false
	return true


func get_active_screen() -> Node:
	return _active_screen


func get_active_screen_type() -> ScreenType:
	return _active_screen_type


func get_active_match_mode() -> int:
	return _active_match_mode


func get_active_campaign_level_id() -> String:
	return _active_campaign_level_id


func _ensure_campaign_manager() -> void:
	if _campaign_manager == null:
		_campaign_manager = CampaignManager.new()


func _clear_active_match_context() -> void:
	_active_match_mode = MatchController.MatchMode.QUICK_MATCH
	_active_campaign_world_id = ""
	_active_campaign_level_id = ""


func _attach_main_menu(menu: Node) -> void:
	_active_screen = menu
	_active_screen_type = ScreenType.MAIN_MENU
	if menu.has_signal("quick_match_requested") and not menu.quick_match_requested.is_connected(_on_quick_match_requested):
		menu.quick_match_requested.connect(_on_quick_match_requested)
	if menu.has_signal("campaign_requested") and not menu.campaign_requested.is_connected(_on_campaign_requested):
		menu.campaign_requested.connect(_on_campaign_requested)


func _attach_world_select(world_select: Node) -> void:
	_active_screen = world_select
	_active_screen_type = ScreenType.WORLD_SELECT
	if world_select.has_signal("world_selected") and not world_select.world_selected.is_connected(_on_world_selected):
		world_select.world_selected.connect(_on_world_selected)
	if world_select.has_signal("back_to_menu_requested") and not world_select.back_to_menu_requested.is_connected(_on_back_to_menu_requested):
		world_select.back_to_menu_requested.connect(_on_back_to_menu_requested)


func _attach_level_select(level_select: Node) -> void:
	_active_screen = level_select
	_active_screen_type = ScreenType.LEVEL_SELECT
	if level_select.has_signal("level_play_requested") and not level_select.level_play_requested.is_connected(_on_level_play_requested):
		level_select.level_play_requested.connect(_on_level_play_requested)
	if level_select.has_signal("back_to_worlds_requested") and not level_select.back_to_worlds_requested.is_connected(_on_back_to_worlds_requested):
		level_select.back_to_worlds_requested.connect(_on_back_to_worlds_requested)


func _attach_pong_match(match_scene: Node) -> void:
	_active_screen = match_scene
	_active_screen_type = ScreenType.PONG_MATCH
	if match_scene.has_signal("exit_to_menu_requested") and not match_scene.exit_to_menu_requested.is_connected(_on_exit_to_menu_requested):
		match_scene.exit_to_menu_requested.connect(_on_exit_to_menu_requested)
	if match_scene.has_signal("campaign_match_completed") and not match_scene.campaign_match_completed.is_connected(_on_campaign_match_completed):
		match_scene.campaign_match_completed.connect(_on_campaign_match_completed)


func _detach_active_screen(free_node: bool) -> void:
	if _active_screen == null:
		_active_screen_type = ScreenType.NONE
		return
	if _active_screen.has_signal("quick_match_requested") and _active_screen.quick_match_requested.is_connected(_on_quick_match_requested):
		_active_screen.quick_match_requested.disconnect(_on_quick_match_requested)
	if _active_screen.has_signal("campaign_requested") and _active_screen.campaign_requested.is_connected(_on_campaign_requested):
		_active_screen.campaign_requested.disconnect(_on_campaign_requested)
	if _active_screen.has_signal("world_selected") and _active_screen.world_selected.is_connected(_on_world_selected):
		_active_screen.world_selected.disconnect(_on_world_selected)
	if _active_screen.has_signal("back_to_menu_requested") and _active_screen.back_to_menu_requested.is_connected(_on_back_to_menu_requested):
		_active_screen.back_to_menu_requested.disconnect(_on_back_to_menu_requested)
	if _active_screen.has_signal("level_play_requested") and _active_screen.level_play_requested.is_connected(_on_level_play_requested):
		_active_screen.level_play_requested.disconnect(_on_level_play_requested)
	if _active_screen.has_signal("back_to_worlds_requested") and _active_screen.back_to_worlds_requested.is_connected(_on_back_to_worlds_requested):
		_active_screen.back_to_worlds_requested.disconnect(_on_back_to_worlds_requested)
	if _active_screen.has_signal("exit_to_menu_requested") and _active_screen.exit_to_menu_requested.is_connected(_on_exit_to_menu_requested):
		_active_screen.exit_to_menu_requested.disconnect(_on_exit_to_menu_requested)
	if _active_screen.has_signal("campaign_match_completed") and _active_screen.campaign_match_completed.is_connected(_on_campaign_match_completed):
		_active_screen.campaign_match_completed.disconnect(_on_campaign_match_completed)

	var old_screen := _active_screen
	_active_screen = null
	_active_screen_type = ScreenType.NONE
	if free_node and is_instance_valid(old_screen):
		if old_screen.get_parent() == self:
			remove_child(old_screen)
		old_screen.queue_free()


func _on_quick_match_requested() -> void:
	show_quick_match()


func _on_campaign_requested() -> void:
	show_world_select()


func _on_world_selected(world_id: String) -> void:
	show_level_select(world_id)


func _on_back_to_menu_requested() -> void:
	show_main_menu()


func _on_level_play_requested(level_id: String) -> void:
	show_campaign_match(level_id)


func _on_back_to_worlds_requested() -> void:
	show_world_select()


func _on_campaign_match_completed(_world_id: String, level_id: String, player_won: bool, player_score: int, ai_score: int) -> void:
	if _active_match_mode != MatchController.MatchMode.CAMPAIGN_MATCH:
		return
	_ensure_campaign_manager()
	var report: Dictionary = {}
	var match_ctrl := _active_screen as MatchController
	if match_ctrl != null:
		report = match_ctrl.get_last_objective_report()
	if not bool(report.get("level_cleared", player_won)):
		return
	var completion_res := _campaign_manager.record_level_completion(level_id, player_score, ai_score, report)
	var unlocked_lvl_id := str(completion_res.get("newly_unlocked_level_id", ""))
	if not unlocked_lvl_id.is_empty():
		var unlocked_lvl := _campaign_manager.get_level(unlocked_lvl_id)
		completion_res["newly_unlocked_is_planned"] = unlocked_lvl != null and unlocked_lvl.is_placeholder
	if match_ctrl != null:
		match_ctrl.apply_campaign_completion_result(completion_res)


func _on_exit_to_menu_requested() -> void:
	if _active_match_mode == MatchController.MatchMode.CAMPAIGN_MATCH and not _active_campaign_world_id.is_empty():
		show_level_select(_active_campaign_world_id)
	else:
		show_main_menu()
