extends SceneTree
## Verifies that the title screen's exit control opens the confirmation and closes the game.

const TEST_SETTINGS_PATH := "user://test_title_exit.cfg"

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS_PATH)
	var absolute_path := ProjectSettings.globalize_path(TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(absolute_path)
	var title := (load("res://scenes/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame

	var exit_button: TextureButton = title.get_node("%ExitButton")
	var exit_confirmation: Control = title.get_node("%ExitConfirmation")
	var position := exit_button.get_global_rect().get_center()
	_send_mouse_click(position, true)
	_send_mouse_click(position, false)
	await process_frame
	if not exit_confirmation.visible:
		push_error("点击标题页 X 后未显示退出确认框")
		quit(7)
		return

	var confirm_button: TextureButton = exit_confirmation.get_node("%ConfirmButton")
	var confirm_position := confirm_button.get_global_rect().get_center()
	_send_mouse_click(confirm_position, true)
	_send_mouse_click(confirm_position, false)

	await create_timer(1.0).timeout
	push_error("确认退出后进程未结束")
	quit(6)


func _send_mouse_click(position: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = position
	mouse.global_position = position
	mouse.pressed = pressed
	root.push_input(mouse, true)
