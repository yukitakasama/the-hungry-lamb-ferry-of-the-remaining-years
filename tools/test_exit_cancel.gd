extends SceneTree
## Verifies that the exit confirmation can be cancelled and focus returns to the X button.

const TEST_SETTINGS_PATH := "user://test_exit_cancel.cfg"

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()
	var title := (load("res://scenes/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame

	var exit_button: TextureButton = title.get_node("%ExitButton")
	var confirmation: Control = title.get_node("%ExitConfirmation")
	exit_button.grab_focus()
	_send_mouse_click(exit_button.get_global_rect().get_center(), true)
	_send_mouse_click(exit_button.get_global_rect().get_center(), false)
	await process_frame
	if not confirmation.visible:
		push_error("点击 X 后未显示退出确认框")
		quit(2)
		return

	var cancel_button: TextureButton = confirmation.get_node("%CancelButton")
	_send_mouse_click(cancel_button.get_global_rect().get_center(), true)
	_send_mouse_click(cancel_button.get_global_rect().get_center(), false)
	await process_frame
	if confirmation.visible:
		push_error("点击取消后退出确认框未关闭")
		quit(3)
		return
	if root.gui_get_focus_owner() != exit_button:
		push_error("取消退出后焦点未回到 X 按钮")
		quit(4)
		return

	_remove_test_settings()
	print("[退出确认测试] X 打开确认框、取消关闭并恢复焦点通过")
	quit(0)


func _send_mouse_click(position: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = position
	mouse.global_position = position
	mouse.pressed = pressed
	root.push_input(mouse, true)


func _remove_test_settings() -> void:
	var absolute_path := ProjectSettings.globalize_path(TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(absolute_path)
