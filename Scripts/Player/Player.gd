extends CharacterBody3D

# ============ СИГНАЛЫ ============

signal health_changed(current: int, max_health: int)

# ============ НАСТРОЙКИ ДВИЖЕНИЯ ============

@export var move_speed: float = 5.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.003

# ============ НАСТРОЙКИ ЗДОРОВЬЯ ============

@export var max_health: int = 6
var current_health: int
var invulnerability_time: float = 0.0

# ============ ССЫЛКИ НА УЗЛЫ ============

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var muzzle: Node3D = $Muzzle

# ============ ГРАВИТАЦИЯ ============

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

# ============ ПРЕДЗАГРУЗКА СНАРЯДА ============

const PROJECTILE_SCENE = preload("res://Projectiles/Projectile.tscn")

# ============ НАСТРОЙКИ СТРЕЛЬБЫ ============

@export var fire_rate: float = 0.3
var can_shoot: bool = true

# ============ ГОТОВНОСТЬ ============

func _ready() -> void:
	add_to_group("player") 
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	current_health = max_health
	health_changed.emit(current_health, max_health)
	add_to_group("player")
	
	# Применяем сохранённые характеристики (если есть)
	fire_rate = GameState.player_fire_rate
	
	# Безопасное запекание навигации
	await get_tree().process_frame
	var nav = get_tree().current_scene.get_node_or_null("NavRegion")
	if nav and nav is NavigationRegion3D:
		if nav.navigation_mesh == null:
			nav.bake_navigation_mesh()
			print("✅ Навигация запечена")
		else:
			print("✅ Навигация уже была запечена")
	
	# --- СПАВН У ДВЕРИ ---
	await get_tree().process_frame
	await get_tree().process_frame # Ждём два кадра, чтобы двери точно прогрузились
	
	if DungeonGenerator.entry_direction != "":
		var doors = get_tree().get_nodes_in_group("doors")
		for door in doors:
			if door.direction == DungeonGenerator.entry_direction:
				# Ставим игрока НЕ В ДВЕРИ, а отступаем на 1.5 метра внутрь комнаты
				var offset = Vector3.ZERO
				match door.direction:
					"North": offset = Vector3(0, 0, 1.5) # Отходим на юг
					"South": offset = Vector3(0, 0, -1.5) # Отходим на север
					"West": offset = Vector3(1.5, 0, 0) # Отходим на восток
					"East": offset = Vector3(-1.5, 0, 0) # Отходим на запад
				
				global_position = door.global_position + Vector3(0, 1.0, 0) + offset
				print("🚪 Игрок появился у двери: ", door.direction)
				break
		DungeonGenerator.entry_direction = ""
# ============ ВВОД ============

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))

	if event.is_action_pressed("pause"):
		if not get_tree().paused:
			var pause_menu = preload("res://Scenes/UI/PauseMenu.tscn").instantiate()
			get_tree().root.add_child(pause_menu)

# ============ ФИЗИКА ============

func _physics_process(delta: float) -> void:
	if invulnerability_time > 0.0:
		invulnerability_time -= delta

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir: Vector2 = Input.get_vector(
		"move_left", "move_right",
		"move_forward", "move_back"
	)
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)

	if Input.is_action_pressed("shoot") and can_shoot:
		shoot()

	move_and_slide()

# ============ СТРЕЛЬБА ============

func shoot() -> void:
	can_shoot = false
	
	var projectile = PROJECTILE_SCENE.instantiate()
	get_tree().root.add_child(projectile)
	projectile.global_position = muzzle.global_position
	
	var shoot_direction = -camera.global_transform.basis.z
	projectile.direction = shoot_direction.normalized()
	
	await get_tree().create_timer(fire_rate).timeout
	can_shoot = true

# ============ УРОН И СМЕРТЬ ============

func take_damage(amount: int) -> void:
	if invulnerability_time > 0.0:
		return
	
	current_health = max(0, current_health - amount)
	health_changed.emit(current_health, max_health)
	
	invulnerability_time = 1.0
	
	if current_health <= 0:
		die()

func die() -> void:
	GameState.delete_save()
	
	var game_over_scene = preload("res://Scenes/UI/GameOverScreen.tscn")
	var game_over = game_over_scene.instantiate()
	get_tree().root.add_child(game_over)
	
	set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
