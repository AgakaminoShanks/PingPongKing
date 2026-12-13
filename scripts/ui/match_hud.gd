class_name MatchHUD
extends Control
## Arcade HUD for Stage 2 displaying scores, opponent label, serve countdown,
## pause overlay, and match victory/defeat result screen.

signal pause_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed

@onready var _player_score_label: Label = %PlayerScoreLabel
@onready var _ai_score_label: Label = %AIScoreLabel
@onready var _opponent_label: Label = %OpponentLabel
@onready var _target_label: Label = %TargetLabel
@onready var _center_banner: Label = %CenterBanner
@onready var _pause_button: Button = %PauseButton
@onready var _pause_overlay: Control = %PauseOverlay
@onready var _resume_button: Button = %ResumeButton
@onready var _pause_restart_button: Button = %PauseRestartButton
@onready var _pause_menu_button: Button = %PauseMenuButton
@onready var _result_overlay: Control = %ResultOverlay
@onready var _result_title_label: Label = %ResultTitleLabel
@onready var _final_score_label: Label = %FinalScoreLabel
@onready var _result_restart_button: Button = %ResultRestartButton
@onready var _result_menu_button: Button = %ResultMenuButton


var _context_prefix: String = ""
var _boss_intro_banner: String = ""
var _boss_victory_banner: String = ""


func _ready() -> void:
	_connect_buttons()
	set_paused_visible(false)
	hide_match_result()
	hide_center_banner()


func _exit_tree() -> void:
	_disconnect_buttons()


func set_match_context(context_prefix: String = "", menu_button_text: String = "MAIN MENU") -> void:
	_context_prefix = context_prefix.strip_edges()
	if _pause_menu_button != null:
		_pause_menu_button.text = menu_button_text
	if _result_menu_button != null:
		_result_menu_button.text = menu_button_text


func set_boss_presentation(boss_profile: Dictionary) -> void:
	var enabled := bool(boss_profile.get("enabled", false))
	_boss_intro_banner = str(boss_profile.get("intro_banner", "")).strip_edges() if enabled else ""
	_boss_victory_banner = str(boss_profile.get("victory_banner", "")).strip_edges() if enabled else ""
	if _target_label != null:
		if enabled:
			var accent: Color = boss_profile.get("aura_color", Color(0.85098, 0.27451, 0.937255, 1))
			_target_label.add_theme_color_override("font_color", accent)
		else:
			_target_label.add_theme_color_override("font_color", Color(0.580392, 0.639216, 0.721569, 1))


func set_opponent_name(opponent_name: String, target_score: int) -> void:
	if _opponent_label != null:
		_opponent_label.text = "VS %s" % opponent_name
	if _target_label != null:
		if _context_prefix.is_empty():
			_target_label.text = "FIRST TO %d" % target_score
		else:
			_target_label.text = "%s · FIRST TO %d" % [_context_prefix, target_score]


func set_scores(player_score: int, ai_score: int) -> void:
	if _player_score_label != null:
		_player_score_label.text = str(player_score)
	if _ai_score_label != null:
		_ai_score_label.text = str(ai_score)


func show_serve_countdown(seconds_left: float, serve_dir: int) -> void:
	if _center_banner == null:
		return
	var ticks := maxi(int(ceilf(seconds_left * 2.5)), 1)
	var direction_text := "SERVE -> AI" if serve_dir >= 0 else "<- SERVE TO YOU"
	if not _boss_intro_banner.is_empty():
		_center_banner.text = "%s\n%s · %d" % [_boss_intro_banner, direction_text, ticks]
	else:
		_center_banner.text = "%s\n%d" % [direction_text, ticks]
	_center_banner.visible = true


func show_point_scored(player_scored: bool) -> void:
	if _center_banner == null:
		return
	_center_banner.text = "POINT · YOU" if player_scored else "POINT · AI"
	_center_banner.visible = true


func hide_center_banner() -> void:
	if _center_banner != null:
		_center_banner.visible = false


func set_paused_visible(is_paused: bool) -> void:
	if _pause_overlay != null:
		_pause_overlay.visible = is_paused
	if _pause_button != null:
		_pause_button.disabled = is_paused


func show_match_result(player_won: bool, player_score: int, ai_score: int) -> void:
	if _result_title_label != null:
		_result_title_label.text = "YOU WIN!" if player_won else "AI WINS!"
	if _final_score_label != null:
		if player_won and not _boss_victory_banner.is_empty():
			_final_score_label.text = "%s\nFINAL SCORE  %d - %d" % [_boss_victory_banner, player_score, ai_score]
		else:
			_final_score_label.text = "FINAL SCORE  %d - %d" % [player_score, ai_score]
	if _result_overlay != null:
		_result_overlay.visible = true
	if _pause_button != null:
		_pause_button.disabled = true


func hide_match_result() -> void:
	if _result_overlay != null:
		_result_overlay.visible = false
	if _pause_button != null:
		_pause_button.disabled = false


func _connect_buttons() -> void:
	if _pause_button != null and not _pause_button.pressed.is_connected(_on_pause_pressed):
		_pause_button.pressed.connect(_on_pause_pressed)
	if _resume_button != null and not _resume_button.pressed.is_connected(_on_resume_pressed):
		_resume_button.pressed.connect(_on_resume_pressed)
	if _pause_restart_button != null and not _pause_restart_button.pressed.is_connected(_on_restart_pressed):
		_pause_restart_button.pressed.connect(_on_restart_pressed)
	if _pause_menu_button != null and not _pause_menu_button.pressed.is_connected(_on_menu_pressed):
		_pause_menu_button.pressed.connect(_on_menu_pressed)
	if _result_restart_button != null and not _result_restart_button.pressed.is_connected(_on_restart_pressed):
		_result_restart_button.pressed.connect(_on_restart_pressed)
	if _result_menu_button != null and not _result_menu_button.pressed.is_connected(_on_menu_pressed):
		_result_menu_button.pressed.connect(_on_menu_pressed)


func _disconnect_buttons() -> void:
	if _pause_button != null and _pause_button.pressed.is_connected(_on_pause_pressed):
		_pause_button.pressed.disconnect(_on_pause_pressed)
	if _resume_button != null and _resume_button.pressed.is_connected(_on_resume_pressed):
		_resume_button.pressed.disconnect(_on_resume_pressed)
	if _pause_restart_button != null and _pause_restart_button.pressed.is_connected(_on_restart_pressed):
		_pause_restart_button.pressed.disconnect(_on_restart_pressed)
	if _pause_menu_button != null and _pause_menu_button.pressed.is_connected(_on_menu_pressed):
		_pause_menu_button.pressed.disconnect(_on_menu_pressed)
	if _result_restart_button != null and _result_restart_button.pressed.is_connected(_on_restart_pressed):
		_result_restart_button.pressed.disconnect(_on_restart_pressed)
	if _result_menu_button != null and _result_menu_button.pressed.is_connected(_on_menu_pressed):
		_result_menu_button.pressed.disconnect(_on_menu_pressed)


func _on_pause_pressed() -> void:
	pause_pressed.emit()


func _on_resume_pressed() -> void:
	resume_pressed.emit()


func _on_restart_pressed() -> void:
	restart_pressed.emit()


func _on_menu_pressed() -> void:
	menu_pressed.emit()
