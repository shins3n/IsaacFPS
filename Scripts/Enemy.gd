extends CharacterBody3D

@export var speed: float = 3.5
@export var damage: float = 1.0
@export var max_health: int = 3

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D

var player: Node3D = null
var current_health: int
var attack_cooldown: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	current_health = max_health
	add_to_group("enemies")  # на всякий случай
	
	# Ждём один кадр, чтобы всё успело загрузиться
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	
	if player == null:
		print("ВНИМАНИЕ: Игрок не найден! Проверь, что у игрока есть add_to_group(\"player\")")
	
	# Настройки NavigationAgent
	nav_agent.path_desired_distance = 0.5
	nav_agent.target_desired_distance = 1.2
	nav_agent.avoidance_enabled = true

func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	
	# Гравитация
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	attack_cooldown = max(0.0, attack_cooldown - delta)
	
	# Обновляем цель каждые ~0.3 секунды
	if Engine.get_physics_frames() % 18 == 0:
		nav_agent.target_position = player.global_position
	
	# Движение
	if not nav_agent.is_navigation_finished():
		var next_pos = nav_agent.get_next_path_position()
		var direction = global_position.direction_to(next_pos)
		direction.y = 0   # не летим вверх/вниз
		
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
	
	move_and_slide()
	
	# Атака при приближении
	var dist = global_position.distance_to(player.global_position)
	if dist < 1.8 and attack_cooldown <= 0.0:
		attack_cooldown = 1.2
		if player.has_method("take_damage"):
			player.take_damage(damage)

func take_damage(amount: int) -> void:
	current_health -= amount
	print("Враг получил урон! Осталось HP: ", current_health)
	if current_health <= 0:
		queue_free()
