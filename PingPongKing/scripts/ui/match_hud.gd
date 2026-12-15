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
@onready var _objective_hud_label: Label = %ObjectiveHudLabel
@onready var _powerup_toast_label: Label = %PowerUpToastLabel
@onready var _powerup_hud_label: Label = %PowerUpHudLabel
@onready var _boss_status_label: Label = %BossStatusLabel
@onready var _hazard_status_label: Label = %HazardStatusLabel
@onready var _center_banner: Label = %CenterBanner
@onready var _pause_button: Button = %PauseButton
@onready var _pause_overlay: Control = %PauseOverlay
@onready var _resume_button: Button = %ResumeButton
@onready var _pause_restart_button: Button = %PauseRestartButton
@onready var _pause_menu_button: Button = %PauseMenuButton
@onready var _result_overlay: Control = %ResultOverlay
@onready var _result_title_label: Label = %ResultTitleLabel
@onready var _final_score_label: Label = %FinalScoreLabel
@onready var _result_objective_label: Label = %ResultObjectiveLabel
@onready var _result_restart_button: Button = %ResultRestartButton
@onready var _result_menu_button: Button = %ResultMenuButton


var _context_prefix: String = ""
var _boss_intro_banner: String = ""
var _boss_victory_banner: String = ""
var _boss_display_name: String = ""
var _objective_title: String = ""
var _objective_desc: String = ""
var _powerups_enabled: bool = false
var _powerup_toast_timer: float = 0.0
var _hazard_enabled: bool = false


func _ready() -> void:
	_connect_buttons()
	set_paused_visible(false)
	hide_match_result()
	hide_center_banner()
	clear_powerups()
	clear_boss_hud()
	clear_hazard_hud()
	if _objective_hud_label != null:
		_objective_hud_label.visible = false
	if _result_objective_label != null:
		_result_objective_label.visible = false


func _process(delta: float) -> void:
	if _powerup_toast_timer > 0.0:
		_powerup_toast_timer -= delta
		if _powerup_toast_timer <= 0.0:
			_powerup_toast_timer = 0.0
			if _powerup_toast_label != null:
				_powerup_toast_label.visible = false
				_powerup_toast_label.text = ""


func _exit_tree() -> void:
	_disconnect_buttons()


func set_match_context(context_prefix: String = "", menu_button_text: String = "MAIN MENU") -> void:
	_context_prefix = context_prefix.strip_edges()
	if _pause_menu_button != null:
		_pause_menu_button.text = menu_button_text
	if _result_menu_button != null:
		_result_menu_button.text = menu_button_text


func set_objective_info(title: String = "", description: String = "") -> void:
	_objective_title = title.strip_edges()
	_objective_desc = description.strip_edges()
	if _objective_hud_label != null:
		if _objective_title.is_empty() and _objective_desc.is_empty():
			_objective_hud_label.text = ""
			_objective_hud_label.visible = false
		else:
			_objective_hud_label.text = _objective_title
			_objective_hud_label.add_theme_color_override("font_color", Color(0.219608, 0.741176, 0.972549, 1))
			_objective_hud_label.visible = true


func update_objective_status(status: Dictionary) -> void:
	if _objective_hud_label == null:
		return
	if status.is_empty():
		_objective_hud_label.visible = false
		_objective_hud_label.text = ""
		return
	var badge := str(status.get("hud_badge", _objective_title))
	_objective_hud_label.text = badge
	_objective_hud_label.visible = not badge.is_empty()
	var tone := str(status.get("tone", "normal"))
	match tone:
		"failed":
			_objective_hud_label.add_theme_color_override("font_color", Color(0.984314, 0.443137, 0.521569, 1))
		"warning":
			_objective_hud_label.add_theme_color_override("font_color", Color(0.984314, 0.74902, 0.141176, 1))
		"ready":
			_objective_hud_label.add_theme_color_override("font_color", Color(0.203922, 0.827451, 0.6, 1))
		_:
			_objective_hud_label.add_theme_color_override("font_color", Color(0.219608, 0.741176, 0.972549, 1))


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


func set_powerups_enabled(enabled: bool) -> void:
	_powerups_enabled = enabled
	if not enabled:
		clear_powerups()
	elif _powerup_hud_label != null:
		_powerup_hud_label.visible = false
		_powerup_hud_label.text = ""


func update_active_powerups(effects_summary: Array) -> void:
	if _powerup_hud_label == null:
		return
	if not _powerups_enabled or effects_summary.is_empty():
		_powerup_hud_label.visible = false
		_powerup_hud_label.text = ""
		return

	var parts: Array[String] = []
	for item_variant in effects_summary:
		if not (item_variant is Dictionary):
			continue
		var item := item_variant as Dictionary
		var badge := str(item.get("badge", ""))
		var side := int(item.get("target_side", 0))
		var side_tag := ""
		if side < 0:
			side_tag = "YOU "
		elif side > 0:
			side_tag = "AI "
		var charges := int(item.get("charges_remaining", 0))
		if charges > 0:
			parts.append("%s%s [%d HIT]" % [side_tag, badge, charges])
		else:
			parts.append("%s%s %.1fs" % [side_tag, badge, float(item.get("remaining_seconds", 0.0))])
		if parts.size() >= 3:
			break

	_powerup_hud_label.text = " · ".join(parts)
	_powerup_hud_label.visible = not parts.is_empty()


func show_powerup_banner(message: String, color: Color = Color(0.219608, 0.741176, 0.972549, 1)) -> void:
	if _powerup_toast_label == null:
		return
	if not _powerups_enabled and _boss_display_name.is_empty():
		return
	var trimmed := message.strip_edges()
	if trimmed.is_empty():
		return
	_powerup_toast_label.text = trimmed
	_powerup_toast_label.add_theme_color_override("font_color", color)
	_powerup_toast_label.visible = true
	_powerup_toast_timer = 1.4


func clear_powerups() -> void:
	_powerup_toast_timer = 0.0
	if _powerup_hud_label != null:
		_powerup_hud_label.visible = false
		_powerup_hud_label.text = ""
	if _powerup_toast_label != null:
		_powerup_toast_label.visible = false
		_powerup_toast_label.text = ""


func set_boss_encounter(boss_data: BossData) -> void:
	if boss_data == null:
		clear_boss_hud()
		return
	_boss_display_name = boss_data.display_name
	if _opponent_label != null and not _boss_display_name.is_empty():
		_opponent_label.text = "BOSS · %s" % _boss_display_name
	if _boss_status_label != null:
		_boss_status_label.text = "%s · READY" % _boss_display_name
		_boss_status_label.add_theme_color_override("font_color", Color(0.24, 0.92, 0.45, 1))
		_boss_status_label.visible = true


func update_boss_status(status: Dictionary) -> void:
	if _boss_status_label == null:
		return
	if status.is_empty() or _boss_display_name.is_empty():
		_boss_status_label.visible = false
		_boss_status_label.text = ""
		return

	var b_name := str(status.get("boss_name", _boss_display_name))
	var phase_num := int(status.get("phase_number", 1))
	var ab_name := str(status.get("display_name", ""))
	var st_name := str(status.get("state_name", "IDLE"))
	var rem := float(status.get("remaining_seconds", 0.0))
	var hint := str(status.get("counter_hint", ""))
	var c_prog := int(status.get("counter_progress", 0))
	var c_tgt := int(status.get("counter_target", 0))

	match st_name:
		"TELEGRAPH":
			_boss_status_label.text = "WARNING: %s (%.1fs) · %s" % [ab_name, rem, hint]
			_boss_status_label.add_theme_color_override("font_color", Color(0.984314, 0.74902, 0.141176, 1))
		"CAST", "ACTIVE":
			if bool(status.get("modifier_buff_active", false)):
				_boss_status_label.text = "%s CHARGED %.1fs · 2x BALL SPEED" % [ab_name, rem]
				_boss_status_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.16, 1))
			else:
				var counter_tag := " [%d/%d]" % [c_prog, c_tgt] if c_tgt > 0 else ""
				_boss_status_label.text = "%s ACTIVE %.1fs%s · %s" % [ab_name, rem, counter_tag, hint]
				_boss_status_label.add_theme_color_override("font_color", Color(0.24, 0.92, 0.45, 1))
		"COOLDOWN":
			if bool(status.get("was_countered", false)) and int(status.get("category", -1)) == BossAbilityData.AbilityCategory.BALL_MODIFIER:
				_boss_status_label.text = "%s DISCHARGED · CD %.1fs" % [ab_name, rem]
				_boss_status_label.add_theme_color_override("font_color", Color(0.18, 0.92, 1.0, 1))
			else:
				_boss_status_label.text = "%s RECOVERING · CD %.1fs" % [b_name, rem]
				_boss_status_label.add_theme_color_override("font_color", Color(0.66, 0.45, 0.96, 1))
		_:
			var wait_s := float(status.get("idle_wait_seconds", 0.0))
			_boss_status_label.text = "%s · P%d · NEXT %.1fs" % [b_name, phase_num, wait_s]
			_boss_status_label.add_theme_color_override("font_color", Color(0.219608, 0.741176, 0.972549, 1))
	_boss_status_label.visible = true


func show_boss_banner(message: String, color: Color = Color(0.24, 0.92, 0.45, 1)) -> void:
	if _powerup_toast_label == null:
		return
	var trimmed := message.strip_edges()
	if trimmed.is_empty():
		return
	_powerup_toast_label.text = trimmed
	_powerup_toast_label.add_theme_color_override("font_color", color)
	_powerup_toast_label.visible = true
	_powerup_toast_timer = 1.4


func clear_boss_hud() -> void:
	_boss_display_name = ""
	if _boss_status_label != null:
		_boss_status_label.visible = false
		_boss_status_label.text = ""


func set_hazard_enabled(enabled: bool, display_name: String = "POWER GRID SURGE") -> void:
	_hazard_enabled = enabled
	if not enabled:
		clear_hazard_hud()
		return
	if _hazard_status_label != null:
		var has_boss_bar := _boss_status_label != null and _boss_status_label.visible
		_hazard_status_label.offset_top = 96.0 if has_boss_bar else 81.0
		_hazard_status_label.offset_bottom = 112.0 if has_boss_bar else 97.0
		var upper_name := display_name.to_upper()
		var status_suffix := "GRID STABLE"
		if upper_name == "ARC DISCHARGE":
			status_suffix = "CONDUITS STABLE"
		elif upper_name == "STATIC CLING":
			status_suffix = "FIELD STABLE"
		_hazard_status_label.text = "%s · %s" % [display_name, status_suffix]
		_hazard_status_label.add_theme_color_override("font_color", Color(0.580392, 0.82, 0.95, 1))
		_hazard_status_label.visible = true


func update_hazard_status(status: Dictionary) -> void:
	if _hazard_status_label == null:
		return
	if status.is_empty() or not bool(status.get("enabled", false)):
		clear_hazard_hud()
		return
	_hazard_enabled = true
	var has_boss_bar := _boss_status_label != null and _boss_status_label.visible
	_hazard_status_label.offset_top = 96.0 if has_boss_bar else 81.0
	_hazard_status_label.offset_bottom = 112.0 if has_boss_bar else 97.0
	var haz_type := str(status.get("hazard_type", "power_grid_surge"))
	var st_name := str(status.get("state_name", "NORMAL"))
	var rem := float(status.get("remaining_seconds", 0.0))

	if haz_type == "arc_discharge":
		match st_name:
			"WARNING":
				_hazard_status_label.text = "! CONDUIT WARNING %.1fS !" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.16, 1))
			"ACTIVE":
				if bool(status.get("zone_discharged", false)):
					_hazard_status_label.text = "ARC DISCHARGE %.1fS · DISCHARGED" % rem
					_hazard_status_label.add_theme_color_override("font_color", Color(0.50, 0.84, 0.92, 1))
				else:
					_hazard_status_label.text = "ARC DISCHARGE %.1fS · AVOID ARC" % rem
					_hazard_status_label.add_theme_color_override("font_color", Color(0.18, 0.92, 1.0, 1))
			"RECOVERY":
				_hazard_status_label.text = "GRID RECOVERING %.1fS" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(0.203922, 0.827451, 0.6, 1))
			_:
				_hazard_status_label.text = "CONDUITS STABLE · NEXT %.1fS" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(0.580392, 0.82, 0.95, 1))
	elif haz_type == "magnetic_field":
		match st_name:
			"WARNING":
				_hazard_status_label.text = "! MAGNETIC WARNING %.1fS !" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(0.18, 0.92, 1.0, 1))
			"ACTIVE":
				_hazard_status_label.text = "STATIC CLING ACTIVE %.1fS" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(0.75, 0.48, 1.0, 1))
			"RECOVERY":
				_hazard_status_label.text = "FIELD RECOVERING %.1fS" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(0.203922, 0.827451, 0.6, 1))
			_:
				_hazard_status_label.text = "FIELD STABLE · NEXT %.1fS" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(0.580392, 0.82, 0.95, 1))
	else:
		var mult := float(status.get("multiplier", 1.0))
		var pct := int(round((mult - 1.0) * 100.0))
		match st_name:
			"WARNING":
				_hazard_status_label.text = "! SURGE WARNING %.1fS !" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.16, 1))
			"SURGE":
				_hazard_status_label.text = "POWER SURGE %.1fS · +%d%% BALL SPEED" % [rem, pct]
				_hazard_status_label.add_theme_color_override("font_color", Color(0.18, 0.92, 1.0, 1))
			"RECOVERY":
				_hazard_status_label.text = "GRID RECOVERY %.1fS · NORMAL SPEED" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(0.203922, 0.827451, 0.6, 1))
			_:
				_hazard_status_label.text = "POWER GRID NORMAL · NEXT %.1fS" % rem
				_hazard_status_label.add_theme_color_override("font_color", Color(0.580392, 0.82, 0.95, 1))
	_hazard_status_label.visible = true


func show_hazard_banner(message: String, color: Color = Color(1.0, 0.85, 0.16, 1)) -> void:
	if _powerup_toast_label == null or not _hazard_enabled:
		return
	var trimmed := message.strip_edges()
	if trimmed.is_empty():
		return
	_powerup_toast_label.text = trimmed
	_powerup_toast_label.add_theme_color_override("font_color", color)
	_powerup_toast_label.visible = true
	_powerup_toast_timer = 1.4


func clear_hazard_hud() -> void:
	_hazard_enabled = false
	if _hazard_status_label != null:
		_hazard_status_label.visible = false
		_hazard_status_label.text = ""
	if not _powerups_enabled and _boss_display_name.is_empty():
		_powerup_toast_timer = 0.0
		if _powerup_toast_label != null:
			_powerup_toast_label.visible = false
			_powerup_toast_label.text = ""


func set_opponent_name(opponent_name: String, target_score: int) -> void:
	if _opponent_label != null:
		if not _boss_display_name.is_empty():
			_opponent_label.text = "BOSS · %s" % _boss_display_name
		else:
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
	if not _boss_intro_banner.is_empty() and not _objective_desc.is_empty():
		_center_banner.text = "%s\n%s\n%s · %d" % [_boss_intro_banner, _objective_desc, direction_text, ticks]
	elif not _boss_intro_banner.is_empty():
		_center_banner.text = "%s\n%s · %d" % [_boss_intro_banner, direction_text, ticks]
	elif not _objective_desc.is_empty():
		_center_banner.text = "%s\n%s\n%s · %d" % [_objective_title, _objective_desc, direction_text, ticks]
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
	if _result_objective_label != null:
		_result_objective_label.visible = false
		_result_objective_label.text = ""
	if _result_overlay != null:
		_result_overlay.visible = true
	if _pause_button != null:
		_pause_button.disabled = true


func set_campaign_result_details(objective_report: Dictionary, completion_result: Dictionary = {}) -> void:
	if _result_objective_label == null:
		return
	if objective_report.is_empty():
		_result_objective_label.visible = false
		_result_objective_label.text = ""
		return

	var level_cleared := bool(objective_report.get("level_cleared", false))
	var match_won := bool(objective_report.get("match_won", false))
	var reason := str(objective_report.get("reason", ""))
	var has_bonus := bool(objective_report.get("has_bonus", false))
	var bonus_completed := bool(objective_report.get("bonus_completed", false))
	var bonus_desc := str(objective_report.get("bonus_description", ""))
	var lines: Array[String] = []

	if level_cleared:
		if _result_title_label != null:
			_result_title_label.text = "LEVEL CLEARED!"
		lines.append("OBJECTIVE COMPLETE")
		if has_bonus:
			lines.append("BONUS: %s (%s)" % [bonus_desc.to_upper(), "MASTERED!" if bonus_completed else "MISSED"])
		var next_world := str(completion_result.get("newly_unlocked_world_id", ""))
		var next_level := str(completion_result.get("newly_unlocked_level_id", ""))
		var next_is_planned := bool(completion_result.get("newly_unlocked_is_planned", false))
		if not next_world.is_empty():
			lines.append("NEXT WORLD UNLOCKED!")
		elif not next_level.is_empty():
			if next_is_planned:
				lines.append("NEXT STAGE (%s): PLANNED" % next_level.to_upper().replace("_", "-"))
			else:
				lines.append("UNLOCKED: %s" % next_level.to_upper().replace("_", "-"))
		_result_objective_label.add_theme_color_override("font_color", Color(0.203922, 0.827451, 0.6, 1))
	else:
		if _result_title_label != null:
			_result_title_label.text = "CHALLENGE FAILED" if match_won else "DEFEAT"
		lines.append("OBJECTIVE FAILED")
		if not reason.is_empty():
			lines.append(reason)
		_result_objective_label.add_theme_color_override("font_color", Color(0.984314, 0.443137, 0.521569, 1))

	_result_objective_label.text = "\n".join(lines)
	_result_objective_label.visible = true


func hide_match_result() -> void:
	if _result_overlay != null:
		_result_overlay.visible = false
	if _result_objective_label != null:
		_result_objective_label.visible = false
		_result_objective_label.text = ""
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
