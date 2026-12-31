extends SceneTree
## 验证原版 UguiButtonSe 按键反馈声资源、SE 总线与各界面按钮映射。

const TEST_SETTINGS_PATH := "user://test_button_sounds.cfg"
const ENTER_PATH := "res://assets/ui/title/press_enter.wav"
const EXIT_PATH := "res://assets/ui/title/press_exit.wav"
const CLICK_PATH := "res://assets/ui/title/click.wav"
const HOVER_PATH := "res://assets/ui/title/hover.wav"
const EXPECTED_SHA256 := {
	ENTER_PATH: "04f85200bb51e8e43b2f9738f2c745d5ede31ba9ddf15c465330f7ed771f33fe",
	EXIT_PATH: "e8d22646fe9bf7d4061690fe1943ae2f71884735c10d07811eef204681936b64",
	CLICK_PATH: "568e2e114efc1f8c876702e2c9b2fa5304df5c1c9deece1723730ef8d0f14ddc",
	HOVER_PATH: "0083047887d78fd1e49aa5998b33da4b8e4c3d132e6d2b3a3f7199fd94e879de",
}
const EXPECTED_AUDIO := {
	ENTER_PATH: [48000, true, 0.551],
	EXIT_PATH: [48000, true, 0.460],
	CLICK_PATH: [48000, false, 0.677],
	HOVER_PATH: [48000, false, 0.463],
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()
	if not _check_assets():
		return

	var title := (load("res://scenes/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame

	var settings: Control = title.get_node("%SettingsScreen")
	var continue_screen: Control = title.get_node("%ContinueScreen")
	var extra_screen: Control = title.get_node("%ExtraScreen")
	for node_path in ["%StartButton", "%ContinueButton", "%LoadButton", "%ExtraButton", "%SysButton", "%ExitButton"]:
		if not await _expect_pressed(ENTER_PATH, title.get_node(node_path), "标题页 %s" % node_path):
			return

	if not await _expect_pressed(CLICK_PATH, title.get_node("%CloseButton"), "占位弹窗关闭"):
		return
	if not await _expect_signal(HOVER_PATH, title.get_node("%CloseButton"), "mouse_entered", "占位弹窗关闭悬停"):
		return

	for node_path in ["%ResetButton"]:
		if not await _expect_pressed(ENTER_PATH, settings.get_node(node_path), "设置页 %s" % node_path):
			return
	for node_path in ["%ExitButton", "%TitleButton", "%BackButton"]:
		if not await _expect_pressed(EXIT_PATH, settings.get_node(node_path), "设置页 %s" % node_path):
			return
	for node_path in ["%SkipReadButton", "%SkipAllButton", "%VoiceClickButton", "%VoiceNextButton", "%LanguagePrevButton", "%LanguageNextButton"]:
		if not await _expect_silent(settings.get_node(node_path), "设置页 %s" % node_path):
			return

	for node_path in ["%Card1Button", "%Card2Button", "%Card3Button", "%Card4Button"]:
		if not await _expect_pressed(ENTER_PATH, continue_screen.get_node(node_path), "继续旅途 %s" % node_path):
			return
	if not await _expect_pressed(EXIT_PATH, continue_screen.get_node("%BackButton"), "继续旅途返回"):
		return
	for index in range(1, 9):
		if not await _expect_silent(continue_screen.get_node("%%Page%dButton" % index), "继续旅途页码 %d" % index):
			return

	for node_path in ["%GalleryItem1Button", "%GalleryItem2Button", "%MusicSwitchButton", "%GallerySwitchButton", "%MusicRow1Button", "%MusicRow2Button", "%MusicRow3Button"]:
		if not await _expect_pressed(ENTER_PATH, extra_screen.get_node(node_path), "驻足回想 %s" % node_path):
			return
	for node_path in ["%GalleryBackButton", "%MusicBackButton"]:
		if not await _expect_pressed(EXIT_PATH, extra_screen.get_node(node_path), "驻足回想 %s" % node_path):
			return
	if not await _expect_silent(extra_screen.get_node("%AllGalleryButton"), "驻足回想全部回想"):
		return

	var exit_confirmation := (load("res://scenes/exit_confirmation.tscn") as PackedScene).instantiate()
	root.add_child(exit_confirmation)
	await process_frame
	for node_path in ["%ConfirmButton", "%CancelButton"]:
		if not await _expect_pressed(CLICK_PATH, exit_confirmation.get_node(node_path), "退出确认 %s" % node_path):
			return
		if not await _expect_signal(HOVER_PATH, exit_confirmation.get_node(node_path), "mouse_entered", "退出确认 %s 悬停" % node_path):
			return

	await _stop_all()
	if not await _expect_layering(title.get_node("%StartButton")):
		return
	await _stop_all()

	_remove_test_settings()
	print("[按键音效测试] 4 条原版音效哈希/格式、SE 总线、进入/退出/弹窗/悬停映射、静音项与叠加播放均通过")
	quit(0)


func _check_assets() -> bool:
	var host_bus_ok := AudioServer.get_bus_index("SE") >= 0
	if not host_bus_ok:
		_fail("缺少 SE 总线", 2)
		return false
	for path in EXPECTED_SHA256:
		var sha256 := FileAccess.get_sha256(path)
		if sha256.to_lower() != EXPECTED_SHA256[path]:
			_fail("音效文件哈希不一致: %s (%s)" % [path, sha256], 3)
			return false
		var wav := load(path) as AudioStreamWAV
		if wav == null:
			_fail("音效未加载为 AudioStreamWAV: %s" % path, 4)
			return false
		var spec: Array = EXPECTED_AUDIO[path]
		if wav.mix_rate != int(spec[0]) or wav.stereo != bool(spec[1]):
			_fail("音效格式不一致: %s (%d Hz, stereo=%s)" % [path, wav.mix_rate, str(wav.stereo)], 5)
			return false
		if absf(wav.get_length() - float(spec[2])) > 0.002:
			_fail("音效时长不一致: %s (%.3f s)" % [path, wav.get_length()], 6)
			return false
		if wav.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			_fail("音效不应循环: %s" % path, 7)
			return false
	return true


func _ensure_host() -> Node:
	var host := root.get_node_or_null("UiButtonSound")
	if host == null:
		_fail("未创建 UiButtonSound 播放宿主", 8)
	return host


func _stop_all() -> void:
	var host := root.get_node_or_null("UiButtonSound")
	if host:
		for child in host.get_children():
			if child is AudioStreamPlayer:
				child.stop()
	await process_frame


func _signal_host_button(control: Control, signal_name: String) -> void:
	if signal_name == "pressed":
		var button := control as BaseButton
		if button == null:
			return
		button.pressed.emit()
	else:
		control.emit_signal(signal_name)


func _expect_pressed(expected_path: String, control: Control, label: String) -> bool:
	return await _expect_signal(expected_path, control, "pressed", label)


func _expect_signal(expected_path: String, control: Control, signal_name: String, label: String) -> bool:
	await _stop_all()
	_signal_host_button(control, signal_name)
	await process_frame
	var host := _ensure_host()
	if host == null:
		return false
	var active: Array[AudioStreamPlayer] = []
	for child in host.get_children():
		if child is AudioStreamPlayer and child.playing:
			active.append(child)
	if active.size() != 1:
		_fail("%s 应触发 1 个按键音效，实际 %d 个" % [label, active.size()], 9)
		return false
	var player := active[0]
	if player.stream == null or player.stream.resource_path != expected_path:
		_fail("%s 音效不匹配: %s" % [label, str(player.stream.resource_path if player.stream else null)], 10)
		return false
	if player.bus != &"SE":
		_fail("%s 未走 SE 总线: %s" % [label, player.bus], 11)
		return false
	if absf(player.volume_db) > 0.01:
		_fail("%s 播放音量不是原版名义音量: %.2f dB" % [label, player.volume_db], 12)
		return false
	return true


func _expect_silent(control: Control, label: String) -> bool:
	await _stop_all()
	_signal_host_button(control, "pressed")
	await process_frame
	var host := _ensure_host()
	if host == null:
		return false
	for child in host.get_children():
		if child is AudioStreamPlayer and child.playing:
			_fail("%s 在原版无 UguiButtonSe，不应播放音效: %s" % [label, child.stream.resource_path], 14)
			return false
	return true


func _expect_layering(control: Control) -> bool:
	var host := _ensure_host()
	if host == null:
		return false
	var button := control as BaseButton
	button.pressed.emit()
	button.pressed.emit()
	await process_frame
	var active := 0
	for child in host.get_children():
		if child is AudioStreamPlayer and child.playing and child.stream.resource_path == ENTER_PATH:
			active += 1
	if active != 2:
		_fail("原版 SoundPlayMode.Add 连续触发应叠加 2 个播放器，实际 %d 个" % active, 13)
		return false
	return true


func _fail(message: String, code: int) -> void:
	push_error(message)
	quit(code)


func _remove_test_settings() -> void:
	var absolute_path := ProjectSettings.globalize_path(TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(absolute_path)
