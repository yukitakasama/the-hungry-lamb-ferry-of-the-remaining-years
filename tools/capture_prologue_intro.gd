extends SceneTree
## Captures deterministic frames of the prologue entrance animation.

const CAPTURE_TIMES := {
	"001_0.00_黑场": 0.0,
	"002_0.52_人物初显": 0.52,
	"003_0.95_墨带与题字滑入": 0.95,
	"004_1.36_题签入位": 1.36,
	"005_1.76_题名高光": 1.76,
	"006_2.45_完整停留": 2.45,
	"007_4.38_淡出序章": 4.38,
	"008_4.86_接近舞台": 4.86,
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var output_dir := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--intro-out-dir="):
			output_dir = argument.trim_prefix("--intro-out-dir=")
	if output_dir.is_empty():
		push_error("[入场截图] 缺少 --intro-out-dir=<绝对路径>")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output_dir)

	var story := (load("res://scenes/story_screen.tscn") as PackedScene).instantiate() as Control
	story.set("auto_start", false)
	root.add_child(story)
	current_scene = story
	await process_frame
	await process_frame
	story.call("open_with_intro")
	await process_frame

	for capture_name in CAPTURE_TIMES:
		story.call("set_intro_time_for_test", float(CAPTURE_TIMES[capture_name]))
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := output_dir.path_join(String(capture_name) + ".png")
		var error := image.save_png(path)
		if error != OK:
			push_error("[入场截图] 保存失败: %s err=%d" % [path, error])
			quit(3)
			return
		print("[入场截图] %s %s" % [path, image.get_size()])

	story.queue_free()
	quit(0)
