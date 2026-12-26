extends CharacterBody2D


@export var SPEED: int = 500
@export var JUMP_VELOCITY = -500.0
@export_range(0, 1)var DECELERATION = 0.1
@export_range(0, 1)var ACCELERATION = 0.1
var NORMAL_GRAVITY: int = 980
@export_range(1, 10)var GROUNDSLAM_MULT = 6
@export_range(1, 3)var DOWNWARD_GRAVITY_MULTIPLIER = 1.5
@export var DOWN_GRAVITY = NORMAL_GRAVITY * DOWNWARD_GRAVITY_MULTIPLIER
@export_range(0,1) var DECELERATE_ON_JUMP_RELEASE = 0.8
var NOT_HOLDING_JUMP_WHILE_TRAVELLING_UPWARDS = 1.8
var COYOTE_TIME = true
var JUMP_BUFFER = false
enum STATES {Idle, Running, Jumping, Airborne, Wallbound, Groundslamming, Attacking, Pogo}
var CAN_WALLKICK = false
var CURRENT_STATE: STATES = STATES.Idle
var damage = false
var time := 0.00
var hasStarted = false
var leftRayJustCollided := false
var rightRayJustCollided := false

#Had to scrap the attack and groundslam hitboxes :p
@onready var animated_sprite = $AnimatedSprite2D
@onready var groundslamHit = $AnimatedSprite2D/Groundslam_Pogo
@onready var attackHit = $AnimatedSprite2D/Attack

#Absurdly stupid state machine that works
func _physics_process(delta: float) -> void:
	if is_on_floor() and velocity.x == 0 and velocity.y == 0:
		if CURRENT_STATE == STATES.Groundslamming:
			$GroundslamNoise.play()
		CURRENT_STATE = STATES.Idle
		animated_sprite.play("idle")
		$FootstepsTimer.stop()
		#0
	elif is_on_floor() and !velocity.x == 0:
		if CURRENT_STATE == STATES.Groundslamming:
			$GroundslamNoise.play()
		CURRENT_STATE = STATES.Running
		animated_sprite.play("walking")
		$FootstepsTimer.start()
		hasStarted = true
		#1
	elif !is_on_floor() and ($LeftRay.is_colliding() or $RightRay.is_colliding()) and !CURRENT_STATE == STATES.Groundslamming:
		if $WallattachNoiseTimer.time_left <= 0:
			$WallsnapNoise.play()
			$WallattachNoiseTimer.start()
		CURRENT_STATE = STATES.Wallbound
		animated_sprite.play("wallbound")
		hasStarted = true
		$FootstepsTimer.stop()
		#4
	elif !is_on_floor() and Input.is_action_just_pressed("groundslam") and !CURRENT_STATE == STATES.Attacking and !CURRENT_STATE == STATES.Pogo and !Input.is_action_pressed("attack") and $Attack.time_left <= 0 and $Pogo.time_left <= 0:
		CURRENT_STATE = STATES.Groundslamming
		animated_sprite.play("groundslamming")
		hasStarted = true
		$FootstepsTimer.stop()
		#5
	elif !is_on_floor() and velocity.y < 0 and !CURRENT_STATE == STATES.Groundslamming:
		CURRENT_STATE = STATES.Jumping
		hasStarted = true
		$FootstepsTimer.stop()
		if abs(velocity.x) > 500:
			animated_sprite.play("airbornFast")
		else:
			animated_sprite.play("rising")
		#2
	elif !is_on_floor() and velocity.y > 0 and !CURRENT_STATE == STATES.Groundslamming:
		CURRENT_STATE = STATES.Airborne
		hasStarted = true
		$FootstepsTimer.stop()
		if abs(velocity.x) > 500:
			animated_sprite.play("airbornFast")
		else:
			animated_sprite.play("falling")
		#3
	# Add the gravity.
	if not is_on_floor():
		if CURRENT_STATE == STATES.Groundslamming:
			velocity.y += NORMAL_GRAVITY * delta * GROUNDSLAM_MULT
		elif velocity.y <= 0 and Input.is_action_pressed("ui_accept"):
			velocity.y += NORMAL_GRAVITY * delta
		elif velocity.y <= 0 and !Input.is_action_pressed("ui_accept"):
			velocity.y += NORMAL_GRAVITY * delta * NOT_HOLDING_JUMP_WHILE_TRAVELLING_UPWARDS
		else:
			velocity.y += DOWN_GRAVITY * delta
	#Coyote Time Management
	if is_on_floor():
		$CoyoteTime.start()
		
	if $CoyoteTime.time_left > 0:
		COYOTE_TIME = true
	else:
		COYOTE_TIME = false
		#Jump Buffer
	if Input.is_action_just_pressed("ui_accept"):
		$JumpBuffer.start()
		
	if $JumpBuffer.time_left > 0:
		JUMP_BUFFER = true
	else:
		JUMP_BUFFER = false

	# Handle jump.
	if JUMP_BUFFER and (COYOTE_TIME or ($LeftRay.is_colliding() or $RightRay.is_colliding())):
		if COYOTE_TIME:
			velocity.y = JUMP_VELOCITY
			$CoyoteTime.stop()
			$JumpBuffer.stop()
		elif CURRENT_STATE == STATES.Groundslamming:
			if $LeftRay.is_colliding():
				velocity.x = 700
				velocity.y = -abs(velocity.y)/2
				CURRENT_STATE = STATES.Jumping
			elif $RightRay.is_colliding():
				velocity.x = -700
				velocity.y = -abs(velocity.y)/2
				CURRENT_STATE = STATES.Jumping
		elif velocity.x == 0 and CURRENT_STATE == STATES.Wallbound and $WallkickCooldown.time_left == 0:
			if $LeftRay.is_colliding():
				velocity.y = JUMP_VELOCITY
				velocity.x = -700
				$WallkickCooldown.start()
				$JumpBuffer.stop()
			elif $RightRay.is_colliding():
				velocity.y = JUMP_VELOCITY
				velocity.x = 700
				$WallkickCooldown.start()
				$JumpBuffer.stop()
		elif CURRENT_STATE == STATES.Wallbound and $WallkickCooldown.time_left == 0:
			if $LeftRay.is_colliding() or $RightRay.is_colliding():
				velocity.y = JUMP_VELOCITY
				velocity.x *= -1.2
				$WallkickCooldown.start()
				$JumpBuffer.stop()

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_axis("ui_left", "ui_right")
	if CURRENT_STATE == STATES.Idle or CURRENT_STATE == STATES.Running or CURRENT_STATE == STATES.Attacking or CURRENT_STATE == STATES.Pogo:
		velocity.x = move_toward(velocity.x, direction * SPEED, SPEED * ACCELERATION)
	elif CURRENT_STATE == STATES.Jumping or CURRENT_STATE == STATES.Airborne or CURRENT_STATE == STATES.Wallbound:
		velocity.x = move_toward(velocity.x, direction * SPEED * 1.1, SPEED * ACCELERATION / 2)
	elif CURRENT_STATE == STATES.Groundslamming:
		velocity.x = move_toward(velocity.x, direction * SPEED * 0.5, SPEED * ACCELERATION / 4)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED * DECELERATION)
	print(CURRENT_STATE)
	animated_sprite.flip_h = velocity.x < 0
	if velocity.x < 0:
		$AnimatedSprite2D/Attack.position.x = -15.333
	else:
		$AnimatedSprite2D/Attack.position.x = 5.333
	
	if hasStarted == true:
		time += delta
		print(time)
	
	if position.y < -1000:
		get_tree().change_scene_to_file("res://control.tscn")
	
	if $FootstepsTimer.time_left <= 0:
		#Figure this out tommorow
		$FootstepNoise.play(0)
		$FootstepsTimer.start()
		
	move_and_slide()
