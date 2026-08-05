class_name Player
extends CharacterBody2D

#Node refs
@onready var dash_timer = $DashTimer
@onready var attack_hitbox = $attackHitbox
@onready var attack_timer = $attackHitbox/attackTimer
@onready var sprite = $AnimatedSprite2D
@onready var damage_cooldown = $damageHitbox/damageCooldown
@onready var damage_hitbox = $damageHitbox/CollisionShape2D
@onready var attack_animations =$attackHitbox/AttackAnimations
@onready var glow = $glow
@onready var kusarigamaRay = $kusarigama
@onready var grab_timer = $kusarigama/grabTimer
@onready var grab_cooldown: Timer = $kusarigama/grabCooldown
@onready var hit_cooldown: Timer = $HitCooldown


#ability/upgrade variables 
var is_dashing = false
var Dashes = 2
var stopDash = false
var HasWallJump = true
var canDoubleJump = false
var HasDoubleJump = true
var is_clinging : bool = false
var canCling = true
var HasKusarigama = true
var is_grabbing = false
var kgrabbed = false
var canGrab = true
var grappleCollision
var minDist
var weapon = "sword"
var canAttack = true

#general
const SPEED = 700.0
const JUMP_VELOCITY = -900.0
var gravMod = 1
var facing : float = 1
var lastRespawnPoint = Vector2(1149, 1241)
@export var HPMax : int = 10
@export var HP : int = HPMax
@export var MPMax = 100.0
@export var MP = 0

signal freezeFrameOver

func _ready() -> void:
	Engine.time_scale = 1.0
	kusarigamaRay.enabled = false

func _physics_process(delta: float) -> void:
	handle_animation()
	
	#mana cap
	if MP > MPMax:
		MP = MPMax
	
	#variable jump height 
	if velocity.y<0:
		gravMod = 0.9
		gravMod = 0.8
	else:
		gravMod = move_toward(gravMod, 1.5, 0.1)
	if Input.is_action_just_released("Jump") and velocity.y < 0:
		velocity.y = move_toward(velocity.y, 0, SPEED)
	
	if velocity.y > 1700:
		velocity.y = 1700 #Adds maximum velocity
	
	#Dash
	if Input.is_action_just_pressed("Dash") and not is_dashing:
		if not Dashes == 0:
			velocity = Vector2.ZERO
			dash_timer.start()
			dash(Input.get_axis("Left", "Right"), Input.get_axis("Up", "Down"))
		
	if dash_timer.time_left > 0:
		is_dashing = true
	else: 
		is_dashing = false
	
	if is_on_floor() or is_clinging:
		Dashes = 2
	
	if stopDash: #slows the player to a halt after dashing
		if velocity != Vector2.ZERO:
			velocity.x = move_toward(velocity.x, 0, SPEED/3)
			if velocity.y < 0:
				velocity.y = move_toward(velocity.y, 0, SPEED/3)
			else:
				velocity.y = move_toward(velocity.y, 0, SPEED/3)
		else:
			stopDash = false

	
	#attacks
	handle_attack()
	
	#if the player is dashing dont add gravity or let them jump
	if not is_dashing and not stopDash:
		
		
		
		# Handle jump.
		if is_on_floor():
			jump()

		# Get the input direction and handle the movement/deceleration.
		if not is_grabbing:
			var direction = Input.get_axis("Left", "Right")
			if direction:
				velocity.x = move_toward(velocity.x, direction * SPEED, SPEED/8)
				if (direction < 0):
					facing = -1 # left
				else:
					facing = 1 # right
			else:
				velocity.x = move_toward(velocity.x, 0, SPEED*0.2)
		
		# Wall Jump
		if HasWallJump:
			
			if is_on_wall():
				var normal = get_wall_normal()
				var dir
				
				if normal.x == 1 :
					dir = "Left"
				if normal.x == -1:
					dir = "Right"
				if dir != null:
					if Input.is_action_pressed(dir) and canCling:
						is_clinging = true
					
				if is_on_floor():
					is_clinging = false
					if Input.is_action_just_pressed("Jump"):
						canCling = false
				
				if is_clinging:
					velocity.y = 200
					gravMod = 0
					if Input.is_action_just_pressed("Jump"):
						velocity.y = JUMP_VELOCITY
						velocity.x = -700 * facing
				if dir != null:
					if Input.is_action_just_pressed(dir):
						velocity.y = 0
				
				
			else:
				is_clinging = false
			
			if is_on_floor() and not Input.is_action_pressed("Jump"):
				canCling = true
				
		# Double Jump
		if HasDoubleJump:
			if is_on_floor() or is_clinging:
				canDoubleJump = true
			if canDoubleJump and (not (is_on_floor() or is_clinging)) and Input.is_action_just_pressed("Jump"):
				jump()
				canDoubleJump = false
		
		# Add the gravity.
		if not is_on_floor():
			velocity += get_gravity() * gravMod * delta
		
		kusarigama()
	#death; die if dead
	death()
	
	move_and_slide()

func dash(dirX, dirY) -> void:
	var dashSpeed = 3
	Dashes = Dashes - 1
	is_dashing = true
	#if dirX:
		#velocity.x = dirX*SPEED*dashSpeed
	#if dirY:
		#velocity.y = dirY*SPEED*dashSpeed/1.4
	velocity = Vector2(dirX, dirY).normalized()*SPEED*dashSpeed
	is_dashing = false;

func jump() -> void:
	if Input.is_action_pressed("Jump"):
			velocity.y = JUMP_VELOCITY
			

func handle_attack() -> void:
	#attack direction
	if attack_timer.time_left<=0:
		attack_hitbox.scale.x = facing
		if Input.is_action_pressed("Up"):
			attack_hitbox.rotation_degrees = -90/facing
		elif Input.is_action_pressed("Down") and not is_on_floor():
			attack_hitbox.rotation_degrees = 90/facing
		else:
			attack_hitbox.rotation_degrees = 0
	
	if weapon == "sword":
		attack_timer.wait_time = 0.15
	
	#temp
	attack_animations.visible = false
	
	$attackHitbox/CollisionPolygon2D.disabled = true
	
	if Input.is_action_just_pressed("Attack") and canAttack:
		$attackHitbox/CollisionPolygon2D.disabled = false
		attack_timer.start()
		attack_animations.play("sword")
		attack_animations.visible = true
		hit_cooldown.start()
		canAttack = false
	
	if attack_timer.time_left > 0:
		attack_animations.visible = true
		$attackHitbox/CollisionPolygon2D.disabled = false
	
#attack hits something :O
func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if not body is Player:
		if body.is_in_group("mana"):
			MP+= 10
		if attack_hitbox.rotation_degrees*facing == 90:
			if body.is_in_group("pogoable"):
				velocity.y = -600
				Dashes = 2
				canDoubleJump = true
			attack_animations.play("hit")
		elif attack_hitbox.rotation_degrees*facing == -90:
			attack_animations.play("hit")
		else:
			attack_animations.play("hit")
			velocity.x = move_toward(velocity.x, -800*facing, SPEED*2) 
		
		
func handle_animation() -> void: 
	if facing == -1:
		sprite.flip_h = true
		
	else:
		sprite.flip_h = false
		
	
	if is_dashing:
		sprite.play("dash")
	else:
		if is_clinging:
			if sprite.animation != "clinging":
				sprite.play("clingStart")
				await sprite.animation_finished
				sprite.play("clinging")
			else:
				sprite.play("clinging")
		else:
			if sprite.animation == "dash":
				await sprite.animation_finished
			if is_on_floor():
				if Input.is_action_pressed("Left") or Input.is_action_pressed("Right"):
					sprite.play("walk")
				else:
					sprite.play("idle")
			else:
				if velocity.y < 0:
					if sprite.animation != "ascending":
						sprite.play("jump")
						await sprite.animation_finished
						sprite.play("ascending")
					else:
						sprite.play("ascending")
				else:
					if sprite.animation != "falling":
						sprite.play("ascend to fall")
						await sprite.animation_finished
						sprite.play("falling")
					else:
						sprite.play("falling")
				
	#glow scale with mana
	#glow scale = minimum + (MP/MPMax)*(maximum-minimum)
	var rand = randf_range(-0.25, 0.25)
	glow.scale.x = 2.0 +(MP/MPMax)*(9.0-2.0) + rand
	glow.scale.y = 2.0 +(MP/MPMax)*(9.0-2.0) + rand
	
func death() -> void:
	if HP <= 0:
		Engine.time_scale = 0.1
		await get_tree().create_timer(1.0, true, false, true).timeout
		Engine.time_scale = 1.0
		HP = HPMax
		MP = 0
		velocity = Vector2.ZERO
		position = lastRespawnPoint

func kusarigama() -> void:
	#rotate kusarigama
	
	if not (is_grabbing or kgrabbed):
		if Input.is_action_pressed("Right") and Input.is_action_pressed("Up"):
			kusarigamaRay.rotation_degrees = -45
			minDist = 60
		elif Input.is_action_pressed("Left") and  Input.is_action_pressed("Up"):
			kusarigamaRay.rotation_degrees = -135
			minDist = 60
		elif Input.is_action_pressed("Right") and Input.is_action_pressed("Down"):
			kusarigamaRay.rotation_degrees = 45
			minDist = 40
		elif Input.is_action_pressed("Left") and Input.is_action_pressed("Down"):
			kusarigamaRay.rotation_degrees = 135
			minDist = 40
		elif Input.is_action_pressed("Right"):
			kusarigamaRay.rotation_degrees = 0
			minDist = 20
		elif Input.is_action_pressed("Left"):
			kusarigamaRay.rotation_degrees = 180
			minDist = 20
		elif Input.is_action_pressed("Up"):
			kusarigamaRay.rotation_degrees = -90
			minDist = 60
		elif Input.is_action_pressed("Down"):
			kusarigamaRay.rotation_degrees = 90
			minDist = 30
		elif facing == -1 :
			kusarigamaRay.rotation_degrees = 180
			minDist = 20
		else:
			kusarigamaRay.rotation_degrees = 0
			minDist = 20
	
	#make sure you actually unlocked it before letting you use
	if HasKusarigama:
		$kusarigama/delete.visible = kusarigamaRay.enabled #delete this line once animation added
		#start launching kusarigama
		
		if Input.is_action_just_pressed("kusarigama") and canGrab and not is_grabbing and MP >= 20:
			kusarigamaRay.enabled = true
			MP -= 20
			kusarigamaRay.scale.x = 0.05
			grab_timer.start()
			is_grabbing = true
		
		
		#make the length of the collision of the grab extend by 0.2 every frame until full size
		if is_grabbing == true:
			velocity = Vector2.ZERO
			if grab_timer.time_left > 0:
				kusarigamaRay.scale.x +=0.2
			if kusarigamaRay.scale.x >= 1:
				kusarigamaRay.scale.x = 1
				
		#handle collision and pulling in player
		
		if kusarigamaRay.is_colliding() and not kgrabbed:
			grappleCollision = kusarigamaRay.get_collision_point()
			grab_timer.paused = true
			kgrabbed = true
		if kgrabbed:
			if grappleCollision is Vector2:
				var distance = sqrt((grappleCollision.x-position.x)**2 +(grappleCollision.y - position.y)**2)
				kusarigamaRay.scale.x = distance/500
				if distance < minDist:
					is_clinging = true
					kusarigamaRay.enabled = false
					grab_timer.paused = false
					kgrabbed = false
				else:
					#position.x = move_toward(position.x, collision.global_position.x, 100)
					
					if kusarigamaRay.rotation_degrees == 0:
						velocity.x = 3000
					elif kusarigamaRay.rotation_degrees == 180:
						velocity.x = -3000
					elif kusarigamaRay.rotation_degrees == -90:
						velocity.y = -3000
					elif kusarigamaRay.rotation_degrees == 90:
						velocity.y = 3000
					elif kusarigamaRay.rotation_degrees == -45:
						velocity.x = 1
						velocity.y = -1
						velocity = velocity.normalized()*3000
					elif kusarigamaRay.rotation_degrees == -135:
						velocity.x = -1
						velocity.y = -1
						velocity = velocity.normalized()*3000
					elif kusarigamaRay.rotation_degrees == 45:
						velocity.x = 1
						velocity.y = 1
						velocity = velocity.normalized()*3000
					elif kusarigamaRay.rotation_degrees == 135:
						velocity.x = -1
						velocity.y = 1
						velocity = velocity.normalized()*3000
						
					
					
			else:
				kusarigamaRay.enabled = false
				grab_timer.paused = false
				kgrabbed = false
			
		
	
func _on_dash_timer_timeout() -> void:
	stopDash = true #go to the "if stopDash:" line in physics process

func _on_death_zone_body_entered(body: Node2D) -> void:
	
	var player := body as Player
	if player:
		position = Vector2(1120,432)


func _on_damage_hitbox_body_entered(body: Node2D) -> void:
	if not body is Player:
		if body.is_in_group("damage"):
			if damage_cooldown.time_left<=0:
				HP-=1
				damage_cooldown.start()
			if body.global_position.y>=position.y+damage_hitbox.shape.size.y/2:
				velocity.y = move_toward(velocity.y, -500, SPEED*2)
			else:
				velocity.x = move_toward(velocity.x, -900*facing, SPEED*2)
			freezeFrame(0.1, 0.1) 
			 


func freezeFrame(timescale: float, duration: float) -> void:
	Engine.time_scale = timescale
	await get_tree().create_timer(duration,true, false, true).timeout
	Engine.time_scale= 1.0
	freezeFrameOver.emit()


func _on_grab_cooldown_timeout() -> void:
	canGrab = true

#when grabtimer ends, turn off kusarigamas collision and is_grabbing and start cooldown timer
func _on_grab_timer_timeout() -> void:
	is_grabbing = false
	kusarigamaRay.enabled = false
	grab_cooldown.start()
	canGrab = false


func _on_hit_cooldown_timeout() -> void:
	canAttack = true
