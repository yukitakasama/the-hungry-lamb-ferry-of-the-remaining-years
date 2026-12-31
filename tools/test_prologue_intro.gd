extends SceneTree
## Headless regression for the prologue intro layer and its timeline.

const SETTINGS_PATH := "user://test_prologue_intro.cfg"
const READ_HISTORY_PATH := "user://test_prologue_intro_read.cfg"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SETTINGS_PATH", SETTINGS_PATH)
	OS.set_environment("LINGSUI_READ_HISTORY_PATH", READ_HISTORY_PATH)
	var packed := load("res://scenes/story_screen.tscn") as PackedScene
	if packed == null:
		_fail("无法加载 story_screen.tscn", 2)
		return
	var story := packed.instantiate() as Control
	story.set("auto_start", false)
	root.add_child(story)
	current_scene = story
	await process_frame
	await process_frame

	var intro := story.get_node("%IntroLayer") as Control
	if intro == null:
		_fail("序章场景缺少 IntroLayer", 3)
		return
	if bool(story.call("is_intro_playing")):
		_fail("直接实例化序章场景时不应自动播放入场", 4)
		return
	if intro.call("get_title_text") != "同舟":
		_fail("章节题名不是“同舟”", 5)
		return
	if intro.call("get_year_text") != "1645年":
		_fail("年份不是“1645年”", 6)
		return
	if (
		not String(intro.call("get_chapter_label_text")).contains("良")
		or not String(intro.call("get_prologue_label_text")).contains("序章")
	):
		_fail("“良 / 序章”题签缺失", 7)
		return
	if intro.call("get_character_texture_size") != Vector2(1920, 1080):
		_fail("右侧人物附件尺寸不是 1920x1080", 8)
		return

	var panel := intro.get_node("%CharacterPanel") as TextureRect
	var band := intro.get_node("%InkBand") as ColorRect
	if panel.material == null or not panel.material is ShaderMaterial:
		_fail("右侧人物层未挂载 ShaderMaterial", 9)
		return
	if band.material == null or not band.material is ShaderMaterial:
		_fail("左侧墨纹横带未挂载 ShaderMaterial", 10)
		return
	var panel_shader := panel.material as ShaderMaterial
	var panel_shader_text := FileAccess.get_file_as_string(panel_shader.shader.resource_path)
	if (
		panel_shader_text.contains("edge_noise")
		or panel_shader_text.contains("dissolve")
		or panel_shader_text.contains("sin(vertical")
	):
		_fail("右侧人物画幅仍包含水波边缘或噪声溶解", 21)
		return

	story.call("open_with_intro")
	await process_frame
	if not bool(story.call("is_intro_playing")) or not intro.visible:
		_fail("open_with_intro 未启动入场层", 11)
		return

	story.call("set_intro_time_for_test", 0.0)
	var start_state: Dictionary = story.call("get_intro_timeline_state")
	if float(start_state.panel_reveal) > 0.01 or float(start_state.band_reveal) > 0.01:
		_fail("入场 0 秒时画面未从黑场开始", 12)
		return

	story.call("set_intro_time_for_test", 0.52)
	var panel_state: Dictionary = story.call("get_intro_timeline_state")
	if float(panel_state.panel_reveal) < 0.75 or float(panel_state.band_reveal) <= 0.01:
		_fail("人物与墨纹横带未按时间轴渐显", 13)
		return

	story.call("set_intro_time_for_test", 1.78)
	var title_state: Dictionary = story.call("get_intro_timeline_state")
	if (
		absf(float(title_state.text_x)) > 2.0
		or float(title_state.text_alpha) < 0.98
		or float(title_state.band_reveal) < 0.98
	):
		_fail("题名与年份未在 1.78 秒滑入到位", 14)
		return

	story.call("set_intro_time_for_test", 1.76)
	var glow_state: Dictionary = story.call("get_intro_timeline_state")
	if float(glow_state.glow_alpha) < 0.45:
		_fail("题名高光峰值未触发", 15)
		return

	story.call("set_intro_time_for_test", 4.72)
	var fade_state: Dictionary = story.call("get_intro_timeline_state")
	if float(fade_state.overlay_alpha) >= 0.98 or float(fade_state.overlay_alpha) <= 0.0:
		_fail("结尾未执行淡入序章舞台", 16)
		return

	story.call("finish_intro_for_test")
	await process_frame
	if intro.visible or bool(story.call("is_intro_playing")):
		_fail("结束入场后遮罩未关闭", 17)
		return

	story.call("open")
	await process_frame
	if intro.visible or bool(story.call("is_intro_playing")):
		_fail("普通 open() 不应播放入场，继续旅途路径被误改", 18)
		return

	var close_count := [0]
	story.connect("close_requested", func() -> void: close_count[0] += 1)
	story.call("open_with_intro")
	await process_frame
	intro.set("_elapsed", 5.199)
	await process_frame
	await process_frame
	if intro.visible or bool(story.call("is_intro_playing")) or not bool(story.get("_playing")):
		_fail("入场自然结束后未恢复序章正文播放", 19)
		return
	_send_action("ui_cancel")
	await process_frame
	await process_frame
	if close_count[0] != 1 or intro.visible:
		_fail("入场结束后 Esc 未退出序章", 20)
		return

	print("[序章入场] 题名、年份、人物图、Shader、时间轴、淡出、读档旁路与 Esc 退出均通过")
	story.queue_free()
	quit(0)


func _send_action(action: StringName) -> void:
	var pressed := InputEventAction.new()
	pressed.action = action
	pressed.pressed = true
	Input.parse_input_event(pressed)
	var released := InputEventAction.new()
	released.action = action
	released.pressed = false
	Input.parse_input_event(released)


func _fail(message: String, code: int) -> void:
	push_error("[序章入场] %s" % message)
	quit(code)
