extends Sprite2D
var rising := false
func _ready() -> void:
	pass
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if $"../PlayerDude":
		global_position.x = $"../PlayerDude".global_position.x
	if $"../PlayerDude".global_position.x > 200 or rising == true:
		#position.y -= 5
		rising = true
		
