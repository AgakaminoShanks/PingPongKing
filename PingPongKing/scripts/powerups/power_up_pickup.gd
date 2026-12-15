class_name PowerUpPickup
extends Area2D
## Collectible arena pickup for PingPongKing power-ups.
## Uses Area2D collision plus deterministic overlap detection and lightweight
## procedural canvas drawing with reduced-effects compatibility.

signal collected(pickup: PowerUpPickup, collector_side: int)

const PICKUP_RADIUS: float = 13.0
const COLLECT_BURST_DURATION: float = 0.24

var _data: PowerUpData
var _reduced_effects: bool = false
var _anim_phase: float = 0.0
var _is_collecting: bool = false
var _collect_anim_timer: float = 0.0
var _collision_shape: CollisionShape2D


func _init() -> void:
	monitoring = true
	monitorable = false
	_collision_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = PICKUP_RADIUS
	_collision_shape.shape = circle
	add_child(_collision_shape)


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	queue_redraw()


func _exit_tree() -> void:
	if body_entered.is_connected(_on_body_entered):
		body_entered.disconnect(_on_body_entered)


func configure(data: PowerUpData, spawn_pos: Vector2, reduced_effects: bool = false) -> void:
	_data = data
	global_position = spawn_pos
	_reduced_effects = reduced_effects
	_is_collecting = false
	_collect_anim_timer = 0.0
	_anim_phase = 0.0
	monitoring = true
	queue_redraw()


func get_data() -> PowerUpData:
	return _data


func is_collecting() -> bool:
	return _is_collecting


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	queue_redraw()


func step_visual(delta: float) -> bool:
	if _is_collecting:
		_collect_anim_timer += delta
		queue_redraw()
		return _collect_anim_timer >= COLLECT_BURST_DURATION
	if not _reduced_effects:
		_anim_phase += delta * 3.4
		queue_redraw()
	return false


func check_ball_overlap(ball_position: Vector2, ball_radius: float) -> bool:
	if _is_collecting:
		return false
	var combined_r := PICKUP_RADIUS + maxf(ball_radius, 1.0)
	return global_position.distance_squared_to(ball_position) <= combined_r * combined_r


func trigger_collect(collector_side: int) -> void:
	if _is_collecting:
		return
	_is_collecting = true
	monitoring = false
	_collect_anim_timer = 0.0 if not _reduced_effects else COLLECT_BURST_DURATION
	collected.emit(self, collector_side)
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _is_collecting:
		return
	if body is Ball:
		var b := body as Ball
		var side := -1 if b.get_direction().x >= 0.0 else 1
		trigger_collect(side)


func _draw() -> void:
	if _data == null:
		return

	var base_col := _data.primary_color
	var accent_col := _data.accent_color

	if _is_collecting:
		var t := clampf(_collect_anim_timer / COLLECT_BURST_DURATION, 0.0, 1.0)
		var ring_r := PICKUP_RADIUS + t * 14.0
		var fade := 1.0 - t
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 16, Color(accent_col.r, accent_col.g, accent_col.b, fade), 2.0)
		return

	var pulse := 0.0 if _reduced_effects else sin(_anim_phase) * 1.4
	var r := PICKUP_RADIUS + pulse * 0.35

	# Outer glow ring (suppressed in reduced-effects mode)
	if not _reduced_effects:
		draw_circle(Vector2.ZERO, r + 3.0, Color(base_col.r, base_col.g, base_col.b, 0.22))

	# Crisp octagon-like pixel arcade badge
	draw_circle(Vector2.ZERO, r, Color(0.055, 0.075, 0.145, 0.92))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 16, base_col, 2.0)
	draw_arc(Vector2.ZERO, r - 3.0, 0.0, TAU, 16, Color(accent_col.r, accent_col.g, accent_col.b, 0.65), 1.0)

	_draw_type_glyph(accent_col)


func _draw_type_glyph(glyph_col: Color) -> void:
	match _data.power_up_type:
		PowerUpData.PowerUpType.PADDLE_EXPANSION:
			# Vertical expansion arrows + bar
			draw_rect(Rect2(-2.0, -7.0, 4.0, 14.0), glyph_col)
			draw_line(Vector2(-5.0, -4.0), Vector2(0.0, -8.0), glyph_col, 1.5)
			draw_line(Vector2(5.0, -4.0), Vector2(0.0, -8.0), glyph_col, 1.5)
			draw_line(Vector2(-5.0, 4.0), Vector2(0.0, 8.0), glyph_col, 1.5)
			draw_line(Vector2(5.0, 4.0), Vector2(0.0, 8.0), glyph_col, 1.5)
		PowerUpData.PowerUpType.PADDLE_REDUCTION:
			# Inward squeeze arrows
			draw_rect(Rect2(-1.5, -4.0, 3.0, 8.0), glyph_col)
			draw_line(Vector2(-6.0, -7.0), Vector2(0.0, -4.0), glyph_col, 1.5)
			draw_line(Vector2(6.0, -7.0), Vector2(0.0, -4.0), glyph_col, 1.5)
			draw_line(Vector2(-6.0, 7.0), Vector2(0.0, 4.0), glyph_col, 1.5)
			draw_line(Vector2(6.0, 7.0), Vector2(0.0, 4.0), glyph_col, 1.5)
		PowerUpData.PowerUpType.PADDLE_BOOST:
			# Double vertical speed chevrons
			draw_line(Vector2(-4.0, -1.0), Vector2(0.0, -6.0), glyph_col, 1.8)
			draw_line(Vector2(4.0, -1.0), Vector2(0.0, -6.0), glyph_col, 1.8)
			draw_line(Vector2(-4.0, 5.0), Vector2(0.0, 0.0), glyph_col, 1.8)
			draw_line(Vector2(4.0, 5.0), Vector2(0.0, 0.0), glyph_col, 1.8)
		PowerUpData.PowerUpType.SPEED_BOOST:
			# Double horizontal speed chevrons
			draw_line(Vector2(-5.0, -5.0), Vector2(-1.0, 0.0), glyph_col, 1.8)
			draw_line(Vector2(-5.0, 5.0), Vector2(-1.0, 0.0), glyph_col, 1.8)
			draw_line(Vector2(1.0, -5.0), Vector2(5.0, 0.0), glyph_col, 1.8)
			draw_line(Vector2(1.0, 5.0), Vector2(5.0, 0.0), glyph_col, 1.8)
		PowerUpData.PowerUpType.SLOW_BALL:
			# Tilde/hourglass wave lines
			draw_line(Vector2(-6.0, -3.0), Vector2(6.0, -3.0), glyph_col, 1.6)
			draw_line(Vector2(-6.0, 3.0), Vector2(6.0, 3.0), glyph_col, 1.6)
			draw_circle(Vector2.ZERO, 2.5, glyph_col)
		PowerUpData.PowerUpType.ENERGY_SHIELD:
			# Defensive shield bracket
			draw_rect(Rect2(-5.0, -6.0, 10.0, 12.0), Color(glyph_col.r, glyph_col.g, glyph_col.b, 0.25))
			draw_rect(Rect2(-5.0, -6.0, 10.0, 12.0), glyph_col, false, 1.8)
		PowerUpData.PowerUpType.ENERGY_BALL:
			# Charged energy orb + cross flare
			draw_circle(Vector2.ZERO, 4.0, glyph_col)
			draw_line(Vector2(-7.0, 0.0), Vector2(7.0, 0.0), glyph_col, 1.4)
			draw_line(Vector2(0.0, -7.0), Vector2(0.0, 7.0), glyph_col, 1.4)
