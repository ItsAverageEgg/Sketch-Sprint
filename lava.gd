extends CharacterBody2D


var lavaSpeed = 50


func _physics_process(delta: float) -> void:
		velocity.x = lavaSpeed

		move_and_slide()
