extends SceneTree
## Verifies the settings screen layout, defaults, controls, and signals.

const TEST_SETTINGS_PATH := "user://test_settings_ui.cfg"

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()
	if int(ProjectSettings.get_setting("display/window/size/viewport_width")) != 1920:
		push_error("设置页逻辑宽度不是 1920")
		quit(2)
		return
	if int(ProjectSettings.get_setting("display/window/size/viewport_height")) != 1080:
		push_error("设置页逻辑高度不是 1080")
		quit(3)
		return
	if not bool(ProjectSettings.get_setting("display/window/size/borderless")):
		push_error("窗口未启用无边框 1920x1080")
		quit(4)
		return

	var packed: PackedScene = load("res://scenes/settings_screen.tscn")
	var settings: Control = packed.instantiate()
	root.add_child(settings)
	current_scene = settings
	await process_frame
	await process_frame

	for bus_name in ["Master", "BGM", "SE", "Ambience", "Voice"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			push_error("缺少音频总线：%s" % bus_name)
			quit(23)
			return
	_expect_bus_volume("Master", 0.0)
	_expect_bus_volume("BGM", linear_to_db(0.5))
	_expect_bus_volume("SE", linear_to_db(0.5))
	_expect_bus_volume("Ambience", linear_to_db(0.5))
	_expect_bus_volume("Voice", linear_to_db(0.75))

	_expect_rect(settings.get_node("%ResetButton"), Rect2(1660, 83, 222, 90), "重置选项")
	_expect_rect(settings.get_node("%ExitButton"), Rect2(1660, 738, 222, 90), "结束游戏")
	_expect_rect(settings.get_node("%TitleButton"), Rect2(1660, 848, 222, 90), "回到标题")
	_expect_rect(settings.get_node("%BackButton"), Rect2(1660, 958, 222, 90), "返回")
	_expect_rect(settings.get_node("%SkipReadButton"), Rect2(364, 343, 224, 41), "跳过已读")
	_expect_rect(settings.get_node("%VoiceNextButton"), Rect2(1347, 989, 224, 41), "播放下句时中断")

	_expect_value(settings, "MasterVolumeSlider", 1.0)
	_expect_value(settings, "VoiceVolumeSlider", 0.75)
	_expect_value(settings, "WindowTransparencySlider", 0.0)
	_expect_handle_x(settings, "MessageSpeedSlider", 224.0)
	_expect_handle_x(settings, "MasterVolumeSlider", 448.0)
	if settings.get_node("%LanguageValue").text != "简体中文":
		push_error("语言默认值不正确")
		quit(5)
		return
	if not settings.get_node("%SkipReadButton").texture_normal.resource_path.ends_with("button_skip_read_pressed.png"):
		push_error("跳过已读默认未处于选中态")
		quit(6)
		return

	var click_count := [0]
	var close_result := [null]
	var exit_requested := [false]
	settings.control_pressed.connect(func() -> void: click_count[0] += 1)
	settings.close_requested.connect(func(return_to_title: bool) -> void: close_result[0] = return_to_title)
	settings.exit_requested.connect(func() -> void: exit_requested[0] = true)

	_click_control(root, settings.get_node("%SkipAllButton"))
	await process_frame
	if not settings.get_node("%SkipAllButton").texture_normal.resource_path.ends_with("button_skip_all_pressed.png"):
		push_error("跳过全部切换失败")
		quit(7)
		return
	if not settings.get_node("%SkipReadButton").texture_normal.resource_path.ends_with("button_skip_read_normal.png"):
		push_error("跳过已读未切换回常态")
		quit(8)
		return

	_click_control(root, settings.get_node("%VoiceClickButton"))
	await process_frame
	if not settings.get_node("%VoiceClickButton").texture_normal.resource_path.ends_with("button_voice_click_pressed.png"):
		push_error("点击后中断切换失败")
		quit(9)
		return

	_click_control(root, settings.get_node("%LanguageNextButton"))
	await process_frame
	if settings.get_node("%LanguageValue").text != "繁體中文":
		push_error("语言切换失败")
		quit(10)
		return

	var message_slider: Control = settings.get_node("%MessageSpeedSlider")
	var slider_position := message_slider.get_global_rect().position + Vector2(14.5, 13.0)
	_send_mouse_button(root, slider_position, true)
	_send_mouse_button(root, slider_position, false)
	await process_frame
	_expect_value(settings, "MessageSpeedSlider", 0.0)
	_expect_handle_x(settings, "MessageSpeedSlider", 0.0)

	_click_control(root, settings.get_node("%ResetButton"))
	await process_frame
	_expect_value(settings, "MessageSpeedSlider", 0.5)
	_expect_handle_x(settings, "MessageSpeedSlider", 224.0)
	_expect_slider_bus_volume("Master", 0.0)
	_expect_slider_bus_volume("BGM", linear_to_db(0.5))
	_expect_slider_bus_volume("SE", linear_to_db(0.5))
	_expect_slider_bus_volume("Ambience", linear_to_db(0.5))
	_expect_slider_bus_volume("Voice", linear_to_db(0.75))
	if not settings.get_node("%SkipReadButton").texture_normal.resource_path.ends_with("button_skip_read_pressed.png"):
		push_error("重置后跳过已读未恢复选中")
		quit(11)
		return
	if not settings.get_node("%VoiceNextButton").texture_normal.resource_path.ends_with("button_voice_next_pressed.png"):
		push_error("重置后语音中断默认项不正确")
		quit(12)
		return
	if settings.get_node("%LanguageValue").text != "简体中文":
		push_error("重置后语言未恢复简体中文")
		quit(13)
		return

	_click_control(root, settings.get_node("%BackButton"))
	await process_frame
	if close_result[0] != false:
		push_error("返回按钮信号不正确")
		quit(14)
		return
	_click_control(root, settings.get_node("%TitleButton"))
	await process_frame
	if close_result[0] != true:
		push_error("回到标题按钮信号不正确")
		quit(15)
		return
	_click_control(root, settings.get_node("%ExitButton"))
	await process_frame
	if not exit_requested[0]:
		push_error("结束游戏按钮信号未发出")
		quit(16)
		return

	_remove_test_settings()
	print("[设置交互测试] 布局、默认值、滑块、模式切换、语言、重置与三类关闭动作均通过，点击事件 %d 次" % click_count[0])
	quit(0)


func _click_control(viewport: Viewport, control: Control) -> void:
	var position := control.get_global_rect().get_center()
	_send_mouse_button(viewport, position, true)
	_send_mouse_button(viewport, position, false)


func _send_mouse_button(viewport: Viewport, position: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = position
	mouse.global_position = position
	mouse.pressed = pressed
	viewport.push_input(mouse, true)


func _expect_rect(control: Control, expected: Rect2, label: String) -> void:
	var actual := control.get_global_rect()
	if not actual.position.is_equal_approx(expected.position) or not actual.size.is_equal_approx(expected.size):
		push_error("%s 矩形不一致: %s != %s" % [label, actual, expected])
		quit(20)


func _expect_value(settings: Control, slider_name: String, expected: float) -> void:
	var actual: float = settings.get_slider_value(slider_name)
	if not is_equal_approx(actual, expected):
		push_error("%s 默认值不一致: %s != %s" % [slider_name, actual, expected])
		quit(21)


func _expect_handle_x(settings: Control, slider_name: String, expected: float) -> void:
	var handle: Control = settings.get_node("%" + slider_name).get_node("Handle")
	if not is_equal_approx(handle.position.x, expected):
		push_error("%s 滑块位置不一致: %s != %s" % [slider_name, handle.position.x, expected])
		quit(22)


func _expect_bus_volume(bus_name: String, expected_db: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	var actual_db := AudioServer.get_bus_volume_db(bus)
	if absf(actual_db - expected_db) > 0.01:
		push_error("%s 总线音量不一致: %.3f != %.3f" % [bus_name, actual_db, expected_db])
		quit(24)


func _expect_slider_bus_volume(bus_name: String, expected_db: float) -> void:
	_expect_bus_volume(bus_name, expected_db)


func _remove_test_settings() -> void:
	var absolute_path := ProjectSettings.globalize_path(TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(absolute_path)
