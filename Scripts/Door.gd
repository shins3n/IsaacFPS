extends Area3D

@export_enum("North", "South", "West", "East") var direction: String = "North"

var is_transitioning: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("doors")
	
	# Проверяем, есть ли комната за этой дверью
	var offset = get_offset()
	var target_coord = DungeonGenerator.current_coord + offset
	
	# Если комнаты нет — прячем дверь
	if not DungeonGenerator.is_room_at(target_coord):
		visible = false
		monitoring = false
		$CollisionShape3D.disabled = true
	else:
		# Блокируем дверь на полсекунды при загрузке комнаты,
		# чтобы игрок не зашел в нее случайно при спавне
		monitoring = false
		await get_tree().create_timer(0.5).timeout
		monitoring = true

func get_offset() -> Vector2i:
	match direction:
		"North": return Vector2i(0, -1)
		"South": return Vector2i(0, 1)
		"West": return Vector2i(-1, 0)
		"East": return Vector2i(1, 0)
	return Vector2i.ZERO

func _on_body_entered(body: Node3D) -> void:
	# Реагируем только на игрока (у него есть метод take_damage)
	if not body.has_method("take_damage"):
		return
		
	# Защита от двойного срабатывания
	if is_transitioning:
		return
	
	var offset = get_offset()
	var new_coord = DungeonGenerator.current_coord + offset
	if not DungeonGenerator.is_room_at(new_coord):
		return
	
	is_transitioning = true
	DungeonGenerator.current_coord = new_coord
	GameState.save_game()
	
	match direction:
		"North": DungeonGenerator.entry_direction = "South"
		"South": DungeonGenerator.entry_direction = "North"
		"West": DungeonGenerator.entry_direction = "East"
		"East": DungeonGenerator.entry_direction = "West"
		
	# Откладываем смену сцены на конец кадра, чтобы избежать ошибок физики
	call_deferred("_change_room", new_coord)

func _change_room(new_coord: Vector2i) -> void:
	get_tree().change_scene_to_file(DungeonGenerator.get_room_path(new_coord))
