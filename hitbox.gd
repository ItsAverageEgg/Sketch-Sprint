extends Area2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var damage = false
	if $HitboxArea.is_connected($SpikesLayer):
		take_damage()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
