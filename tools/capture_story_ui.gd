extends SceneTree
## 抓取序章第一版视觉小说的关键舞台状态。

const CAPTURE_LINES := {
	"001_L001_S00_CG_开场": 1,
	"002_L023_S02_背景满穗立绘": 23,
	"003_L053_S04_生日回忆CG": 53,
	"004_L084_S06_码头下船CG": 84,
	"005_L114_S08_集市背景立绘": 114,
	"006_L136_S09_整幅香囊成品图": 136,
	"007_L157_S10_赠香囊CG": 157,
	"008_L173_S11_系香囊CG": 173,
	"009_L193_S12_包子店背景立绘": 193,
	"010_L255_S14_崴脚CG": 255,
	"011_L295_S16_客房床沿CG": 295,
	"012_L310_S16_游戏内容截止句": 310,
}
const StorySaveStore := preload("res://scripts/ui/story_save_store.gd")
const TEST_SAVE_DIR := "user://capture_story_menu_saves"
const TEST_READ_HISTORY := "user://capture_story_menu_read.cfg"
const TEST_SETTINGS := "user://capture_story_menu_settings.cfg"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var output_dir := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--story-out-dir="):
			output_dir = argument.trim_prefix("--story-out-dir=")
	if output_dir.is_empty():
		push_error("[演出截图] 缺少 --story-out-dir=<绝对路径>")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output_dir)
	OS.set_environment("LINGSUI_SAVE_DIR", TEST_SAVE_DIR)
	OS.set_environment("LINGSUI_READ_HISTORY_PATH", TEST_READ_HISTORY)
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS)
	_cleanup_test_files()

	var story := (load("res://scenes/story_screen.tscn") as PackedScene).instantiate() as Control
	story.set("auto_start", false)
	story.set("auto_finish", false)
	root.add_child(story)
	current_scene = story
	await process_frame
	await process_frame

	var indexes_by_source_line := _build_source_line_index(story)
	for capture_name in CAPTURE_LINES:
		var source_line := int(CAPTURE_LINES[capture_name])
		story.call(
			"set_line_for_test",
			int(indexes_by_source_line[source_line]),
			true
		)
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := output_dir.path_join(String(capture_name) + ".png")
		var error := image.save_png(path)
		if error != OK:
			push_error("[演出截图] 保存失败: %s err=%d" % [path, error])
			quit(3)
			return
		print("[演出截图] %s %s" % [path, image.get_size()])

	await _capture_transition_frames(story, indexes_by_source_line, output_dir)
	story.call("set_line_for_test", 11, true)
	story.call("resume_after_test")
	await _capture_menu_panels(story, output_dir)

	_cleanup_test_files()
	story.queue_free()
	quit(0)


func _build_source_line_index(story: Control) -> Dictionary:
	var result := {}
	for index in int(story.call("get_line_count")):
		story.call("set_line_for_test", index, true)
		result[int(story.call("get_source_line"))] = index
	return result


func _capture_transition_frames(
	story: Control,
	indexes_by_source_line: Dictionary,
	output_dir: String
) -> void:
	story.call(
		"set_line_for_test",
		int(indexes_by_source_line[31]),
		true,
		false
	)
	var right_sprite := story.get_node("%RightSprite") as TextureRect
	var old_sprite_path := (
		right_sprite.texture.resource_path
		if right_sprite.texture != null
		else ""
	)
	story.call(
		"set_line_for_test",
		int(indexes_by_source_line[32]),
		true,
		true
	)
	await create_timer(0.10).timeout
	await _capture_frame(output_dir, "019_立绘表情切换_淡出中")
	await _wait_for_sprite_fade_in(story, old_sprite_path)
	await _capture_frame(output_dir, "020_立绘表情切换_淡入中")

	story.call(
		"set_line_for_test",
		int(indexes_by_source_line[21]),
		true,
		false
	)
	story.call(
		"set_line_for_test",
		int(indexes_by_source_line[22]),
		true,
		true
	)
	await _wait_for_scene_fade(story, "out")
	await _capture_frame(output_dir, "021_场景切换_淡出黑场中")
	await _wait_for_scene_fade(story, "in")
	await _capture_frame(output_dir, "022_场景切换_黑场后淡入中")


func _wait_for_sprite_fade_in(story: Control, old_texture_path: String) -> void:
	var right_sprite := story.get_node("%RightSprite") as TextureRect
	for _frame in 120:
		await process_frame
		var state: Dictionary = story.call("get_transition_state_for_test")
		var current_path := (
			right_sprite.texture.resource_path
			if right_sprite.texture != null
			else ""
		)
		var alpha := float(state.sprite_layer_alpha)
		if (
			current_path != old_texture_path
			and alpha >= 0.20
			and alpha <= 0.85
		):
			return


func _wait_for_scene_fade(story: Control, phase: String) -> void:
	for _frame in 120:
		await process_frame
		var state: Dictionary = story.call("get_transition_state_for_test")
		var alpha := float(state.scene_fade_alpha)
		if (
			String(state.scene_phase) == phase
			and alpha >= 0.20
			and alpha <= 0.85
		):
			return


func _capture_menu_panels(story: Control, output_dir: String) -> void:
	var history_button := story.get_node("%HistoryButton") as TextureButton
	history_button.emit_signal("pressed")
	await _capture_frame(output_dir, "013_历史记录面板")
	var history_panel := story.call("get_runtime_panel", &"backlog") as Control
	(history_panel.get_node("%BackButton") as TextureButton).emit_signal("pressed")
	await process_frame

	var flowchart_button := story.get_node("%FlowchartButton") as TextureButton
	flowchart_button.emit_signal("pressed")
	await _capture_frame(output_dir, "014_剧情导图面板")
	var plotmap_panel := story.call("get_runtime_panel", &"plotmap") as Control
	(plotmap_panel.get_node("%BackButton") as TextureButton).emit_signal("pressed")
	await process_frame

	var sys_button := story.get_node("%SysButton") as TextureButton
	sys_button.emit_signal("pressed")
	await _capture_frame(output_dir, "015_演出内设置面板")
	var settings := story.call("get_runtime_panel", &"settings") as Control
	(settings.get_node("%BackButton") as TextureButton).emit_signal("pressed")
	await process_frame

	var save_button := story.get_node("%SaveButton") as TextureButton
	save_button.emit_signal("pressed")
	await process_frame
	await process_frame
	var save_load := story.call("get_runtime_panel", &"save_load") as Control
	var save_card := save_load.get_node("SlotLayer/SlotCard3") as TextureButton
	save_card.emit_signal("pressed")
	await process_frame
	await process_frame
	await _capture_frame(output_dir, "016_存档面板_槽位02")
	(save_load.get_node("%BackButton") as TextureButton).emit_signal("pressed")
	await process_frame

	var load_button := story.get_node("%LoadButton") as TextureButton
	load_button.emit_signal("pressed")
	await _capture_frame(output_dir, "017_读取面板_槽位02")
	(save_load.get_node("%BackButton") as TextureButton).emit_signal("pressed")
	await process_frame

	story.call("_show_explanation", &"flowchart")
	await _capture_frame(output_dir, "018_按钮悬停说明")
	story.call("_hide_explanation")


func _capture_frame(output_dir: String, capture_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := output_dir.path_join(capture_name + ".png")
	var error := image.save_png(path)
	if error != OK:
		push_error("[演出截图] 保存失败: %s err=%d" % [path, error])
		quit(3)
		return
	print("[演出截图] %s %s" % [path, image.get_size()])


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
