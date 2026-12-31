extends SceneTree
## 验证序章对白栏 8 个原版功能按钮、面板、真实存档与标题页继续旅途。

const StorySaveStore := preload("res://scripts/ui/story_save_store.gd")
const TEST_SAVE_DIR := "user://test_story_menu_saves"
const TEST_READ_HISTORY := "user://test_story_menu_read.cfg"
const TEST_SETTINGS := "user://test_story_menu_settings.cfg"
const BUTTON_NAMES: Array[StringName] = [
	&"FlowchartButton",
	&"LoadButton",
	&"SaveButton",
	&"AutoButton",
	&"SkipButton",
	&"HistoryButton",
	&"SysButton",
	&"CloseMenuButton",
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_prepare_test_environment()
	_cleanup_test_files()
	_write_test_settings()

	var story := _create_story()
	await process_frame
	await process_frame
	story.call("set_line_for_test", 7, true)

	_check_button_textures(story)
	await _check_auto_and_skip(story)
	_check_hide_ui(story)
	_check_plotmap(story)
	await _check_backlog(story)
	await _check_save_and_load(story)
	await _check_title_continue_and_settings_return(story)

	story.queue_free()
	await process_frame
	_cleanup_test_files()
	print(
		"[对白菜单测试] 8 按钮三态、自动/快进、隐藏界面、剧情导图、历史记录、"
		+ "真实存读档、演出内设置与标题页继续旅途均通过"
	)
	quit(0)


func _prepare_test_environment() -> void:
	OS.set_environment("LINGSUI_SAVE_DIR", TEST_SAVE_DIR)
	OS.set_environment("LINGSUI_READ_HISTORY_PATH", TEST_READ_HISTORY)
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS)


func _write_test_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("sliders", "MessageSpeedSlider", 1.0)
	config.set_value("sliders", "AutoSpeedSlider", 1.0)
	config.set_value("choices", "skip_mode", "read")
	config.set_value("choices", "voice_break_mode", "next")
	config.set_value("general", "language", "简体中文")
	var error := config.save(TEST_SETTINGS)
	if error != OK:
		_fail("测试设置写入失败: %d" % error, 2)


func _create_story() -> Control:
	var story := (
		load("res://scenes/story_screen.tscn") as PackedScene
	).instantiate() as Control
	story.set("auto_start", false)
	root.add_child(story)
	current_scene = story
	return story


func _check_button_textures(story: Control) -> void:
	for node_name in BUTTON_NAMES:
		var button := story.get_node("%" + String(node_name)) as TextureButton
		if button == null:
			_fail("缺少按钮 %s" % node_name, 3)
		if not button.texture_normal.resource_path.ends_with("_normal.png"):
			_fail("%s 普通态贴图错误: %s" % [node_name, button.texture_normal.resource_path], 4)
		if not button.texture_pressed.resource_path.ends_with("_click.png"):
			_fail("%s 点击态贴图错误: %s" % [node_name, button.texture_pressed.resource_path], 5)
		if button.focus_mode != Control.FOCUS_ALL:
			_fail("%s 未启用键盘焦点" % node_name, 6)
		if button.tooltip_text.is_empty():
			_fail("%s 缺少功能说明" % node_name, 7)


func _check_auto_and_skip(story: Control) -> void:
	var auto_button := story.get_node("%AutoButton") as TextureButton
	var skip_button := story.get_node("%SkipButton") as TextureButton

	auto_button.emit_signal("pressed")
	if (
		not bool(story.call("is_auto_mode_enabled"))
		or not auto_button.texture_normal.resource_path.ends_with("_confirm.png")
	):
		_fail("Auto 按钮未启用自动模式状态贴图", 8)
	auto_button.emit_signal("pressed")
	if (
		bool(story.call("is_auto_mode_enabled"))
		or not auto_button.texture_normal.resource_path.ends_with("_normal.png")
	):
		_fail("Auto 按钮再次点击未关闭自动模式", 9)

	skip_button.emit_signal("pressed")
	if (
		not bool(story.call("is_skip_mode_enabled"))
		or bool(story.call("is_auto_mode_enabled"))
		or not skip_button.texture_normal.resource_path.ends_with("_confirm.png")
	):
		_fail("Skip 按钮未启用快进或未与自动模式互斥", 10)
	skip_button.emit_signal("pressed")
	if bool(story.call("is_skip_mode_enabled")):
		_fail("Skip 按钮再次点击未关闭快进", 11)

	story.call("set_line_for_test", 0, true)
	skip_button.emit_signal("pressed")
	story.call("resume_after_test")
	story.call("_process", 0.1)
	if (
		bool(story.call("is_skip_mode_enabled"))
		or int(story.call("get_active_line")) != 0
	):
		_fail("“跳过已读”模式错误跳过了未读句", 12)
	await process_frame


func _check_hide_ui(story: Control) -> void:
	story.call("set_line_for_test", 4, true)
	(story.get_node("%CloseMenuButton") as TextureButton).emit_signal("pressed")
	if not bool(story.call("is_ui_hidden")):
		_fail("第 8 个按钮未隐藏界面", 13)
	if (story.get_node("%Dialog") as Control).visible:
		_fail("隐藏界面后对白栏仍可见", 14)

	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	story.call("_on_advance_gui_input", mouse)
	if bool(story.call("is_ui_hidden")) or int(story.call("get_active_line")) != 4:
		_fail("隐藏界面后点击未恢复界面或错误推进剧情", 15)


func _check_plotmap(story: Control) -> void:
	(story.get_node("%FlowchartButton") as TextureButton).emit_signal("pressed")
	var panel := story.call("get_runtime_panel", &"plotmap") as Control
	if not bool(story.call("is_overlay_open")) or panel == null or not panel.visible:
		_fail("剧情导图按钮未打开原版导图面板", 16)
	if not bool(panel.call("is_chapter_unlocked", &"L0")):
		_fail("当前“良·序章”节点未解锁", 17)
	if bool(panel.call("is_chapter_unlocked", &"L1")):
		_fail("尚未开放的“良·第一章”节点错误解锁", 18)
	var locked_button := panel.call("get_chapter_button", &"L1") as TextureButton
	if locked_button == null or locked_button.focus_mode != Control.FOCUS_NONE:
		_fail("锁定章节节点仍可操作", 19)
	(panel.get_node("%BackButton") as TextureButton).emit_signal("pressed")
	if bool(story.call("is_overlay_open")) or panel.visible:
		_fail("剧情导图返回按钮未关闭面板", 20)

	(story.get_node("%FlowchartButton") as TextureButton).emit_signal("pressed")
	var chapter_button := panel.call("get_chapter_button", &"L0") as TextureButton
	chapter_button.emit_signal("pressed")
	if bool(story.call("is_overlay_open")) or panel.visible:
		_fail("点击已解锁章节后未返回当前序章", 21)


func _check_backlog(story: Control) -> void:
	story.call("set_line_for_test", 8, true)
	(story.get_node("%HistoryButton") as TextureButton).emit_signal("pressed")
	var panel := story.call("get_runtime_panel", &"backlog") as Control
	if not bool(story.call("is_overlay_open")) or panel == null or not panel.visible:
		_fail("历史记录按钮未打开 BackLog 面板", 22)
	if int(panel.call("get_history_item_count")) != 9:
		_fail("历史记录条数错误: %s" % panel.call("get_history_item_count"), 23)
	if int(story.call("get_history_count")) != 9:
		_fail("序章历史数据未覆盖 L1 至当前句", 24)
	(panel.get_node("%BackButton") as TextureButton).emit_signal("pressed")
	if bool(story.call("is_overlay_open")) or panel.visible:
		_fail("历史记录返回按钮未关闭面板", 25)
	await process_frame


func _check_save_and_load(story: Control) -> void:
	story.call("set_line_for_test", 11, true)
	(story.get_node("%SaveButton") as TextureButton).emit_signal("pressed")
	await process_frame
	var panel := story.call("get_runtime_panel", &"save_load") as Control
	if (
		String(panel.get("mode")) != "save"
		or not bool(story.call("is_overlay_open"))
		or not panel.visible
	):
		_fail("存档按钮未打开保存面板", 26)
	if int(panel.call("get_visible_slot_indices").size()) != 4:
		_fail("存档面板不是每页 4 档", 27)
	var cards := panel.get("slot_cards") as Array
	(cards[2] as TextureButton).emit_signal("pressed")
	var saved := StorySaveStore.read_slot(2)
	if (
		saved.is_empty()
		or int(saved.get("line_index", -1)) != 11
		or String(saved.get("chapter_title", "")) != "良·序章"
		or String(saved.get("saved_at", "")).is_empty()
	):
		_fail("点击档位后未写入有效存档: %s" % str(saved), 28)
	if not bool(cards[2].get("has_data")):
		_fail("保存后面板档位未刷新", 29)

	(panel.get_node("%BackButton") as TextureButton).emit_signal("pressed")
	(story.get_node("%LoadButton") as TextureButton).emit_signal("pressed")
	if String(panel.get("mode")) != "load" or not panel.visible:
		_fail("读取按钮未打开读取面板", 30)
	cards = panel.get("slot_cards") as Array
	(cards[2] as TextureButton).emit_signal("pressed")
	if (
		int(story.call("get_active_line")) != 11
		or bool(story.call("is_auto_mode_enabled"))
		or bool(story.call("is_skip_mode_enabled"))
	):
		_fail("读取存档后未恢复到保存位置或未关闭自动模式", 31)

	panel.call("open", "save")
	await process_frame
	var page_buttons := panel.get("page_buttons") as Array
	(page_buttons[7] as TextureButton).emit_signal("pressed")
	var last_page_slots := panel.call("get_visible_slot_indices") as Array
	if last_page_slots != [28, 29, 30, 31]:
		_fail("第 8 页档位映射错误: %s" % str(last_page_slots), 32)
	(panel.get_node("%BackButton") as TextureButton).emit_signal("pressed")


func _check_title_continue_and_settings_return(story: Control) -> void:
	var title := (
		load("res://scenes/title_screen.tscn") as PackedScene
	).instantiate() as Control
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame

	var continue_button := title.get_node("%ContinueButton") as TextureButton
	continue_button.emit_signal("pressed")
	await process_frame
	var continue_screen := title.get_node("%ContinueScreen") as Control
	if not continue_screen.visible:
		_fail("标题页“继续旅途”未打开", 33)
	var card3 := continue_screen.get_node("%Card3Button") as TextureButton
	if not bool(card3.get_meta("has_save", false)):
		_fail("继续旅途未识别槽位 02 的真实存档", 34)
	card3.emit_signal("pressed")
	await process_frame
	await process_frame

	var loaded_story: Control
	for child in title.get_children():
		if (
			child is Control
			and child.get_script() != null
			and String(child.get_script().resource_path).ends_with("story_screen.gd")
		):
			loaded_story = child as Control
			break
	if loaded_story == null or int(loaded_story.call("get_active_line")) != 11:
		_fail("继续旅途未从存档槽位 02 恢复序章", 35)

	(loaded_story.get_node("%SysButton") as TextureButton).emit_signal("pressed")
	var settings := loaded_story.call("get_runtime_panel", &"settings") as Control
	if settings == null or not settings.visible:
		_fail("演出内系统按钮未打开原版设置页", 36)
	(settings.get_node("%TitleButton") as TextureButton).emit_signal("pressed")
	await process_frame
	await process_frame
	if (
		is_instance_valid(loaded_story)
		and not loaded_story.is_queued_for_deletion()
	):
		_fail("设置页“回到标题”未结束序章", 37)
	title.queue_free()
	await process_frame


func _cleanup_test_files() -> void:
	for slot in StorySaveStore.SLOT_COUNT:
		StorySaveStore.remove_slot(slot)
	var absolute_save_dir := ProjectSettings.globalize_path(TEST_SAVE_DIR)
	if DirAccess.dir_exists_absolute(absolute_save_dir):
		DirAccess.remove_absolute(absolute_save_dir)
	for path in [TEST_READ_HISTORY, TEST_SETTINGS]:
		var absolute := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)


func _fail(message: String, code: int) -> void:
	push_error("[对白菜单测试] " + message)
	quit(code)
