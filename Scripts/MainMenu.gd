extends Control

@onready var play_button: Button = $Buttons/PlayButton
@onready var quit_button: Button = $Buttons/QuitButton

func _ready() -> void:
	# Показываем курсор мыши в меню
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	# Подключаем кнопки
	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _on_play_pressed() -> void:
	GameState.reset()
	DungeonGenerator.generate()
	DungeonGenerator.current_coord = Vector2i(0, 0)
	get_tree().change_scene_to_file(DungeonGenerator.get_current_room_path())

func _on_quit_pressed() -> void:
	get_tree().quit()
