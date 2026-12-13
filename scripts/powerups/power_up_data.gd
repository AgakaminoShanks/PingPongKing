class_name PowerUpData
extends Resource
## Data-driven configuration and metadata definition for a single Pong power-up.
## Decouples power-up tuning, stacking rules, and visual presentation from runtime logic.

enum PowerUpType {
	PADDLE_EXPANSION = 0,
	PADDLE_REDUCTION = 1,
	PADDLE_BOOST = 2,
	SPEED_BOOST = 3,
	SLOW_BALL = 4,
	ENERGY_SHIELD = 5,
	ENERGY_BALL = 6,
}

enum TargetScope {
	COLLECTOR_PADDLE = 0,
	OPPONENT_PADDLE = 1,
	BALL = 2,
	ARENA_DEFENSE = 3,
}

enum StackPolicy {
	REFRESH_DURATION = 0,
	REPLACE_OPPOSING = 1,
	UNIQUE_PER_TARGET = 2,
}

@export var power_up_id: String = ""
@export var power_up_type: PowerUpType = PowerUpType.PADDLE_EXPANSION
@export var display_name: String = "PADDLE EXPANSION"
@export var short_badge: String = "WIDE+"
@export var description: String = "Temporarily increases paddle height."
@export var icon_symbol: String = "+"
@export var target_scope: TargetScope = TargetScope.COLLECTOR_PADDLE
@export var duration_seconds: float = 7.0
@export var multiplier: float = 1.4
@export var special_modifier: Dictionary = {}
@export var opposing_ids: Array[String] = []
@export var stack_policy: StackPolicy = StackPolicy.REFRESH_DURATION
@export var spawn_weight: float = 1.0
@export var primary_color: Color = Color(0.219608, 0.741176, 0.972549, 1)
@export var accent_color: Color = Color(0.85, 0.97, 1.0, 1)


func is_paddle_modifier() -> bool:
	return power_up_type in [
		PowerUpType.PADDLE_EXPANSION,
		PowerUpType.PADDLE_REDUCTION,
		PowerUpType.PADDLE_BOOST,
	]


func is_ball_modifier() -> bool:
	return power_up_type in [
		PowerUpType.SPEED_BOOST,
		PowerUpType.SLOW_BALL,
		PowerUpType.ENERGY_BALL,
	]


func resolves_target_side(collector_side: int) -> int:
	match target_scope:
		TargetScope.COLLECTOR_PADDLE, TargetScope.ARENA_DEFENSE:
			return -1 if collector_side < 0 else 1
		TargetScope.OPPONENT_PADDLE:
			return 1 if collector_side < 0 else -1
		_:
			return 0


func to_dict() -> Dictionary:
	return {
		"power_up_id": power_up_id,
		"power_up_type": power_up_type,
		"display_name": display_name,
		"short_badge": short_badge,
		"description": description,
		"icon_symbol": icon_symbol,
		"target_scope": target_scope,
		"duration_seconds": duration_seconds,
		"multiplier": multiplier,
		"special_modifier": special_modifier.duplicate(true),
		"opposing_ids": opposing_ids.duplicate(),
		"stack_policy": stack_policy,
		"spawn_weight": spawn_weight,
		"primary_color": primary_color,
		"accent_color": accent_color,
	}


static func from_dict(raw: Dictionary) -> PowerUpData:
	var item := PowerUpData.new()
	item.power_up_id = str(raw.get("power_up_id", ""))
	item.power_up_type = int(raw.get("power_up_type", PowerUpType.PADDLE_EXPANSION)) as PowerUpType
	item.display_name = str(raw.get("display_name", "POWER-UP"))
	item.short_badge = str(raw.get("short_badge", "PWR"))
	item.description = str(raw.get("description", ""))
	item.icon_symbol = str(raw.get("icon_symbol", "*"))
	item.target_scope = int(raw.get("target_scope", TargetScope.COLLECTOR_PADDLE)) as TargetScope
	item.duration_seconds = clampf(float(raw.get("duration_seconds", 6.0)), 0.5, 30.0)
	item.multiplier = clampf(float(raw.get("multiplier", 1.0)), 0.4, 2.5)
	item.spawn_weight = maxf(float(raw.get("spawn_weight", 1.0)), 0.0)
	item.stack_policy = int(raw.get("stack_policy", StackPolicy.REFRESH_DURATION)) as StackPolicy

	var spec_variant: Variant = raw.get("special_modifier", {})
	if spec_variant is Dictionary:
		item.special_modifier = (spec_variant as Dictionary).duplicate(true)

	var opp_variant: Variant = raw.get("opposing_ids", [])
	var opp_arr: Array[String] = []
	if opp_variant is Array:
		for o in (opp_variant as Array):
			opp_arr.append(str(o))
	item.opposing_ids = opp_arr

	if raw.get("primary_color", null) is Color:
		item.primary_color = raw["primary_color"] as Color
	if raw.get("accent_color", null) is Color:
		item.accent_color = raw["accent_color"] as Color
	return item
