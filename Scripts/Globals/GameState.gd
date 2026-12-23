extends Node

# Словарь для хранения зачищенных комнат
var cleared_rooms: Dictionary = {}

# --- ГЛОБАЛЬНЫЕ ХАРАКТЕРИСТИКИ ИГРОКА ---
var player_fire_rate: float = 0.3  # Базовая скорострельность
var player_damage: int = 1         # Базовый урон

func mark_room_cleared(scene_path: String) -> void:
	cleared_rooms[scene_path] = true
	print("✅ Комната помечена как зачищенная: ", scene_path)

func is_room_cleared(scene_path: String) -> bool:
	return cleared_rooms.get(scene_path, false)

# Функция для полного сброса (при старте новой игры)
func reset() -> void:
	cleared_rooms.clear()
	player_fire_rate = 0.3
	player_damage = 1
	print("🔄 Прогресс сброшен. Характеристики возвращены к базовым.")

# Функция для применения апгрейда
func apply_upgrade(upgrade_type: String) -> void:
	if upgrade_type == "fire_rate":
		player_fire_rate -= 0.05
		player_fire_rate = max(0.05, player_fire_rate)
	elif upgrade_type == "damage":
		player_damage += 1
		# ============ СИСТЕМА СОХРАНЕНИЙ ============

const SAVE_PATH = "user://savegame.json"

func save_game() -> void:
	var save_data = {
		"cleared_rooms": cleared_rooms,
		"player_fire_rate": player_fire_rate,
		"player_damage": player_damage,
		"current_room_coord": [DungeonGenerator.current_coord.x, DungeonGenerator.current_coord.y],
		"grid": {}
	}
	
	for coord in DungeonGenerator.grid:
		var key = str(coord.x) + "," + str(coord.y)
		save_data["grid"][key] = DungeonGenerator.grid[coord]
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data))
		file.close()
		print("💾 Игра сохранена")

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	if json.parse(json_string) != OK:
		return false
	var data = json.data
	
	cleared_rooms = data["cleared_rooms"]
	player_fire_rate = data["player_fire_rate"]
	player_damage = data["player_damage"]
	
	DungeonGenerator.grid.clear()
	for key in data["grid"]:
		var parts = key.split(",")
		var coord = Vector2i(int(parts[0]), int(parts[1]))
		DungeonGenerator.grid[coord] = data["grid"][key]
	
	DungeonGenerator.current_coord = Vector2i(data["current_room_coord"][0], data["current_room_coord"][1])
	print("📂 Игра загружена")
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		print("🗑️ Сохранение удалено")
