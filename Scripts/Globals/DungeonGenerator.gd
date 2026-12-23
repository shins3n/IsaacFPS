extends Node
# === СИГНАЛ ===
# Испускается, когда карта изменилась (сгенерирована или сменилась текущая комната)
signal rooms_changed

# === ДАННЫЕ ===
var grid: Dictionary = {}                    # Vector2i -> String (путь к .tscn)
var current_coord: Vector2i = Vector2i(0, 0):
	set(value):
		current_coord = value
		rooms_changed.emit()                 # при смене комнаты — обновить карту
var entry_direction: String = ""

func generate() -> void:
	grid.clear()
	current_coord = Vector2i(0, 0)
	
	grid[Vector2i(0, 0)] = "res://Scenes/Rooms/RoomStart.tscn"
	
	var directions = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var queue: Array = [Vector2i(0, 0)]
	var room_count = 0
	
	while room_count < 7 and not queue.is_empty():
		var current = queue.pop_front()
		
		for dir in directions:
			if randf() < 0.5:
				var new_coord = current + dir
				if not grid.has(new_coord):
					var room_type = "RoomNormal"
					if room_count == 3:
						room_type = "RoomTreasure"
					elif room_count == 6:
						room_type = "RoomBoss"
					
					grid[new_coord] = "res://Scenes/Rooms/" + room_type + ".tscn"
					queue.push_back(new_coord)
					room_count += 1
					
					if room_count >= 7:
						break
	
	if grid.size() < 6:
		generate()
		return
	
	print("🗺️ Карта создана. Комнат: ", grid.size())
	for coord in grid:
		print("   ", coord, " -> ", grid[coord].get_file())
	
	rooms_changed.emit()   # сообщаем мини-карте, что данные готовы

func is_room_at(coord: Vector2i) -> bool:
	return grid.has(coord)

func get_room_path(coord: Vector2i) -> String:
	return grid.get(coord, "")

func get_current_room_path() -> String:
	return grid.get(current_coord, "")

# === НОВЫЙ МЕТОД: тип комнаты по пути к сцене ===
func get_room_type(coord: Vector2i) -> String:
	var path: String = grid.get(coord, "")
	if path == "":
		return "none"
	var filename: String = path.get_file()   # например "RoomBoss.tscn"
	if filename.begins_with("RoomBoss"):
		return "boss"
	elif filename.begins_with("RoomTreasure"):
		return "treasure"
	elif filename.begins_with("RoomStart"):
		return "start"
	else:
		return "normal"
