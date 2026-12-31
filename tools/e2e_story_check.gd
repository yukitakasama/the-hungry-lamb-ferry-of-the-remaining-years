extends SceneTree
## 真实窗口端到端检查：标题 → 序章视觉小说 → 8 个对白菜单按钮 → 返回标题。

const EXPECTED_LINE_COUNT := 299
const EXPECTED_END_SOURCE_LINE := 310
const EXPECTED_END_TEXT := "她小声应了，紧绷的肩背这才稍稍松下来。"
const StorySaveStore := preload("res://scripts/ui/story_save_store.gd")
const TEST_SAVE_DIR := "user://e2e_story_menu_saves"
const TEST_READ_HISTORY := "user://e2e_story_menu_read.cfg"
const TEST_SETTINGS := "user://e2e_story_menu_settings.cfg"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SAVE_DIR", TEST_SAVE_DIR)
	OS.set_environment("LINGSUI_READ_HISTORY_PATH", TEST_READ_HISTORY)
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS)
	_cleanup_test_files()
	var title := (load("res://scenes/title_screen.tscn") as PackedScene).instantiate() as Control
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame

	var bgm: AudioStreamPlayer = title.get("_title_bgm_player")
	var start_button := title.get_node("%StartButton") as TextureButton
	if bgm == null or not bgm.playing:
		_fail("标题 BGM 未开始播放", 2)
		return

	_click(start_button.get_global_rect().get_center())
	await process_frame
	await process_frame

	var story: Control
	for child in title.get_children():
		if (
			child is Control
			and child.get_script() != null
			and String(child.get_script().resource_path).ends_with("story_screen.gd")
		):
			story = child
			break
	if story == null or not story.visible:
		_fail("点击“从头开始”未进入序章视觉小说", 3)
		return
	if not bgm.stream_paused:
		_fail("进入序章视觉小说后标题 BGM 未暂停", 4)
		return
	if not bool(story.call("is_intro_playing")):
		_fail("点击“从头开始”后未启动序章入场动画", 31)
		return
	var intro := story.get_node("%IntroLayer") as Control
	if (
		intro == null
		or intro.call("get_title_text") != "同舟"
		or intro.call("get_year_text") != "1645年"
	):
		_fail("序章入场题名或年份错误", 32)
		return
	story.call("set_intro_time_for_test", 2.45)
	var intro_state: Dictionary = story.call("get_intro_timeline_state")
	if (
		float(intro_state.panel_reveal) < 0.98
		or float(intro_state.band_reveal) < 0.98
		or float(intro_state.text_alpha) < 0.98
	):
		_fail("序章入场完整停留帧状态错误", 33)
		return
	if int(story.call("get_line_count")) != EXPECTED_LINE_COUNT:
		_fail("章节行数错误: %s" % story.call("get_line_count"), 5)
		return
	if int(story.call("get_source_line")) != 1:
		_fail("进入章节后未从原文 L1 开始", 6)
		return
	story.call("set_line_for_test", EXPECTED_LINE_COUNT - 1, true)
	if (
		int(story.call("get_source_line")) != EXPECTED_END_SOURCE_LINE
		or story.call("get_visible_text") != EXPECTED_END_TEXT
	):
		_fail("游戏内容未准确截止到原文 L310", 30)
		return
	story.call("set_line_for_test", 0, true)
	if root.gui_get_focus_owner() != null:
		_fail("进入章节后仍保留标题页焦点: %s" % root.gui_get_focus_owner(), 7)
		return
	var initial_state: Dictionary = story.call("get_render_state_for_test")
	if not bool(initial_state.cg_visible) or bool(initial_state.background_visible):
		_fail("首句未按 CG 独占舞台显示", 8)
		return

	# 固定到已完成的首句，真实鼠标点击应推进到下一条非空原文。
	story.call("set_line_for_test", 0, true)
	story.call("resume_after_test")
	_click(Vector2(960, 300))
	await process_frame
	if int(story.call("get_source_line")) != 3:
		_fail("真实鼠标点击未推进到原文 L3", 9)
		return

	# 标题页焦点已释放，模拟键盘右方向键应能推进当前已完成语句。
	story.call("set_line_for_test", 1, true)
	story.call("resume_after_test")
	_send_action("ui_right")
	await process_frame
	await process_frame
	if int(story.call("get_source_line")) <= 3:
		_fail("键盘右方向键未推进 L3 后的剧情", 10)
		return

	var auto_button := story.get_node("%AutoButton") as TextureButton
	_click(auto_button.get_global_rect().get_center())
	await process_frame
	if not bool(story.get_meta("auto_mode_enabled", false)):
		_fail("真实鼠标点击未开启自动模式", 11)
		return
	_click(auto_button.get_global_rect().get_center())
	await process_frame
	if bool(story.get_meta("auto_mode_enabled", true)):
		_fail("再次点击未关闭自动模式", 12)
		return

	var skip_button := story.get_node("%SkipButton") as TextureButton
	_click(skip_button.get_global_rect().get_center())
	await process_frame
	if not bool(story.call("is_skip_mode_enabled")):
		_fail("真实鼠标点击未开启快进模式", 16)
		return
	_click(skip_button.get_global_rect().get_center())
	await process_frame
	if bool(story.call("is_skip_mode_enabled")):
		_fail("再次点击未关闭快进模式", 17)
		return

	story.call("set_line_for_test", 11, true)
	story.call("resume_after_test")
	var flowchart_button := story.get_node("%FlowchartButton") as TextureButton
	_click(flowchart_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	var plotmap := story.call("get_runtime_panel", &"plotmap") as Control
	if plotmap == null or not plotmap.visible:
		_fail("真实鼠标点击未打开剧情导图", 18)
		return
	_click((plotmap.get_node("%BackButton") as TextureButton).get_global_rect().get_center())
	await process_frame
	if bool(story.call("is_overlay_open")):
		_fail("剧情导图返回按钮未关闭面板", 19)
		return

	var history_button := story.get_node("%HistoryButton") as TextureButton
	_click(history_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	var backlog := story.call("get_runtime_panel", &"backlog") as Control
	if backlog == null or not backlog.visible:
		_fail("真实鼠标点击未打开历史记录", 20)
		return
	if int(backlog.call("get_history_item_count")) != 12:
		_fail("历史记录条目数错误: %s" % backlog.call("get_history_item_count"), 21)
		return
	_click((backlog.get_node("%BackButton") as TextureButton).get_global_rect().get_center())
	await process_frame

	var save_button := story.get_node("%SaveButton") as TextureButton
	_click(save_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	await process_frame
	var save_load := story.call("get_runtime_panel", &"save_load") as Control
	if save_load == null or not save_load.visible or String(save_load.get("mode")) != "save":
		_fail("真实鼠标点击未打开存档面板", 22)
		return
	var save_card := save_load.get_node("SlotLayer/SlotCard3") as TextureButton
	_click(save_card.get_global_rect().get_center())
	await process_frame
	await process_frame
	if not StorySaveStore.has_slot(2):
		_fail("点击存档卡片未写入槽位 02", 23)
		return
	_click((save_load.get_node("%BackButton") as TextureButton).get_global_rect().get_center())
	await process_frame

	story.call("set_line_for_test", 0, true)
	story.call("resume_after_test")
	var load_button := story.get_node("%LoadButton") as TextureButton
	_click(load_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	if not save_load.visible or String(save_load.get("mode")) != "load":
		_fail("真实鼠标点击未打开读取面板", 24)
		return
	var load_card := save_load.get_node("SlotLayer/SlotCard3") as TextureButton
	_click(load_card.get_global_rect().get_center())
	await process_frame
	await process_frame
	if int(story.call("get_active_line")) != 11 or bool(story.call("is_overlay_open")):
		_fail("真实读取槽位 02 未恢复保存位置", 25)
		return

	var sys_button := story.get_node("%SysButton") as TextureButton
	_click(sys_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	var story_settings := story.call("get_runtime_panel", &"settings") as Control
	if story_settings == null or not story_settings.visible:
		_fail("真实鼠标点击未打开演出内设置页", 26)
		return
	_click((story_settings.get_node("%BackButton") as TextureButton).get_global_rect().get_center())
	await process_frame
	await process_frame
	if bool(story.call("is_overlay_open")) or not story.visible:
		_fail("设置页返回后未继续序章", 27)
		return

	var close_button := story.get_node("%CloseMenuButton") as TextureButton
	var line_before_hide := int(story.call("get_active_line"))
	_click(close_button.get_global_rect().get_center())
	await process_frame
	if not bool(story.call("is_ui_hidden")):
		_fail("第 8 个按钮未隐藏界面", 13)
		return
	_click(Vector2(960, 300))
	await process_frame
	if (
		bool(story.call("is_ui_hidden"))
		or int(story.call("get_active_line")) != line_before_hide
	):
		_fail("隐藏界面后点击未恢复界面或错误推进剧情", 28)
		return

	_send_action("ui_cancel")
	await process_frame
	await process_frame
	if is_instance_valid(story) and not story.is_queued_for_deletion():
		_fail("Esc 未退出序章视觉小说", 29)
		return
	if bgm.stream_paused or not bgm.playing:
		_fail("退出章节后标题 BGM 未恢复", 14)
		return
	if root.gui_get_focus_owner() != start_button:
		_fail("退出章节后焦点未恢复到“从头开始”", 15)
		return

	_cleanup_test_files()
	print(
		"[真实序章 E2E] 标题入口、L310 截止边界、CG 独占、鼠标/键盘推进、"
		+ "8 个对白菜单按钮、真实存读档、隐藏恢复与 BGM/焦点恢复正常"
	)
	title.queue_free()
	await process_frame
	quit(0)


func _click(position: Vector2) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = position
	mouse.global_position = position
	mouse.pressed = true
	root.push_input(mouse, true)
	mouse = mouse.duplicate()
	mouse.pressed = false
	root.push_input(mouse, true)


func _send_action(action: StringName) -> void:
	var pressed := InputEventAction.new()
	pressed.action = action
	pressed.pressed = true
	Input.parse_input_event(pressed)
	var released := InputEventAction.new()
	released.action = action
	released.pressed = false
	Input.parse_input_event(released)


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
	push_error("[真实序章 E2E] " + message)
	quit(code)
