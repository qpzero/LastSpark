extends CharacterBody2D


@onready var ray: RayCast2D = $RayCast2D
@onready var player: Player = get_node("/root/Main/Player")

@onready var dist = sqrt((player.global_position.x-position.x)**2 + (player.global_position.y-position.y)**2)

const SPEED = 500.0
const JUMP_VELOCITY = -400.0


func _physics_process(delta: float) -> void:
	ray.target_position = player.global_position-position
	
	dist = sqrt((player.global_position.x-position.x)**2 + (player.global_position.y-position.y)**2)
	
	if dist>300:
		velocity = ray.target_position.normalized()*SPEED
	else:
		velocity = velocity*0.9
		var radius = 30
		var randomPoint = Vector2(randf_range(position.x-radius, position.x+radius), randf_range(position.y-radius, position.y+radius))
		velocity = randomPoint.normalized()*SPEED
		
	move_and_collide(velocity*delta)
