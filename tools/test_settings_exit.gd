extends SceneTree
## Verifies that “结束游戏” inside the settings page opens the confirmation and closes the game.

const TEST_SETTINGS_PATH := "user://test_settings_exit.cfg"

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

	var sys_button: TextureButton = title.get_node("%SysButton")
	var settings_screen: Control = title.get_node("%SettingsScreen")
	_send_mouse_click(sys_button.get_global_rect().get_center(), true)
	_send_mouse_click(sys_button.get_global_rect().get_center(), false)
	await process_frame
	if not settings_screen.visible:
		push_error("未能进入设置页")
		quit(2)
		return

	var settings_exit: TextureButton = settings_screen.get_node("%ExitButton")
	var exit_confirmation: Control = title.get_node("%ExitConfirmation")
	_send_mouse_click(settings_exit.get_global_rect().get_center(), true)
	_send_mouse_click(settings_exit.get_global_rect().get_center(), false)
	await process_frame
	if not exit_confirmation.visible:
		push_error("点击设置页“结束游戏”后未显示退出确认框")
		quit(4)
		return

	var confirm_button: TextureButton = exit_confirmation.get_node("%ConfirmButton")
	_send_mouse_click(confirm_button.get_global_rect().get_center(), true)
	_send_mouse_click(confirm_button.get_global_rect().get_center(), false)

	await create_timer(1.0).timeout
	push_error("确认设置页“结束游戏”后进程未结束")
	quit(3)


func _send_mouse_click(position: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = position
	mouse.global_position = position
	mouse.pressed = pressed
	root.push_input(mouse, true)
