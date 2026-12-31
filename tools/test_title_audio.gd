extends SceneTree
## Verifies the original title BGM, loop, BGM bus, and extra-screen handoff.

const TEST_SETTINGS_PATH := "user://test_title_audio.cfg"

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("LINGSUI_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()
	var title := (load("res://scenes/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame

	var player: AudioStreamPlayer = title.get_node_or_null("TitleBgmPlayer")
	if player == null:
		_fail("标题界面未创建 TitleBgmPlayer", 2)
		return
	if player.bus != &"BGM":
		_fail("标题音乐未使用 BGM 总线: %s" % player.bus, 3)
		return
	var wav := player.stream as AudioStreamWAV
	if wav == null:
		_fail("标题音乐资源未加载为 AudioStreamWAV", 4)
		return
	if absf(wav.get_length() - 163.992) > 0.02:
		_fail("《明末千里行》时长不一致: %.3f" % wav.get_length(), 5)
		return
	if wav.loop_mode != AudioStreamWAV.LOOP_FORWARD:
		_fail("标题音乐未启用向前循环", 6)
		return
	if not player.playing or player.stream_paused:
		_fail("标题音乐启动后未正常播放", 7)
		return

	var audio_driver := AudioServer.get_driver_name()
	print("[标题音乐测试] audio_driver=%s" % audio_driver)
	if audio_driver != "Dummy":
		var before := player.get_playback_position()
		var advanced := false
		for attempt in 12:
			await create_timer(0.15).timeout
			if player.get_playback_position() > before + 0.15:
				advanced = true
				break
		if not advanced:
			_fail("标题音乐播放位置未推进", 8)
			return

	var bgm_bus := AudioServer.get_bus_index("BGM")
	if absf(AudioServer.get_bus_volume_db(bgm_bus) - linear_to_db(0.5)) > 0.1:
		_fail("标题音乐未继承设置页默认 BGM 音量", 9)
		return

	title.call("_on_extra")
	await process_frame
	if not player.stream_paused:
		_fail("打开驻足回想后标题音乐未暂停", 10)
		return
	var extra_screen: Control = title.get_node("%ExtraScreen")
	extra_screen.call("_on_music_switch_pressed")
	await process_frame
	extra_screen.call("_on_music_row_pressed", 0)
	await process_frame
	var extra_player: AudioStreamPlayer = extra_screen.get_node("MusicPlayer")
	if not extra_player.playing or not player.stream_paused:
		_fail("鉴赏曲播放时标题音乐未保持暂停", 11)
		return

	title.call("_close_extra")
	await process_frame
	if extra_player.playing:
		_fail("关闭驻足回想后鉴赏曲未停止", 12)
		return
	if not player.playing or player.stream_paused:
		_fail("关闭驻足回想后标题音乐未恢复", 13)
		return

	if audio_driver != "Dummy":
		player.seek(wav.get_length() - 0.25)
		var wrapped := false
		for attempt in 8:
			await create_timer(0.15).timeout
			var position := player.get_playback_position()
			if position > 0.01 and position < 2.0:
				wrapped = true
				break
		if not player.playing or not wrapped:
			_fail("标题音乐播放到末尾后未自动循环", 14)
			return
	elif wav.loop_end <= 0:
		_fail("标题音乐循环终点无效", 14)
		return

	_remove_test_settings()
	print("[标题音乐测试] 原版《明末千里行》加载、循环、BGM 总线、鉴赏暂停与恢复均通过")
	quit(0)


func _fail(message: String, code: int) -> void:
	push_error(message)
	quit(code)


func _remove_test_settings() -> void:
	var absolute_path := ProjectSettings.globalize_path(TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(absolute_path)
