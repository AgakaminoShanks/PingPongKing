class_name CampaignObjectiveEvaluator
extends RefCounted
## Centralized, level-agnostic evaluator for campaign match objectives.
## Tracks active play duration, opponent score thresholds, early failure checks,
## and single-emission final objective + optional bonus evaluation.

var _objective: CampaignObjectiveData
var _target_score: int = 5
var _elapsed_play_seconds: float = 0.0
var _peak_ai_score: int = 0
var _early_failed: bool = false
var _early_fail_reason: String = ""
var _finalized: bool = false
var _last_report: Dictionary = {}


func configure(objective: CampaignObjectiveData, fallback_target_score: int = 5) -> void:
	_objective = objective
	_target_score = maxi(objective.target_score if objective != null else fallback_target_score, 1)
	reset()


func is_configured() -> bool:
	return _objective != null


func get_objective() -> CampaignObjectiveData:
	return _objective


func reset() -> void:
	_elapsed_play_seconds = 0.0
	_peak_ai_score = 0
	_early_failed = false
	_early_fail_reason = ""
	_finalized = false
	_last_report = {}


func get_elapsed_play_seconds() -> float:
	return _elapsed_play_seconds


func get_remaining_seconds() -> float:
	if _objective == null or _objective.time_limit_seconds <= 0.0:
		return -1.0
	return maxf(_objective.time_limit_seconds - _elapsed_play_seconds, 0.0)


func get_peak_ai_score() -> int:
	return _peak_ai_score


func is_finalized() -> bool:
	return _finalized


func get_last_report() -> Dictionary:
	return _last_report.duplicate(true)


func step(delta: float, is_active_play: bool) -> Dictionary:
	if _objective == null or _finalized or not is_active_play or delta <= 0.0:
		return {}
	_elapsed_play_seconds += delta

	if _objective.time_limit_seconds > 0.0 and _elapsed_play_seconds >= _objective.time_limit_seconds:
		if not _objective.is_optional_bonus and _objective.objective_type in [
			CampaignObjectiveData.ObjectiveType.TIMED_VICTORY,
			CampaignObjectiveData.ObjectiveType.PERFORMANCE_VICTORY,
		]:
			_early_failed = true
			_early_fail_reason = "TIME LIMIT EXPIRED (%.0FS)" % _objective.time_limit_seconds
			return {"mandatory_failed": true, "reason": _early_fail_reason}
	return {}


func on_score_changed(player_score: int, ai_score: int) -> Dictionary:
	_peak_ai_score = maxi(_peak_ai_score, ai_score)
	if _objective == null or _finalized:
		return {}

	if _objective.max_opponent_score >= 0 and ai_score > _objective.max_opponent_score:
		if not _objective.is_optional_bonus and _objective.objective_type in [
			CampaignObjectiveData.ObjectiveType.CLEAN_VICTORY,
			CampaignObjectiveData.ObjectiveType.PERFORMANCE_VICTORY,
		]:
			_early_failed = true
			_early_fail_reason = "AI SCORE CAP EXCEEDED (%d/%d)" % [ai_score, _objective.max_opponent_score]
			return {"mandatory_failed": true, "reason": _early_fail_reason}

	# Detect if the player is about to win or won without satisfying comeback threshold.
	if player_score >= _target_score and _objective.objective_type == CampaignObjectiveData.ObjectiveType.COMEBACK_VICTORY:
		if _peak_ai_score < _objective.min_opponent_score_reached and not _objective.is_optional_bonus:
			_early_fail_reason = "NEEDED AI TO REACH %d PTS (REACHED %d)" % [_objective.min_opponent_score_reached, _peak_ai_score]

	return {}


func evaluate_match_end(player_won_match: bool, player_score: int, ai_score: int) -> Dictionary:
	if _finalized and not _last_report.is_empty():
		return _last_report.duplicate(true)

	_peak_ai_score = maxi(_peak_ai_score, ai_score)
	_finalized = true

	if _objective == null:
		_last_report = {
			"objective_id": "",
			"objective_type": CampaignObjectiveData.ObjectiveType.STANDARD_VICTORY,
			"display_name": "STANDARD VICTORY",
			"match_won": player_won_match,
			"objective_completed": player_won_match,
			"level_cleared": player_won_match,
			"is_optional_bonus": false,
			"has_bonus": false,
			"bonus_completed": false,
			"bonus_description": "",
			"reason": "VICTORY" if player_won_match else "DEFEAT",
			"elapsed_seconds": _elapsed_play_seconds,
			"player_score": player_score,
			"ai_score": ai_score,
			"margin": player_score - ai_score,
			"peak_ai_score": _peak_ai_score,
		}
		return _last_report.duplicate(true)

	var margin := player_score - ai_score
	var criteria_ok := player_won_match and not _early_failed
	var fail_reason := _early_fail_reason if _early_failed else ""

	if not player_won_match:
		criteria_ok = false
		if fail_reason.is_empty():
			fail_reason = "LOST MATCH (%d - %d)" % [player_score, ai_score]
	elif criteria_ok:
		if _objective.max_opponent_score >= 0 and ai_score > _objective.max_opponent_score:
			criteria_ok = false
			fail_reason = "AI SCORE %d EXCEEDED CAP %d" % [ai_score, _objective.max_opponent_score]
		elif _objective.time_limit_seconds > 0.0 and _elapsed_play_seconds > _objective.time_limit_seconds:
			criteria_ok = false
			fail_reason = "TIME %.1FS EXCEEDED %.0FS LIMIT" % [_elapsed_play_seconds, _objective.time_limit_seconds]
		elif _objective.objective_type == CampaignObjectiveData.ObjectiveType.COMEBACK_VICTORY and _peak_ai_score < _objective.min_opponent_score_reached:
			criteria_ok = false
			fail_reason = "AI NEEDED %d+ PTS FOR COMEBACK (HAD %d)" % [_objective.min_opponent_score_reached, _peak_ai_score]
		elif _objective.min_margin > 0 and margin < _objective.min_margin:
			criteria_ok = false
			fail_reason = "MARGIN +%d BELOW REQUIRED +%d" % [margin, _objective.min_margin]

	var level_cleared := player_won_match and (criteria_ok or _objective.is_optional_bonus)
	var has_bonus := _objective.has_bonus_challenge()
	var bonus_completed := false
	var bonus_desc := _objective.get_bonus_description()
	if has_bonus and player_won_match:
		bonus_completed = _evaluate_bonus_dictionary(_objective.bonus_objective, player_score, ai_score)

	var reason := "OBJECTIVE COMPLETED" if criteria_ok else fail_reason
	if not criteria_ok and _objective.is_optional_bonus and player_won_match:
		reason = "MATCH WON (OPTIONAL CHALLENGE MISSED)"

	_last_report = {
		"objective_id": _objective.objective_id,
		"objective_type": _objective.objective_type,
		"display_name": _objective.display_name,
		"match_won": player_won_match,
		"objective_completed": criteria_ok,
		"level_cleared": level_cleared,
		"is_optional_bonus": _objective.is_optional_bonus,
		"has_bonus": has_bonus,
		"bonus_completed": bonus_completed,
		"bonus_description": bonus_desc,
		"reason": reason,
		"elapsed_seconds": _elapsed_play_seconds,
		"player_score": player_score,
		"ai_score": ai_score,
		"margin": margin,
		"peak_ai_score": _peak_ai_score,
	}
	return _last_report.duplicate(true)


func get_live_status(player_score: int, ai_score: int) -> Dictionary:
	if _objective == null:
		return {}

	var badge := _objective.display_name
	var tone := "normal"
	var detail := ""

	if _early_failed:
		badge = "FAILED · %s" % _early_fail_reason
		tone = "failed"
	else:
		match _objective.objective_type:
			CampaignObjectiveData.ObjectiveType.CLEAN_VICTORY:
				badge = "CAP · AI %d / %d MAX" % [ai_score, _objective.max_opponent_score]
				tone = "warning" if ai_score == _objective.max_opponent_score else "normal"
			CampaignObjectiveData.ObjectiveType.TIMED_VICTORY:
				var rem := get_remaining_seconds()
				badge = "TIMER · %.1FS LEFT" % rem
				tone = "warning" if rem <= 15.0 else "normal"
			CampaignObjectiveData.ObjectiveType.COMEBACK_VICTORY:
				if _peak_ai_score >= _objective.min_opponent_score_reached:
					badge = "COMEBACK READY · WIN!"
					tone = "ready"
				else:
					badge = "COMEBACK · AI %d / %d" % [_peak_ai_score, _objective.min_opponent_score_reached]
					tone = "warning"
			CampaignObjectiveData.ObjectiveType.PERFORMANCE_VICTORY:
				var parts: Array[String] = []
				if _objective.min_margin > 0:
					var cur_margin := player_score - ai_score
					parts.append("MARGIN %+d (NEED +%d)" % [cur_margin, _objective.min_margin])
				if _objective.time_limit_seconds > 0.0:
					parts.append("%.1FS" % get_remaining_seconds())
				if _objective.max_opponent_score >= 0:
					parts.append("AI %d/%d" % [ai_score, _objective.max_opponent_score])
				badge = " · ".join(parts) if not parts.is_empty() else _objective.display_name
				if _objective.time_limit_seconds > 0.0 and get_remaining_seconds() <= 15.0:
					tone = "warning"
			_:
				if _objective.has_bonus_challenge():
					badge = "BONUS · %s" % _objective.get_bonus_description().to_upper()
				else:
					badge = "%s · FIRST TO %d" % [_objective.display_name, _target_score]

	detail = _objective.description
	return {
		"title": _objective.display_name,
		"description": detail,
		"hud_badge": badge,
		"tone": tone,
		"remaining_seconds": get_remaining_seconds(),
		"elapsed_seconds": _elapsed_play_seconds,
		"early_failed": _early_failed,
		"peak_ai_score": _peak_ai_score,
	}


func _evaluate_bonus_dictionary(bonus: Dictionary, player_score: int, ai_score: int) -> bool:
	var margin := player_score - ai_score
	if bonus.has("min_margin") and margin < int(bonus["min_margin"]):
		return false
	if bonus.has("max_opponent_score") and ai_score > int(bonus["max_opponent_score"]):
		return false
	if bonus.has("time_limit_seconds") and _elapsed_play_seconds > float(bonus["time_limit_seconds"]):
		return false
	return true
