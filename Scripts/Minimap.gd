extends Control

# === НАСТРОЙКИ ОТРИСОВКИ ===
const CELL_SIZE := 16.0          # размер квадратика комнаты
const CELL_GAP := 4.0            # зазор между квадратиками
const OFFSET := Vector2(10, 10)  # отступ от края Control

# === ЦВЕТА ===
const COLOR_NORMAL := Color(0.7, 0.7, 0.7)      # серая обычная
const COLOR_CURRENT := Color(0.3, 0.9, 0.3)     # зелёная текущая
const COLOR_BOSS := Color(0.9, 0.2, 0.2)        # красная босс
const COLOR_TREASURE := Color(0.95, 0.85, 0.2)  # жёлтая сокровищница
const COLOR_START := Color(0.5, 0.7, 1.0)       # голубая старт

func _ready() -> void:
	# Подписываемся на сигнал: когда карта изменится — перерисоваться
	DungeonGenerator.rooms_changed.connect(queue_redraw)
	queue_redraw()   # нарисовать сразу при старте

func _draw() -> void:
	# Если данных нет — ничего не рисуем
	if DungeonGenerator.grid.is_empty():
		return
	
	# Находим минимальные координаты, чтобы карта не уезжала за пределы Control
	var min_pos := Vector2i(9999, 9999)
	for pos in DungeonGenerator.grid:
		min_pos.x = min(min_pos.x, pos.x)
		min_pos.y = min(min_pos.y, pos.y)
	
	# Рисуем каждую комнату
	for pos in DungeonGenerator.grid:
		# Позиция квадратика на экране:
		# (pos - min_pos) сдвигает карту так, чтобы левый верхний угол был в (0,0)
		var screen_pos := Vector2(pos.x - min_pos.x, pos.y - min_pos.y) * (CELL_SIZE + CELL_GAP) + OFFSET
		var rect := Rect2(screen_pos, Vector2(CELL_SIZE, CELL_SIZE))
		
		# Выбираем цвет
		var color := COLOR_NORMAL
		if pos == DungeonGenerator.current_coord:
			color = COLOR_CURRENT
		else:
			var room_type: String = DungeonGenerator.get_room_type(pos)
			match room_type:
				"boss":
					color = COLOR_BOSS
				"treasure":
					color = COLOR_TREASURE
				"start":
					color = COLOR_START
		
		# Рисуем залитый квадрат
		draw_rect(rect, color)
		
		# Рисуем чёрную рамку
		draw_rect(rect, Color.BLACK, false, 1.0)
