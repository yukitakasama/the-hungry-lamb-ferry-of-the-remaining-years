extends SceneTree
## 真实 OpenGL 窗口下端到端驱动独立复刻工程的全部界面并保存截图。

const CFG := "user://e2e_ui_check.cfg"

func _shot_dir() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../verification/real_window").simplify_path()


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String, code: int) -> bool:
	if cond:
		return true
	push_error("[UI E2E] " + msg)
	quit(code)
	return false


func _click(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	await process_frame
	for pressed in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = pos
		mouse.global_position = pos
		mouse.pressed = pressed
		root.push_input(mouse, true)
		await process_frame
	await process_frame
	await process_frame


func _send_cancel() -> void:
	var pressed := InputEventAction.new()
	pressed.action = "ui_cancel"
	pressed.pressed = true
	Input.parse_input_event(pressed)
	var released := InputEventAction.new()
	released.action = "ui_cancel"
	released.pressed = false
	Input.parse_input_event(released)
	await process_frame
	await process_frame


func _shot(shot_name: String) -> Image:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "%s/%s.png" % [_shot_dir(), shot_name]
	var error := image.save_png(path)
	print("[UI E2E] 截图 %s %s err=%d" % [path, str(image.get_size()), error])
	return image


func _hash_image(image: Image) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(image.get_data())
	return ctx.finish().hex_encode()


func _run() -> void:
	OS.set_environment("LINGSUI_SETTINGS_PATH", CFG)
	DirAccess.make_dir_recursive_absolute(_shot_dir())
	if FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))

	var packed: PackedScene = load("res://scenes/title_screen.tscn")
	var title := packed.instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame
	await create_timer(0.5).timeout
	print("[UI E2E] 窗口=%s 渲染器=%s" % [str(root.size), RenderingServer.get_video_adapter_name()])
	if not _check(root.size == Vector2i(1920, 1080), "窗口尺寸不是 1920x1080: %s" % str(root.size), 1):
		return

	var bgm: AudioStreamPlayer = title.get_node("TitleBgmPlayer")
	if not _check(title.visible and bgm.playing and bgm.bus == &"BGM" and not bgm.stream_paused, "标题页或标题 BGM 状态异常", 2):
		return
	await _shot("title")

	var continue_button: TextureButton = title.get_node("%ContinueButton")
	await _click(continue_button.get_global_rect().get_center())
	var cont: Control = title.get_node("%ContinueScreen")
	if not _check(cont.visible, "点击继续旅途未打开界面", 3):
		return
	await create_timer(0.15).timeout
	var page1_hash := _hash_image(await _shot("continue_page1"))
	for page in range(2, 9):
		var page_button: TextureButton = cont.get_node("Page%dButton" % page)
		await _click(page_button.get_global_rect().get_center())
		if not _check(cont.current_page == page, "点击页码 %d 后 current_page=%d" % [page, cont.current_page], 4):
			return
		for other in range(1, 9):
			var other_button: TextureButton = cont.get_node("Page%dButton" % other)
			if not _check(bool(other_button.get_meta("selected", false)) == (other == page), "页码 %d 点击后页码 %d 高亮状态错误" % [page, other], 5):
				return
		if page in [2, 5, 8]:
			var page_image := await _shot("continue_page%d" % page)
			if not _check(_hash_image(page_image) != page1_hash, "页码 %d 渲染结果与第 1 页完全相同" % page, 6):
				return

	var selected_slots: Array[int] = []
	cont.save_selected.connect(func(slot_index: int) -> void: selected_slots.append(slot_index))
	await _click(cont.get_node("%Card3Button").get_global_rect().get_center())
	if not _check(selected_slots == [30], "第 8 页第 3 张卡应返回存档位 30，实际 %s" % str(selected_slots), 7):
		return
	await _click(cont.get_node("%BackButton").get_global_rect().get_center())
	if not _check(not cont.visible and root.gui_get_focus_owner() == continue_button, "继续旅途关闭或焦点恢复失败", 8):
		return

	var extra_button: TextureButton = title.get_node("%ExtraButton")
	await _click(extra_button.get_global_rect().get_center())
	var extra: Control = title.get_node("%ExtraScreen")
	if not _check(extra.visible and bgm.stream_paused, "驻足回想未打开或标题 BGM 未暂停", 9):
		return
	await create_timer(0.15).timeout
	await _shot("extra_gallery")
	await _click(extra.get_node("%GalleryItem1Button").get_global_rect().get_center())
	if not _check(extra.selected_gallery_item == 0, "回想卡 1 未选中", 10):
		return
	await _click(extra.get_node("%AllGalleryButton").get_global_rect().get_center())
	if not _check(extra.selected_gallery_item == -2, "全部回想未触发", 11):
		return
	await _click(extra.get_node("%MusicSwitchButton").get_global_rect().get_center())
	if not _check(extra.current_view == "music" and extra.get_node("%MusicView").visible, "未切换到乐曲视图", 12):
		return
	await _click(extra.get_node("%MusicRow2Button").get_global_rect().get_center())
	var music_player: AudioStreamPlayer = extra.get_node("MusicPlayer")
	if not _check(extra.selected_music == 1 and music_player.playing and music_player.stream != null, "乐曲 2 未选中或未播放", 13):
		return
	await create_timer(0.15).timeout
	await _shot("extra_music")
	await _click(extra.get_node("%MusicBackButton").get_global_rect().get_center())
	if not _check(not extra.visible and not music_player.playing and not bgm.stream_paused, "关闭驻足回想后状态异常", 14):
		return
	if not _check(root.gui_get_focus_owner() == extra_button, "驻足回想关闭后焦点未恢复", 15):
		return

	var sys_button: TextureButton = title.get_node("%SysButton")
	await _click(sys_button.get_global_rect().get_center())
	var settings: Control = title.get_node("%SettingsScreen")
	if not _check(settings.visible, "设置页未打开", 16):
		return
	if not _check(root.gui_get_focus_owner() == settings.get_node("%BackButton"), "设置页默认焦点不在返回", 17):
		return
	await create_timer(0.15).timeout
	await _shot("settings")

	var master_slider: Control = settings.get_node("%MasterVolumeSlider")
	var slider_rect := master_slider.get_global_rect()
	var click_x := slider_rect.position.x + 14.5 + 0.3 * 448.0
	await _click(Vector2(click_x, slider_rect.position.y + slider_rect.size.y * 0.5))
	var master_value: float = settings.call("get_slider_value", "MasterVolumeSlider")
	if not _check(absf(master_value - 0.3) < 0.02, "Master 音量滑块点击后值应约为 0.3，实际 %.3f" % master_value, 18):
		return
	var master_bus := AudioServer.get_bus_index("Master")
	var master_db := AudioServer.get_bus_volume_db(master_bus)
	if not _check(absf(master_db - linear_to_db(master_value)) < 0.2, "Master 总线音量未联动: %.2f dB" % master_db, 19):
		return

	await _click(settings.get_node("%SkipAllButton").get_global_rect().get_center())
	if not _check(settings.call("get_skip_mode") == "all", "跳过模式未切换为 all", 20):
		return
	await _click(settings.get_node("%VoiceClickButton").get_global_rect().get_center())
	if not _check(settings.call("get_voice_break_mode") == "click", "语音中断模式未切换为 click", 21):
		return
	await _click(settings.get_node("%LanguageNextButton").get_global_rect().get_center())
	if not _check(settings.call("get_language") == "繁體中文", "语言未切换为繁體中文", 22):
		return

	await _click(settings.get_node("%TitleButton").get_global_rect().get_center())
	if not _check(not settings.visible and root.gui_get_focus_owner() == title.get_node("%StartButton"), "回到标题未关闭设置页或焦点错误", 23):
		return
	var config := ConfigFile.new()
	if not _check(config.load(CFG) == OK, "设置未写入 user://e2e_ui_check.cfg", 24):
		return
	if not _check(
		String(config.get_value("choices", "skip_mode", "")) == "all"
		and String(config.get_value("general", "language", "")) == "繁體中文",
		"设置落盘内容不正确",
		25
	):
		return

	await _click(sys_button.get_global_rect().get_center())
	if not _check(settings.visible, "再次打开设置页失败", 26):
		return
	if not _check(
		settings.call("get_skip_mode") == "all"
		and settings.call("get_voice_break_mode") == "click"
		and settings.call("get_language") == "繁體中文"
		and absf(float(settings.call("get_slider_value", "MasterVolumeSlider")) - master_value) < 0.001,
		"设置重新打开后未恢复已保存值",
		27
	):
		return
	await _click(settings.get_node("%ResetButton").get_global_rect().get_center())
	if not _check(
		settings.call("get_skip_mode") == "read"
		and settings.call("get_language") == "简体中文"
		and absf(float(settings.call("get_slider_value", "MasterVolumeSlider")) - 1.0) < 0.02,
		"重置选项未恢复默认值",
		28
	):
		return
	await _click(settings.get_node("%BackButton").get_global_rect().get_center())
	if not _check(not settings.visible and root.gui_get_focus_owner() == sys_button, "设置页返回或焦点恢复失败", 29):
		return

	var exit_button: TextureButton = title.get_node("%ExitButton")
	await _click(exit_button.get_global_rect().get_center())
	var confirmation: Control = title.get_node("%ExitConfirmation")
	if not _check(confirmation.visible, "退出确认弹窗未弹出", 30):
		return
	await create_timer(0.15).timeout
	await _shot("exit_confirmation")
	await _click(confirmation.get_node("%CancelButton").get_global_rect().get_center())
	if not _check(not confirmation.visible and title.visible and root.gui_get_focus_owner() == exit_button, "取消退出或焦点恢复失败", 31):
		return

	var start_button: TextureButton = title.get_node("%StartButton")
	await _click(start_button.get_global_rect().get_center())
	var story: Control
	for child in title.get_children():
		if child is Control and child.get_script() != null and String(child.get_script().resource_path).ends_with("story_screen.gd"):
			story = child
			break
	if not _check(story != null and story.visible and bgm.stream_paused, "从头开始未进入《良序章》演出或未暂停 BGM", 32):
		return
	await create_timer(0.15).timeout
	await _shot("story_start")
	await _send_cancel()
	await create_timer(0.1).timeout
	if not _check(not is_instance_valid(story) or story.is_queued_for_deletion(), "Esc 未退出《良序章》返回标题", 33):
		return
	if not _check(not bgm.stream_paused and root.gui_get_focus_owner() == start_button, "退出演出后 BGM 或焦点未恢复", 34):
		return

	var modal: Control = title.get_node("%Modal")
	await _click(title.get_node("%LoadButton").get_global_rect().get_center())
	if not _check(modal.visible and title.get_node("%ModalTitle").text == "思绪整理", "思绪整理占位弹窗未打开", 35):
		return
	await create_timer(0.15).timeout
	await _shot("placeholder")
	await _send_cancel()
	if not _check(not modal.visible, "Esc 未关闭占位弹窗", 36):
		return

	if FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	print("[UI E2E] 真实窗口全部界面与交互检查通过")
	title.queue_free()
	await process_frame
	quit(0)
