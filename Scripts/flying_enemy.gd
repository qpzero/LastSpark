extends CharacterBody2D


@onready var ray: RayCast2D = $RayCast2D
@onready var player: Player = get_node("/root/Main/Player")

@onready var dist = sqrt((player.global_position.x-position.x)**2 + (player.global_position.y-position.y)**2)
@onready var playerDist = sqrt((player.global_position.x-position.x)**2 + (player.global_position.y-position.y)**2)
@onready var floatingRadius =300

const SPEED = 500.0
const JUMP_VELOCITY = -400.0

enum States {TARGETING, FLOATING, ATTACKING, UNSTUCK}
var state : States = States.TARGETING
var randomPoint: Vector2 = Vector2.ZERO

func _physics_process(_delta: float) -> void:
	dist = sqrt((ray.target_position.x)**2 + (ray.target_position.y)**2)
	playerDist = sqrt((player.global_position.x-position.x)**2 + (player.global_position.y-position.y)**2)
	#print(dist)
	
	if state == States.TARGETING:
		ray.rotation_degrees = 0
		ray.target_position = player.global_position-position
		if dist>floatingRadius:
			velocity = ray.target_position.normalized()*SPEED
		else:
			velocity*=0.9
			if velocity <= Vector2(1,1) and velocity >= Vector2(-1,-1):
				state = States.FLOATING
		if ray.is_colliding() and ray.get_collider() != player:
			state = States.UNSTUCK
		
	if state == States.FLOATING:
		var radius = 50
		  #Vector2.ZERO because the rays target pos is relative to the enemies position, and we are moving the target pos every frame to keep it global
		  #so when the target pos is at 0, 0, then the enemy is at the target pos
		if dist <= 10 or ray.target_position == player.global_position-position or ray.is_colliding(): 
			randomPoint = Vector2(randf_range(position.x-radius, position.x+radius), randf_range(position.y-radius, position.y+radius))
		ray.target_position = randomPoint-position
		velocity = ray.target_position.normalized()*SPEED/2
		
		if playerDist>floatingRadius+radius:
			state = States.TARGETING
			
			
		if ray.is_colliding() and ray.get_collider() != player:
			state = States.UNSTUCK
	#print(state)
	
	if state == States.ATTACKING:
		if ray.is_colliding() and ray.get_collider() != player:
			state = States.UNSTUCK
			
			
	if state == States.UNSTUCK:
		
		#check cardinal directions
		#out of available directions choose based on players position relative to player
		ray.target_position = Vector2(100,0)
		var openDir: Array = []
		ray.rotation_degrees = 0
		ray.force_raycast_update()
		for i in range(4):
			ray.position.y = -24
			ray.force_raycast_update()
			var angleOpen: Array = []
			for j in range(3):
				if not(ray.is_colliding() and ray.get_collider() != player) and not openDir.has(ray.rotation_degrees):
					#openDir.append(ray.rotation_degrees)
					angleOpen.append(true)
				else:
					angleOpen.append(false)
				ray.position.y+=24
			if not angleOpen.has(false):
				openDir.append(ray.rotation_degrees)
			ray.rotation_degrees+=90
			ray.force_raycast_update()
		ray.position.y = 0
		print(openDir)
		ray.rotation_degrees = 0
		if player.global_position.x < global_position.x:
			if openDir.has(180.0):
				ray.rotation_degrees = 180.0
			elif openDir.has(270.0):
				ray.rotation_degrees = 270.0
			elif openDir.has(90.0):
				ray.rotation_degrees = 90.0
			elif openDir.has(0.0):
				ray.rotation_degrees = 0.0
			else:
				ray.rotation_degrees = 0
		else:
			if openDir.has(0.0):
				ray.rotation_degrees = 0
			elif openDir.has(270.0):
				ray.rotation_degrees = 270
			elif openDir.has(90.0):
				ray.rotation_degrees = 90
			elif openDir.has(180.0):
				ray.rotation_degrees = 180
			else:
				ray.rotation_degrees = 0
		ray.force_raycast_update()
		print(openDir.has(0.0))
		velocity = ray.target_position.rotated(ray.rotation).normalized()*SPEED
		if openDir.has(0.0) and openDir.has(90.0) and openDir.has(180.0) and openDir.has(270.0):
			state = States.TARGETING
		
	
	#if dist>300:
		#velocity = ray.target_position.normalized()*SPEED
	#else:
		#velocity = velocity*0.9
		#var radius = 30
		#var randomPoint = Vector2(randf_range(position.x-radius, position.x+radius), randf_range(position.y-radius, position.y+radius))
		#velocity = randomPoint.normalized()*SPEED
		
	move_and_slide()
