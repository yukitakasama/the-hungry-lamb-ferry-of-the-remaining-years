extends SceneTree
## End-to-end input test from the title page through the settings page.

const TEST_SETTINGS_PATH := "user://test_settings_integration.cfg"

const SLIDERS := [
	"MessageSpeedSlider",
	"AutoSpeedSlider",
	"WindowTransparencySlider",
	"MasterVolumeSlider",
	"BgmVolumeSlider",
	"SeVolumeSlider",
	"AmbienceVolumeSlider",
	"VoiceVolumeSlider",
]

const SLIDER_BUS := {
	"MasterVolumeSlider": "Master",
	"BgmVolumeSlider": "BGM",
	"SeVolumeSlider": "SE",
	"AmbienceVolumeSlider": "Ambience",
	"VoiceVolumeSlider": "Voice",
}

var title: Control
var settings: Control


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()
	title = (load("res://scenes/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame
	settings = title.get_node("%SettingsScreen")

	await _open_settings_by_mouse()
	var back_button: TextureButton = settings.get_node("%BackButton")
	if root.gui_get_focus_owner() != back_button:
		_fail("打开设置页后焦点未进入“返回”", 2)
		return

	await _test_all_slider_clicks()
	await _test_slider_drag()
	await _test_choice_modes()
	await _test_language_cycle()
	await _test_state_persistence_and_reset()
	await _test_focus_restore()
	await _test_escape_close()
	await _test_touch_open_and_close()
	await _test_disk_persistence()

	_remove_test_settings()
	print("[设置集成测试] 8 组滑块点击/拖动、音频总线、模式、语言、落盘恢复、焦点、Esc 与触摸均通过")
	quit(0)


func _open_settings_by_mouse() -> void:
	var sys_button: TextureButton = title.get_node("%SysButton")
	await _mouse_click(sys_button.get_global_rect().get_center())
	if not settings.visible:
		_fail("鼠标点击标题页“设置”未打开设置页", 3)


func _test_all_slider_clicks() -> void:
	for slider_name in SLIDERS:
		var slider: Control = settings.get_node("%" + slider_name)
		var rect := slider.get_global_rect()
		for value in [0.0, 0.25, 0.75, 1.0]:
			var position := Vector2(rect.position.x + 14.5 + 448.0 * value, rect.position.y + 13.0)
			await _mouse_click(position)
			_expect_slider(slider_name, value, "点击 %.2f" % value)


func _test_slider_drag() -> void:
	var slider: Control = settings.get_node("%BgmVolumeSlider")
	var rect := slider.get_global_rect()
	var y := rect.position.y + 13.0
	var start := Vector2(rect.position.x + 14.5 + 224.0, y)
	var target := Vector2(rect.position.x + 14.5 + 448.0 * 0.8, y)
	_push_mouse_button(start, true)
	await process_frame
	var handle: TextureRect = slider.get_node("Handle")
	if not handle.texture.resource_path.ends_with("slider_handle_pressed.png"):
		_fail("滑块按下后未切换按下态纹理", 4)
		return
	_push_mouse_motion(target, true)
	await process_frame
	_expect_slider("BgmVolumeSlider", 0.8, "拖动到 0.80")
	_push_mouse_button(target, false)
	await process_frame
	if not handle.texture.resource_path.ends_with("slider_handle_normal.png"):
		_fail("滑块松开后未恢复普通态纹理", 5)


func _test_choice_modes() -> void:
	var skip_read: TextureButton = settings.get_node("%SkipReadButton")
	var skip_all: TextureButton = settings.get_node("%SkipAllButton")
	var voice_click: TextureButton = settings.get_node("%VoiceClickButton")
	var voice_next: TextureButton = settings.get_node("%VoiceNextButton")

	await _mouse_click(skip_all.get_global_rect().get_center())
	if settings.get_skip_mode() != "all":
		_fail("点击“跳过全部”后模式未变为 all", 6)
		return
	if not _is_pressed(skip_all) or _is_pressed(skip_read):
		_fail("跳过选项互斥状态不正确", 7)
		return

	await _mouse_click(skip_read.get_global_rect().get_center())
	if settings.get_skip_mode() != "read" or not _is_pressed(skip_read) or _is_pressed(skip_all):
		_fail("切回“跳过已读”失败", 8)
		return

	await _mouse_click(voice_click.get_global_rect().get_center())
	if settings.get_voice_break_mode() != "click" or not _is_pressed(voice_click) or _is_pressed(voice_next):
		_fail("语音中断“点击后中断”切换失败", 9)
		return

	await _mouse_click(voice_next.get_global_rect().get_center())
	if settings.get_voice_break_mode() != "next" or not _is_pressed(voice_next) or _is_pressed(voice_click):
		_fail("语音中断“播放下句时中断”切换失败", 10)


func _test_language_cycle() -> void:
	var next_button: TextureButton = settings.get_node("%LanguageNextButton")
	var prev_button: TextureButton = settings.get_node("%LanguagePrevButton")
	var expected_after_next := ["繁體中文", "English", "日本語", "简体中文"]
	for expected in expected_after_next:
		await _mouse_click(next_button.get_global_rect().get_center())
		if settings.get_language() != expected:
			_fail("语言前进未得到 %s" % expected, 11)
			return
	await _mouse_click(prev_button.get_global_rect().get_center())
	if settings.get_language() != "日本語":
		_fail("语言后退未得到日本語", 12)
		return
	await _mouse_click(prev_button.get_global_rect().get_center())
	await _mouse_click(prev_button.get_global_rect().get_center())
	await _mouse_click(prev_button.get_global_rect().get_center())
	if settings.get_language() != "简体中文":
		_fail("语言未正确恢复简体中文", 13)


func _test_state_persistence_and_reset() -> void:
	await _mouse_click(settings.get_node("%SkipAllButton").get_global_rect().get_center())
	var slider: Control = settings.get_node("%MessageSpeedSlider")
	var target := Vector2(slider.get_global_rect().position.x + 14.5 + 448.0 * 0.2, slider.get_global_rect().position.y + 13.0)
	await _mouse_click(target)
	_expect_slider("MessageSpeedSlider", 0.2, "关闭前设置 0.20")

	var back_button: TextureButton = settings.get_node("%BackButton")
	await _mouse_click(back_button.get_global_rect().get_center())
	await _open_settings_by_mouse()
	_expect_slider("MessageSpeedSlider", 0.2, "重新打开后保持 0.20")
	if settings.get_skip_mode() != "all":
		_fail("重新打开后跳过模式未保持", 14)
		return

	await _mouse_click(settings.get_node("%ResetButton").get_global_rect().get_center())
	_expect_slider("MessageSpeedSlider", 0.5, "重置恢复 0.50")
	if settings.get_skip_mode() != "read" or settings.get_voice_break_mode() != "next" or settings.get_language() != "简体中文":
		_fail("重置未恢复模式或语言默认值", 15)
		return


func _test_focus_restore() -> void:
	var start_button: TextureButton = title.get_node("%StartButton")
	if settings.visible:
		await _mouse_click(settings.get_node("%BackButton").get_global_rect().get_center())
	start_button.grab_focus()
	title.call("_on_settings")
	await process_frame
	if not settings.visible:
		_fail("以“从头开始”为原焦点打开设置页失败", 16)
		return
	await _mouse_click(settings.get_node("%BackButton").get_global_rect().get_center())
	if settings.visible:
		_fail("“返回”未关闭设置页", 17)
		return
	if root.gui_get_focus_owner() != start_button:
		_fail("“返回”后未恢复到进入前焦点", 18)
		return

	await _open_settings_by_mouse()
	await _mouse_click(settings.get_node("%TitleButton").get_global_rect().get_center())
	if settings.visible or root.gui_get_focus_owner() != start_button:
		_fail("“回到标题”未关闭或未聚焦“从头开始”", 19)


func _test_escape_close() -> void:
	await _open_settings_by_mouse()
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await process_frame
	if settings.visible:
		_fail("Esc 未关闭设置页", 19)
		return
	var release := InputEventAction.new()
	release.action = "ui_cancel"
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


func _test_touch_open_and_close() -> void:
	var sys_button: TextureButton = title.get_node("%SysButton")
	_push_touch(sys_button.get_global_rect().get_center(), true)
	_push_touch(sys_button.get_global_rect().get_center(), false)
	await process_frame
	await process_frame
	if not settings.visible:
		_fail("真实 ScreenTouch 点击未打开设置页", 20)
		return
	var back_button: TextureButton = settings.get_node("%BackButton")
	_push_touch(back_button.get_global_rect().get_center(), true)
	_push_touch(back_button.get_global_rect().get_center(), false)
	await process_frame
	if settings.visible:
		_fail("真实 ScreenTouch 点击未关闭设置页", 21)


func _test_disk_persistence() -> void:
	await _open_settings_by_mouse()
	await _mouse_click(settings.get_node("%SkipAllButton").get_global_rect().get_center())
	var message_slider: Control = settings.get_node("%MessageSpeedSlider")
	await _mouse_click(Vector2(
		message_slider.get_global_rect().position.x + 14.5 + 448.0 * 0.2,
		message_slider.get_global_rect().position.y + 13.0))
	var bgm_slider: Control = settings.get_node("%BgmVolumeSlider")
	await _mouse_click(Vector2(
		bgm_slider.get_global_rect().position.x + 14.5 + 448.0 * 0.3,
		bgm_slider.get_global_rect().position.y + 13.0))
	await _mouse_click(settings.get_node("%BackButton").get_global_rect().get_center())

	title.queue_free()
	await process_frame
	await process_frame
	var fresh_settings: Control = (load("res://scenes/settings_screen.tscn") as PackedScene).instantiate()
	root.add_child(fresh_settings)
	current_scene = fresh_settings
	await process_frame
	await process_frame
	if not is_equal_approx(fresh_settings.get_slider_value("MessageSpeedSlider"), 0.2):
		_fail("重新实例化后文字速度未从磁盘恢复为 0.20", 26)
		return
	if not is_equal_approx(fresh_settings.get_slider_value("BgmVolumeSlider"), 0.3):
		_fail("重新实例化后 BGM 音量未从磁盘恢复为 0.30", 27)
		return
	if fresh_settings.get_skip_mode() != "all":
		_fail("重新实例化后跳过模式未从磁盘恢复", 28)
		return
	var bgm_bus := AudioServer.get_bus_index("BGM")
	if absf(AudioServer.get_bus_volume_db(bgm_bus) - linear_to_db(0.3)) > 0.01:
		_fail("重新实例化后 BGM 总线音量未按存档恢复", 29)
		return

	await _mouse_click(fresh_settings.get_node("%ResetButton").get_global_rect().get_center())
	fresh_settings.queue_free()
	await process_frame
	await process_frame
	var reset_settings: Control = (load("res://scenes/settings_screen.tscn") as PackedScene).instantiate()
	root.add_child(reset_settings)
	current_scene = reset_settings
	await process_frame
	await process_frame
	if not is_equal_approx(reset_settings.get_slider_value("MessageSpeedSlider"), 0.5):
		_fail("重置结果未写回磁盘", 30)
		return
	if reset_settings.get_skip_mode() != "read":
		_fail("重置后的跳过模式未写回磁盘", 31)
	reset_settings.queue_free()
	await process_frame


func _is_pressed(button: TextureButton) -> bool:
	return button.texture_normal.resource_path.ends_with("_pressed.png")


func _expect_slider(slider_name: String, expected: float, label: String) -> void:
	var actual: float = settings.get_slider_value(slider_name)
	if not is_equal_approx(actual, expected):
		_fail("%s：%s 数值为 %.4f，期望 %.4f" % [slider_name, label, actual, expected], 22)
		return
	var handle: Control = settings.get_node("%" + slider_name).get_node("Handle")
	var expected_x := expected * 448.0
	if not is_equal_approx(handle.position.x, expected_x):
		_fail("%s：滑块位置为 %.2f，期望 %.2f" % [slider_name, handle.position.x, expected_x], 23)
		return
	if SLIDER_BUS.has(slider_name):
		var bus := AudioServer.get_bus_index(SLIDER_BUS[slider_name])
		if bus < 0:
			_fail("%s：音频总线 %s 不存在" % [slider_name, SLIDER_BUS[slider_name]], 24)
			return
		var expected_db := -80.0 if expected <= 0.0001 else linear_to_db(expected)
		var actual_db := AudioServer.get_bus_volume_db(bus)
		if absf(actual_db - expected_db) > 0.01:
			_fail("%s：音频总线音量为 %.3f dB，期望 %.3f dB" % [slider_name, actual_db, expected_db], 25)


func _mouse_click(position: Vector2) -> void:
	_push_mouse_button(position, true)
	_push_mouse_button(position, false)
	await process_frame


func _push_mouse_button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.global_position = position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	root.push_input(event, true)


func _push_mouse_motion(position: Vector2, with_button: bool) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	event.relative = position - root.get_mouse_position()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if with_button else 0
	root.push_input(event, true)


func _push_touch(position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = position
	event.pressed = pressed
	root.push_input(event, true)


func _remove_test_settings() -> void:
	var absolute_path := ProjectSettings.globalize_path(TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(absolute_path)


func _fail(message: String, code: int) -> void:
	push_error("[设置集成测试] " + message)
	quit(code)
