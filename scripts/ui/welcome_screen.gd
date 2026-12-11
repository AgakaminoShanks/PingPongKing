extends Control
## Temporary Stage 1 welcome screen communicating PingPongKing's identity
## and verifying responsive layout plus decoupled mobile touch input.

@onready var _input_status_label: Label = %InputStatusLabel
@onready var _provider_label: Label = %ProviderLabel


func _ready() -> void:
	_update_provider_label(InputManager.get_active_provider_name())
	InputManager.pointer_down.connect(_on_pointer_down)
	InputManager.pointer_drag.connect(_on_pointer_drag)
	InputManager.pointer_up.connect(_on_pointer_up)
	InputManager.provider_changed.connect(_update_provider_label)


func _exit_tree() -> void:
	if InputManager.pointer_down.is_connected(_on_pointer_down):
		InputManager.pointer_down.disconnect(_on_pointer_down)
	if InputManager.pointer_drag.is_connected(_on_pointer_drag):
		InputManager.pointer_drag.disconnect(_on_pointer_drag)
	if InputManager.pointer_up.is_connected(_on_pointer_up):
		InputManager.pointer_up.disconnect(_on_pointer_up)
	if InputManager.provider_changed.is_connected(_update_provider_label):
		InputManager.provider_changed.disconnect(_update_provider_label)


func _update_provider_label(provider_name: String) -> void:
	if _provider_label != null:
		_provider_label.text = "Input Layer: %s" % provider_name


func _on_pointer_down(_screen_pos: Vector2, normalized_pos: Vector2) -> void:
	if _input_status_label != null:
		_input_status_label.text = "Touch Down (%.2f, %.2f)" % [normalized_pos.x, normalized_pos.y]


func _on_pointer_drag(_screen_pos: Vector2, normalized_pos: Vector2, _delta: Vector2) -> void:
	if _input_status_label != null:
		_input_status_label.text = "Touch Drag (%.2f, %.2f)" % [normalized_pos.x, normalized_pos.y]


func _on_pointer_up(_screen_pos: Vector2, normalized_pos: Vector2) -> void:
	if _input_status_label != null:
		_input_status_label.text = "Touch Released (%.2f, %.2f)" % [normalized_pos.x, normalized_pos.y]
