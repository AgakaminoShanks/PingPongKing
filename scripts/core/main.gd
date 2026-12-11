extends Node
## Main application entry point for PingPongKing.
## Coordinates top-level scene lifecycle without embedding gameplay logic.


func _ready() -> void:
	print("PingPongKing Stage 1 booted. Active input provider: %s" % InputManager.get_active_provider_name())
