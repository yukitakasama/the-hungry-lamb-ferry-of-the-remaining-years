extends SceneTree
## Headless interaction test for the title scene's focus and signal wiring.

const TEST_SETTINGS_PATH := "user://test_title_ui.cfg"

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()
	var packed: PackedScene = load("res://scenes/title_screen.tscn")
	var title := packed.instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame

	var start_button: TextureButton = title.get_node("%StartButton")
	var sys_button: TextureButton = title.get_node("%SysButton")
	var modal: Control = title.get_node("%Modal")
	var settings_screen: Control = title.get_node("%SettingsScreen")
	var continue_screen: Control = title.get_node("%ContinueScreen")
	var extra_screen: Control = title.get_node("%ExtraScreen")
	var story_screen: Control
	if ProjectSettings.get_setting("application/run/main_scene") != "res://scenes/title_screen.tscn":
		push_error("启动场景不是 title_screen.tscn")
		quit(7)
		return
	_expect_rect(title.get_node("Background"), Rect2(-120, 0, 2160, 1080), "背景")
	_expect_rect(title.get_node("Logo"), Rect2(0, 0, 443, 544), "Logo")
	_expect_center(title.get_node("%StartButton"), Vector2(272, 612), "从头开始")
	_expect_center(title.get_node("%ContinueButton"), Vector2(272, 712), "继续旅途")
	_expect_center(title.get_node("%LoadButton"), Vector2(272, 806), "思绪整理")
	_expect_center(title.get_node("%ExtraButton"), Vector2(272, 912), "驻足回想")
	_expect_center(title.get_node("%SysButton"), Vector2(1713.2, 1024.1), "设置")
	_expect_center(title.get_node("%ExitButton"), Vector2(1841.1, 1024.1), "退出")
	if root.gui_get_focus_owner() != start_button:
		push_error("标题页默认焦点不在“从头开始”")
		quit(2)
		return

	var touch_position := sys_button.get_global_rect().get_center()
	print("[标题交互测试] viewport=%s sys_rect=%s" % [root.size, sys_button.get_global_rect()])
	# Godot's default touch-to-mouse emulation feeds this same pointer path.
	_send_mouse_click(touch_position, true)
	_send_mouse_click(touch_position, false)
	await process_frame
	await process_frame
	if not settings_screen.visible:
		push_error("触屏点击未打开系统设置页")
		quit(3)
		return
	if modal.visible:
		push_error("打开系统设置页时不应同时显示占位弹窗")
		quit(10)
		return

	_send_cancel()
	await process_frame
	if settings_screen.visible:
		push_error("Esc 未关闭系统设置页")
		quit(4)
		return

	var continue_button: TextureButton = title.get_node("%ContinueButton")
	var continue_position := continue_button.get_global_rect().get_center()
	_send_mouse_click(continue_position, true)
	_send_mouse_click(continue_position, false)
	await process_frame
	await process_frame
	if not continue_screen.visible:
		push_error("点击“继续旅途”未打开图 3 对应界面")
		quit(11)
		return
	if modal.visible:
		push_error("打开“继续旅途”时不应同时显示占位弹窗")
		quit(12)
		return

	var back_button: TextureButton = continue_screen.get_node("%BackButton")
	var back_position := back_button.get_global_rect().get_center()
	_send_mouse_click(back_position, true)
	_send_mouse_click(back_position, false)
	await process_frame
	await process_frame
	if continue_screen.visible:
		push_error("点击图 3 界面的返回按钮后未关闭该界面")
		quit(13)
		return

	var extra_button: TextureButton = title.get_node("%ExtraButton")
	var extra_position := extra_button.get_global_rect().get_center()
	_send_mouse_click(extra_position, true)
	_send_mouse_click(extra_position, false)
	await process_frame
	await process_frame
	if not extra_screen.visible:
		push_error("点击“驻足回想”未打开图 4 对应界面")
		quit(14)
		return
	if modal.visible:
		push_error("打开“驻足回想”时不应同时显示占位弹窗")
		quit(15)
		return

	var extra_back: TextureButton = extra_screen.get_node("%GalleryBackButton")
	var extra_back_position := extra_back.get_global_rect().get_center()
	_send_mouse_click(extra_back_position, true)
	_send_mouse_click(extra_back_position, false)
	await process_frame
	await process_frame
	if extra_screen.visible:
		push_error("点击图 4 界面的返回按钮后未关闭该界面")
		quit(16)
		return

	start_button.grab_focus()
	await process_frame
	_send_accept()
	await process_frame
	for child in title.get_children():
		if child is Control and child.get_script() != null and String(child.get_script().resource_path).ends_with("story_screen.gd"):
			story_screen = child
			break
	if story_screen == null or not story_screen.visible or modal.visible:
		push_error("键盘确认“从头开始”未进入《良序章》演出")
		quit(5)
		return
	_send_cancel()
	await process_frame
	await process_frame
	if is_instance_valid(story_screen) and not story_screen.is_queued_for_deletion():
		push_error("Esc 未退出《良序章》演出并返回标题页")
		quit(18)
		return
	if root.gui_get_focus_owner() != start_button:
		push_error("退出演出后焦点未恢复到“从头开始”")
		quit(19)
		return

	_remove_test_settings()
	print("[标题交互测试] 触摸模拟打开系统设置页、Esc 关闭、继续旅途、驻足回想、键盘确认进入并退出《良序章》演出均通过")
	quit(0)


func _send_accept() -> void:
	var pressed := InputEventAction.new()
	pressed.action = "ui_accept"
	pressed.pressed = true
	Input.parse_input_event(pressed)
	var released := InputEventAction.new()
	released.action = "ui_accept"
	released.pressed = false
	Input.parse_input_event(released)


func _send_cancel() -> void:
	var pressed := InputEventAction.new()
	pressed.action = "ui_cancel"
	pressed.pressed = true
	Input.parse_input_event(pressed)
	var released := InputEventAction.new()
	released.action = "ui_cancel"
	released.pressed = false
	Input.parse_input_event(released)


func _send_mouse_click(position: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = position
	mouse.global_position = position
	mouse.pressed = pressed
	root.push_input(mouse, true)


func _expect_rect(control: Control, expected: Rect2, label: String) -> void:
	var actual := control.get_global_rect()
	if not actual.position.is_equal_approx(expected.position) or not actual.size.is_equal_approx(expected.size):
		push_error("%s 矩形不一致: %s != %s" % [label, actual, expected])
		quit(8)


func _expect_center(control: Control, expected: Vector2, label: String) -> void:
	var actual := control.get_global_rect().get_center()
	if not actual.is_equal_approx(expected):
		push_error("%s 中心不一致: %s != %s" % [label, actual, expected])
		quit(9)


func _remove_test_settings() -> void:
	var absolute_path := ProjectSettings.globalize_path(TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(absolute_path)
