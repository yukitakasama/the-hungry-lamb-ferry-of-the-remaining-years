extends SceneTree
## 验证序章第一版视觉小说的数据、逐句推进、画面互斥与原对话栏几何。

const EXPECTED_LINE_COUNT := 299
const EXPECTED_END_SOURCE_LINE := 310
const EXPECTED_END_TEXT := "她小声应了，紧绷的肩背这才稍稍松下来。"
const EXPECTED_SPRITE_RECT := Rect2(598.515, 184.0, 722.97, 1566.0)
const BUTTON_NAMES: Array[String] = [
	"FlowchartButton",
	"LoadButton",
	"SaveButton",
	"AutoButton",
	"SkipButton",
	"HistoryButton",
	"SysButton",
	"CloseMenuButton",
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SAVE_DIR", "user://test_story_ui_saves")
	OS.set_environment("LINGSUI_READ_HISTORY_PATH", "user://test_story_ui_read.cfg")
	var packed := load("res://scenes/story_screen.tscn") as PackedScene
	if packed == null:
		_fail("无法加载 story_screen.tscn", 2)
		return
	var story := packed.instantiate() as Control
	story.set("auto_start", false)
	story.set("auto_finish", false)
	root.add_child(story)
	current_scene = story
	await process_frame
	await process_frame

	if int(story.call("get_line_count")) != EXPECTED_LINE_COUNT:
		_fail("章节行数错误: %s" % story.call("get_line_count"), 3)
		return
	var chapter_text := FileAccess.get_file_as_string(
		"res://assets/ui/story/prologue/chapter.json"
	)
	if chapter_text.contains("\"character\": \"良\""):
		_fail("运行章节仍包含良立绘", 35)
		return
	var chapter_data: Dictionary = JSON.parse_string(chapter_text)
	var s11_cg_count := 0
	var kept_earlier_cg54_2 := false
	var kept_earlier_cg54_3 := false
	for entry in chapter_data.get("lines", []):
		var source_line := int(entry.get("line", 0))
		var visual: Dictionary = entry.get("visual", {})
		var source_path := String(visual.get("source_path", ""))
		if source_line >= 171 and source_line <= 177:
			if source_path != "剧情&CG/cg54/cg54_1_系香囊.png":
				_fail("S11 L%d 未使用新 CG: %s" % [source_line, source_path], 52)
				return
			s11_cg_count += 1
		elif source_line == 17 and source_path == "剧情&CG/cg54/cg54_2.png":
			kept_earlier_cg54_2 = true
		elif source_line == 68 and source_path == "剧情&CG/cg54/cg54_3.png":
			kept_earlier_cg54_3 = true
	if (
		s11_cg_count != 6
		or not kept_earlier_cg54_2
		or not kept_earlier_cg54_3
	):
		_fail(
			"S11 CG 替换范围或其他 cg54 镜头异常: s11=%d earlier2=%s earlier3=%s"
			% [s11_cg_count, kept_earlier_cg54_2, kept_earlier_cg54_3],
			53
		)
		return
	_check_original_dialog_geometry(story)

	story.call("set_line_for_test", EXPECTED_LINE_COUNT - 1, true)
	if (
		int(story.call("get_source_line")) != EXPECTED_END_SOURCE_LINE
		or story.call("get_visible_text") != EXPECTED_END_TEXT
	):
		_fail(
			"游戏内容未准确截止到原文 L%d: L%s %s"
			% [
				EXPECTED_END_SOURCE_LINE,
				story.call("get_source_line"),
				story.call("get_visible_text"),
			],
			34
		)
		return

	var longest_index := _find_longest_text_index(story)
	story.call("set_line_for_test", longest_index, true)
	await process_frame
	var message_label := story.get_node("%MessageText") as Label
	var waiting_icon := story.get_node("%WaitingIcon") as TextureRect
	if message_label.autowrap_mode != TextServer.AUTOWRAP_WORD_SMART:
		_fail("对白未启用智能自动换行", 30)
		return
	if (
		message_label.get_line_count() < 2
		or message_label.get_visible_line_count() != message_label.get_line_count()
	):
		_fail(
			"最长对白未完整换行显示: lines=%d visible=%d"
			% [message_label.get_line_count(), message_label.get_visible_line_count()],
			31
		)
		return
	if waiting_icon.position.y <= message_label.position.y + 20.0:
		_fail("多行文本的麦穗未落在最后一行", 38)
		return

	story.call("set_line_for_test", 0, true)
	if (
		story.call("get_visible_text") != "序章"
		or int(story.call("get_source_line")) != 1
		or story.call("get_current_shot") != "S00"
	):
		_fail("首句不是序章 L1《序章》", 4)
		return
	var speaker_label := story.get_node("%SpeakerName") as Label
	if speaker_label.visible or not waiting_icon.visible:
		_fail("旁白未隐藏角色名或未显示句末麦穗", 39)
		return
	var waiting_rect := waiting_icon.get_global_rect()
	if (
		waiting_rect.position.x <= message_label.position.x + 40.0
		or waiting_rect.position.x >= 1908.0
		or waiting_rect.position.y < message_label.position.y
		or waiting_rect.end.y > message_label.position.y + message_label.size.y
	):
		_fail("首句麦穗未紧随正文末尾: %s" % waiting_rect, 40)
		return
	story.call("set_wheat_phase_for_test", 0.0)
	var bright_wheat := waiting_icon.modulate
	story.call("set_wheat_phase_for_test", 0.5)
	var dim_wheat := waiting_icon.modulate
	if (
		bright_wheat.get_luminance() <= dim_wheat.get_luminance() + 0.2
		or bright_wheat.a <= dim_wheat.a + 0.2
	):
		_fail(
			"麦穗亮暗动画相位无效: bright=%s dim=%s"
			% [bright_wheat, dim_wheat],
			41
		)
		return
	story.call("set_wheat_phase_for_test", 0.0)
	var initial_state: Dictionary = story.call("get_render_state_for_test")
	if (
		not bool(initial_state.cg_visible)
		or bool(initial_state.background_visible)
		or bool(initial_state.sprite_layer_visible)
	):
		_fail("首句未按 CG 独占画面显示: %s" % initial_state, 5)
		return

	var saw_sprites_on_background := false
	var saw_solo_sprite := false
	var saw_cg_without_sprite := false
	var saw_item_overlay := false
	for index in EXPECTED_LINE_COUNT:
		story.call("set_line_for_test", index, true)
		var text := String(story.call("get_visible_text"))
		var current_speaker := String(story.call("get_current_speaker"))
		if text.is_empty() or text != String(story.call("get_full_text")):
			_fail("第 %d 个节点的完成态文本错误" % index, 6)
			return
		if current_speaker.is_empty():
			if text.begins_with("（") and text.ends_with("）"):
				_fail("第 %d 个旁白节点仍带外层括号: %s" % [index, text], 54)
				return
		elif not (text.begins_with("「") and text.ends_with("」")):
			_fail("第 %d 个角色台词未使用「」: %s" % [index, text], 55)
			return
		if (
			speaker_label.text != current_speaker
			or speaker_label.visible != not current_speaker.is_empty()
			or not waiting_icon.visible
		):
			_fail(
				"第 %d 个节点角色名或句末麦穗状态错误: speaker=%s"
				% [index, current_speaker],
				42
			)
			return
		if (
			message_label.get_visible_line_count()
			!= message_label.get_line_count()
		):
			_fail(
				"第 %d 个节点存在被裁切文本: lines=%d visible=%d"
				% [
					index,
					message_label.get_line_count(),
					message_label.get_visible_line_count(),
				],
				32
			)
			return
		var fitted_font_size := message_label.get_theme_font_size("font_size")
		if fitted_font_size < 28 or fitted_font_size > 34:
			_fail(
				"第 %d 个节点正文字号超出 28-34: %d"
				% [index, fitted_font_size],
				56
			)
			return
		var state: Dictionary = story.call("get_render_state_for_test")
		var kind := String(story.call("get_current_visual_kind"))
		var has_sprite := (
			bool(state.left_sprite_visible)
			or bool(state.right_sprite_visible)
			or bool(state.sprite_layer_visible)
		)
		if kind == "CG":
			if bool(state.background_visible) or has_sprite:
				_fail("CG 与背景/立绘同时出现，节点=%d" % index, 7)
				return
			saw_cg_without_sprite = true
		elif kind == "背景":
			if not bool(state.background_visible) or bool(state.cg_visible):
				_fail("背景节点图层状态错误，节点=%d" % index, 8)
				return
			if has_sprite and not bool(state.background_visible):
				_fail("立绘未位于背景图片上方，节点=%d" % index, 9)
				return
		else:
			_fail("未知主画面类型: %s" % kind, 10)
			return
		if has_sprite:
			saw_sprites_on_background = true
		if bool(state.left_sprite_visible) and bool(state.right_sprite_visible):
			_fail("当前章节不应同时显示两个角色立绘，节点=%d" % index, 36)
			return
		if bool(state.right_sprite_visible):
			saw_solo_sprite = true
		if bool(state.item_visible):
			saw_item_overlay = true
			if has_sprite:
				_fail("物品卡面与角色立绘同时出现，节点=%d" % index, 50)
				return

	if not saw_sprites_on_background or not saw_solo_sprite:
		_fail("没有覆盖到背景上的单人立绘节点", 11)
		return
	if not saw_cg_without_sprite or not saw_item_overlay:
		_fail("没有覆盖到独立 CG 或物品卡面节点", 12)
		return

	var line_23_index := _find_source_line(story, 23)
	story.call("set_line_for_test", line_23_index, true)
	var state_23: Dictionary = story.call("get_render_state_for_test")
	if (
		story.call("get_current_visual_kind") != "背景"
		or bool(state_23.left_sprite_visible)
		or not bool(state_23.right_sprite_visible)
	):
		_fail("L23 应显示背景与满穗单人立绘", 13)
		return
	if (
		not speaker_label.visible
		or speaker_label.text != "良"
		or story.call("get_visible_text") != "「……今天吗？」"
		or not waiting_icon.visible
	):
		_fail(
			"L23 角色台词未独立显示角色名与正文: speaker=%s text=%s"
			% [speaker_label.text, story.call("get_visible_text")],
			43
		)
		return
	var sprite := story.get_node("%RightSprite") as TextureRect
	if not _rect_approx(sprite.get_global_rect(), EXPECTED_SPRITE_RECT):
		_fail(
			"满穗立绘尺寸、垂直位置或单人水平居中错误: %s"
			% sprite.get_global_rect(),
			37
		)
		return

	var line_53_index := _find_source_line(story, 53)
	story.call("set_line_for_test", line_53_index, true)
	var state_53: Dictionary = story.call("get_render_state_for_test")
	if (
		story.call("get_current_visual_kind") != "CG"
		or not bool(state_53.cg_visible)
		or bool(state_53.left_sprite_visible)
		or bool(state_53.right_sprite_visible)
	):
		_fail("L53 应切到 CG 并隐藏全部立绘", 14)
		return

	var line_82_index := _find_source_line(story, 82)
	story.call("set_line_for_test", line_82_index, true)
	if story.call("get_visible_text") != "满穗牵着我的手下了船。":
		_fail("L82 未使用最新版脚本正文", 48)
		return

	var line_111_index := _find_source_line(story, 111)
	story.call("set_line_for_test", line_111_index, true)
	if (
		story.call("get_visible_text")
		!= "满穗走在我身侧，依旧是牵着我的手，她的脚步比平时慢了不少。"
	):
		_fail("L111 未使用最新版脚本正文", 49)
		return

	var line_136_index := _find_source_line(story, 136)
	story.call("set_line_for_test", line_136_index, true)
	var state_136: Dictionary = story.call("get_render_state_for_test")
	if (
		story.call("get_current_visual_kind") != "背景"
		or not bool(state_136.background_visible)
		or bool(state_136.cg_visible)
		or bool(state_136.sprite_layer_visible)
		or not bool(state_136.item_visible)
	):
		_fail("L136 应显示杂货铺背景、透明香囊叠层且隐藏立绘", 15)
		return

	var line_144_index := _find_source_line(story, 144)
	story.call("set_line_for_test", line_144_index, true)
	var state_144: Dictionary = story.call("get_render_state_for_test")
	if not bool(state_144.item_visible) or not bool(state_144.background_visible):
		_fail("L144 应在成品集市背景上显示透明香囊叠层", 29)
		return

	var line_150_index := _find_source_line(story, 150)
	story.call("set_line_for_test", line_150_index, true)
	var state_150: Dictionary = story.call("get_render_state_for_test")
	var item_card := story.get_node("%ItemCard") as TextureRect
	if (
		not bool(state_150.item_visible)
		or bool(state_150.sprite_layer_visible)
		or bool(state_150.left_sprite_visible)
		or bool(state_150.right_sprite_visible)
		or item_card.texture == null
		or item_card.texture.get_size() != Vector2(640.0, 640.0)
	):
		_fail(
			"L150 应独占显示 640×640 旧香囊并隐藏满穗立绘: %s" % state_150,
			51
		)
		return

	await _check_sprite_fade_transition(story)
	await _check_scene_fade_transition(story, 16, 17, "CG")
	await _check_scene_fade_transition(story, 21, 22, "背景")
	story.call("set_line_for_test", 0, true, false)

	story.call("set_char_interval_for_test", 1.0)
	story.call("set_line_for_test", 0, false)
	story.call("resume_after_test")
	story.call("_process", 0.05)
	var partial := String(story.call("get_visible_text"))
	if partial.is_empty() or partial.length() >= "序章".length():
		_fail("逐字显示未从首句前缀开始: %s" % partial, 16)
		return
	if waiting_icon.visible:
		_fail("逐字显示未完成时提前显示了句末麦穗", 44)
		return
	story.call("advance")
	if story.call("get_visible_text") != "序章":
		_fail("首次点击未补全当前句", 17)
		return
	if not waiting_icon.visible:
		_fail("补全当前句后未显示句末麦穗", 45)
		return
	story.call("set_wheat_phase_for_test", 0.0)
	var process_bright := waiting_icon.modulate
	story.call("_process", 0.55)
	var process_dim := waiting_icon.modulate
	if process_bright.get_luminance() <= process_dim.get_luminance() + 0.2:
		_fail("演出循环未驱动麦穗亮暗交替", 47)
		return
	story.call("advance")
	if int(story.call("get_source_line")) != 3:
		_fail("再次点击未推进到下一条非空原文 L3", 18)
		return

	var actions: Array[StringName] = []
	story.menu_action_requested.connect(
		func(action: StringName) -> void: actions.append(action)
	)
	for button_name in [
		"AutoButton",
		"SkipButton",
		"CloseMenuButton",
	]:
		var button := story.get_node("%" + button_name) as TextureButton
		button.emit_signal("pressed")
	var expected_actions: Array[StringName] = [
		&"auto",
		&"skip",
		&"hide_ui",
	]
	if actions != expected_actions:
		_fail("对白菜单按钮信号顺序错误: %s" % str(actions), 19)
		return
	if (
		bool(story.get_meta("auto_mode_enabled", true))
		or not bool(story.get_meta("skip_mode_enabled", false))
		or not bool(story.call("is_ui_hidden"))
	):
		_fail("自动/快进互斥或隐藏界面未生效", 20)
		return

	var close_count := [0]
	story.close_requested.connect(func() -> void: close_count[0] += 1)
	story.call("set_line_for_test", EXPECTED_LINE_COUNT - 1, true)
	story.call("resume_after_test")
	story.call("advance")
	if close_count[0] != 1 or not bool(story.call("is_finished")):
		_fail("末句后未完成章节并请求返回标题", 21)
		return

	print(
		"[演出测试] 最新版脚本 299 句（截止 L310）、角色名/旁白分栏、动态句末麦穗、"
		+ "满穗固定尺寸与垂直位置、单人居中、无良立绘、CG 互斥、物品叠层、"
		+ "立绘淡出淡入、场景/CG 黑场转场、34/38 号字体、逐句推进、"
		+ "原对话栏、按钮三态与结束关闭均通过"
	)
	story.queue_free()
	quit(0)


func _check_original_dialog_geometry(story: Control) -> void:
	var dialog_bg := story.get_node("Dialog/DialogBackground") as TextureRect
	var speaker := story.get_node("%SpeakerName") as Label
	var message := story.get_node("%MessageText") as Label
	var waiting := story.get_node("%WaitingIcon") as TextureRect
	var menu_buttons := story.get_node("Dialog/MenuButtons") as Control
	if not _rect_approx(dialog_bg.get_global_rect(), Rect2(0, 652, 1920, 428)):
		_fail("对话框背景矩形已偏离原版: %s" % dialog_bg.get_global_rect(), 22)
	if not _rect_approx(speaker.get_global_rect(), Rect2(201.1, 801, 800, 55)):
		_fail("角色名区域错误: %s" % speaker.get_global_rect(), 23)
	if not _rect_approx(message.get_global_rect(), Rect2(201.1, 868, 1608.54, 128)):
		_fail("旁白/台词正文区域错误: %s" % message.get_global_rect(), 24)
	if not waiting.size.is_equal_approx(Vector2(29.4, 28)):
		_fail("句末麦穗尺寸错误: %s" % waiting.size, 46)
	var font := message.get_theme_font("font") as FontVariation
	var speaker_font := speaker.get_theme_font("font") as FontVariation
	if (
		font == null
		or font.spacing_glyph != 2
		or message.get_theme_font_size("font_size") != 34
		or speaker_font == null
		or speaker_font.spacing_glyph != 2
		or speaker_font.base_font == null
		or speaker_font.base_font.resource_path
			!= "res://assets/ui/story/fonts/source_han_serif_cn_bold.otf"
		or speaker.get_theme_font_size("font_size") != 38
	):
		_fail("角色名或正文的字体规格错误", 25)
	if (
		not _rect_approx(Rect2(menu_buttons.position, menu_buttons.size), Rect2(963, 994.5, 638, 57))
		or not menu_buttons.scale.is_equal_approx(Vector2(1.5, 1.5))
	):
		_fail("8 按钮容器规格已偏离原版", 26)
	var expected_x: Array[float] = [0, 82, 164, 246, 328, 410, 492, 574]
	for index in BUTTON_NAMES.size():
		var button := story.get_node("%" + BUTTON_NAMES[index]) as TextureButton
		if (
			not button.position.is_equal_approx(Vector2(expected_x[index], 0))
			or not button.size.is_equal_approx(Vector2(64, 57))
		):
			_fail("%s 几何错误" % BUTTON_NAMES[index], 27)
		if (
			not button.texture_pressed.resource_path.ends_with("_click.png")
			or button.focus_mode != Control.FOCUS_ALL
		):
			_fail("%s 未恢复原版点击态或键盘焦点" % BUTTON_NAMES[index], 33)


func _find_source_line(story: Control, source_line: int) -> int:
	for index in int(story.call("get_line_count")):
		story.call("set_line_for_test", index, true)
		if int(story.call("get_source_line")) == source_line:
			return index
	_fail("未找到原文 L%d" % source_line, 28)
	return 0


func _check_sprite_fade_transition(story: Control) -> void:
	var from_index := _find_source_line(story, 31)
	var to_index := _find_source_line(story, 32)
	story.call("set_line_for_test", from_index, true, false)
	var right_sprite := story.get_node("%RightSprite") as TextureRect
	var old_path := right_sprite.texture.resource_path if right_sprite.texture != null else ""
	story.call("set_line_for_test", to_index, true, true)
	var immediate_state: Dictionary = story.call("get_transition_state_for_test")
	if (
		String(immediate_state.scene_phase) != ""
		or bool(immediate_state.sprite_tween_active) == false
	):
		_fail("同背景表情切换未走立绘淡出淡入: %s" % immediate_state, 57)
		return
	await create_timer(0.10).timeout
	await process_frame
	var fade_out_state: Dictionary = story.call("get_transition_state_for_test")
	if (
		float(fade_out_state.sprite_layer_alpha) >= 0.98
		or float(fade_out_state.sprite_layer_alpha) <= 0.0
		or right_sprite.texture == null
		or right_sprite.texture.resource_path != old_path
	):
		_fail("立绘淡出阶段状态错误: %s" % fade_out_state, 58)
		return
	await create_timer(0.10).timeout
	await process_frame
	var new_path := right_sprite.texture.resource_path if right_sprite.texture != null else ""
	var fade_in_state: Dictionary = story.call("get_transition_state_for_test")
	if (
		new_path == old_path
		or float(fade_in_state.sprite_layer_alpha) >= 0.98
		or not bool(fade_in_state.sprite_tween_active)
	):
		_fail("立绘未在淡出后切换表情并淡入: %s" % fade_in_state, 59)
		return
	await create_timer(0.26).timeout
	await process_frame
	var finished_state: Dictionary = story.call("get_transition_state_for_test")
	if (
		absf(float(finished_state.sprite_layer_alpha) - 1.0) > 0.01
		or bool(finished_state.sprite_tween_active)
	):
		_fail("立绘淡入未完整结束: %s" % finished_state, 60)


func _check_scene_fade_transition(
	story: Control,
	from_source_line: int,
	to_source_line: int,
	label: String
) -> void:
	var from_index := _find_source_line(story, from_source_line)
	var to_index := _find_source_line(story, to_source_line)
	story.call("set_line_for_test", from_index, true, false)
	var cg_layer := story.get_node("%CgLayer") as TextureRect
	var background := story.get_node("%Background") as TextureRect
	var before_visual_path := (
		cg_layer.texture.resource_path
		if bool(story.call("get_render_state_for_test").cg_visible)
		else background.texture.resource_path
	)
	story.call("set_line_for_test", to_index, true, true)
	var started_state: Dictionary = story.call("get_transition_state_for_test")
	if (
		String(started_state.scene_phase) != "out"
		or not bool(started_state.scene_fade_visible)
	):
		_fail("%s 切换未进入淡出黑场阶段: %s" % [label, started_state], 61)
		return
	await create_timer(0.12).timeout
	await process_frame
	var fade_out_state: Dictionary = story.call("get_transition_state_for_test")
	if (
		String(fade_out_state.scene_phase) != "out"
		or float(fade_out_state.scene_fade_alpha) <= 0.05
		or float(fade_out_state.scene_fade_alpha) >= 0.99
	):
		_fail("%s 黑场淡出中间态错误: %s" % [label, fade_out_state], 62)
		return
	await create_timer(0.20).timeout
	await process_frame
	var black_state: Dictionary = story.call("get_render_state_for_test")
	var transition_state: Dictionary = story.call("get_transition_state_for_test")
	var after_visual_path := (
		cg_layer.texture.resource_path
		if bool(black_state.cg_visible)
		else background.texture.resource_path
	)
	if (
		after_visual_path == before_visual_path
		or String(transition_state.scene_phase) != "in"
		or float(transition_state.scene_fade_alpha) < 0.70
	):
		_fail("%s 未在黑场后切换并淡入: %s" % [label, transition_state], 63)
		return
	await create_timer(0.40).timeout
	await process_frame
	var finished_state: Dictionary = story.call("get_transition_state_for_test")
	if (
		String(finished_state.scene_phase) != ""
		or bool(finished_state.scene_fade_visible)
		or float(finished_state.scene_fade_alpha) > 0.01
	):
		_fail("%s 黑场淡入未完整结束: %s" % [label, finished_state], 64)


func _find_longest_text_index(story: Control) -> int:
	var longest_index := 0
	var longest_length := -1
	for index in int(story.call("get_line_count")):
		story.call("set_line_for_test", index, true)
		var text_length := String(story.call("get_full_text")).length()
		if text_length > longest_length:
			longest_length = text_length
			longest_index = index
	return longest_index


func _rect_approx(actual: Rect2, expected: Rect2) -> bool:
	return actual.position.is_equal_approx(expected.position) and actual.size.is_equal_approx(expected.size)


func _fail(message: String, code: int) -> void:
	push_error("[演出测试] " + message)
	quit(code)
