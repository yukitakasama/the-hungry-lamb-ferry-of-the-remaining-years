extends Control
## 标题主界面：原版按钮视觉、键盘/触屏导航、退出与“继续旅途”界面。

const TITLE_BGM_PATH := "res://assets/ui/title/title_bgm.wav"
const STORY_SCENE := preload("res://scenes/story_screen.tscn")
const StorySaveStore := preload("res://scripts/ui/story_save_store.gd")
const UiSound := preload("res://scripts/ui/ui_sound.gd")

@onready var start_button: TextureButton = %StartButton
@onready var continue_button: TextureButton = %ContinueButton
@onready var load_button: TextureButton = %LoadButton
@onready var extra_button: TextureButton = %ExtraButton
@onready var sys_button: TextureButton = %SysButton
@onready var exit_button: TextureButton = %ExitButton
@onready var background: TextureRect = $Background
@onready var fade: ColorRect = %Fade
@onready var modal: Control = %Modal
@onready var settings_screen: Control = %SettingsScreen
@onready var continue_screen: Control = %ContinueScreen
@onready var extra_screen: Control = %ExtraScreen
@onready var exit_confirmation: Control = %ExitConfirmation
@onready var modal_title: Label = %ModalTitle
@onready var modal_body: Label = %ModalBody
@onready var close_button: Button = %CloseButton

var _title_bgm_player: AudioStreamPlayer
var _busy := false
var _last_focus: Control
var _exit_focus: Control
var _story_screen: Control


func _ready() -> void:
	_title_bgm_player = AudioStreamPlayer.new()
	_title_bgm_player.name = "TitleBgmPlayer"
	_title_bgm_player.bus = "BGM"
	_title_bgm_player.stream = _create_title_bgm_stream()
	_title_bgm_player.finished.connect(_restart_title_bgm)
	add_child(_title_bgm_player)
	_title_bgm_player.play()

	start_button.pressed.connect(_on_start)
	continue_button.pressed.connect(_on_continue)
	load_button.pressed.connect(_on_placeholder.bind("思绪整理", "思绪整理将在后续版本开放。"))
	extra_button.pressed.connect(_on_extra)
	sys_button.pressed.connect(_on_settings)
	exit_button.pressed.connect(_on_exit_requested)
	close_button.mouse_entered.connect(func() -> void: UiSound.play_hover())
	close_button.pressed.connect(func() -> void: UiSound.play_click())
	close_button.pressed.connect(_close_modal)
	settings_screen.close_requested.connect(_close_settings)
	continue_screen.close_requested.connect(_close_continue)
	continue_screen.save_selected.connect(_on_continue_slot_selected)
	extra_screen.close_requested.connect(_close_extra)
	settings_screen.exit_requested.connect(_on_exit_requested)
	exit_confirmation.confirmed.connect(_on_exit)
	exit_confirmation.cancelled.connect(_on_exit_cancelled)

	for button in [start_button, continue_button, load_button, extra_button, sys_button, exit_button]:
		button.pressed.connect(func() -> void: UiSound.play_enter())
		button.focus_entered.connect(_highlight.bind(button))
		button.focus_exited.connect(_unhighlight.bind(button))

	# Explicit focus order keeps both keyboard and controller navigation stable.
	start_button.focus_neighbor_top = start_button.get_path_to(extra_button)
	start_button.focus_neighbor_bottom = start_button.get_path_to(continue_button)
	continue_button.focus_neighbor_top = continue_button.get_path_to(start_button)
	continue_button.focus_neighbor_bottom = continue_button.get_path_to(load_button)
	load_button.focus_neighbor_top = load_button.get_path_to(continue_button)
	load_button.focus_neighbor_bottom = load_button.get_path_to(extra_button)
	extra_button.focus_neighbor_top = extra_button.get_path_to(load_button)
	extra_button.focus_neighbor_bottom = extra_button.get_path_to(sys_button)
	sys_button.focus_neighbor_top = sys_button.get_path_to(extra_button)
	sys_button.focus_neighbor_right = sys_button.get_path_to(exit_button)
	sys_button.focus_neighbor_bottom = sys_button.get_path_to(exit_button)
	exit_button.focus_neighbor_top = exit_button.get_path_to(extra_button)
	exit_button.focus_neighbor_left = exit_button.get_path_to(sys_button)
	exit_button.focus_neighbor_bottom = exit_button.get_path_to(start_button)

	fade.color = Color(0, 0, 0, 0)
	fade.visible = false
	modal.visible = false
	settings_screen.visible = false
	continue_screen.visible = false
	extra_screen.visible = false

	var args := OS.get_cmdline_user_args()
	var capture_path := ""
	var capture_modal := ""
	var motion_time := -1.0
	var motion_strength := 1.0
	for arg in args:
		if arg.begins_with("--title-capture="):
			capture_path = arg.trim_prefix("--title-capture=")
		elif arg.begins_with("--title-modal="):
			capture_modal = arg.trim_prefix("--title-modal=")
		elif arg.begins_with("--title-motion-time="):
			motion_time = arg.trim_prefix("--title-motion-time=").to_float()
		elif arg.begins_with("--title-motion-strength="):
			motion_strength = arg.trim_prefix("--title-motion-strength=").to_float()
	set_title_motion_time(motion_time, motion_strength)
	if capture_path != "":
		_capture_title(capture_path, capture_modal)
		return

	start_button.grab_focus()


func set_title_motion_time(time: float, strength: float = 1.0) -> void:
	var material := background.material as ShaderMaterial
	if material == null:
		return
	material.set_shader_parameter("time_override", time)
	material.set_shader_parameter("motion_strength", strength)


func _create_title_bgm_stream() -> AudioStream:
	var stream := load(TITLE_BGM_PATH)
	if not stream is AudioStreamWAV:
		return stream
	var wav_stream := stream as AudioStreamWAV
	var looped_stream := wav_stream.duplicate() as AudioStreamWAV
	looped_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	looped_stream.loop_begin = 0
	looped_stream.loop_end = int(round(looped_stream.get_length() * looped_stream.mix_rate))
	return looped_stream


func _capture_title(path: String, modal_id: String = "") -> void:
	await get_tree().process_frame
	if modal_id == "settings":
		_on_settings()
	elif modal_id == "exit":
		_on_exit_requested()
	elif modal_id == "continue":
		_on_continue()
	elif modal_id == "extra":
		_on_extra()
	elif modal_id == "load":
		_on_placeholder("思绪整理", "思绪整理将在后续版本开放。")
	await get_tree().create_timer(0.6).timeout
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("[标题截图] %s -> %s (err=%d)" % [path, str(image.get_size()), err])
	get_tree().quit()


func _restart_title_bgm() -> void:
	if is_instance_valid(_title_bgm_player) and _title_bgm_player.stream and visible:
		_title_bgm_player.play()


func _pause_title_bgm() -> void:
	if is_instance_valid(_title_bgm_player) and _title_bgm_player.playing:
		_title_bgm_player.stream_paused = true


func _resume_title_bgm() -> void:
	if not is_instance_valid(_title_bgm_player) or _title_bgm_player.stream == null:
		return
	if _title_bgm_player.playing:
		_title_bgm_player.stream_paused = false
	else:
		_title_bgm_player.play()


func _highlight(button: TextureButton) -> void:
	button.self_modulate = Color(1.12, 1.08, 0.9, 1.0)


func _unhighlight(button: TextureButton) -> void:
	button.self_modulate = Color.WHITE


func _on_start() -> void:
	_start_story(-1)


func _start_story(slot_index: int) -> void:
	if _busy or is_instance_valid(_story_screen):
		return
	_last_focus = start_button if slot_index < 0 else continue_button
	_pause_title_bgm()
	_story_screen = STORY_SCENE.instantiate() as Control
	_story_screen.set("auto_start", false)
	add_child(_story_screen)
	_story_screen.connect("close_requested", _close_story)
	_story_screen.connect("menu_action_requested", _on_story_menu_action)
	if slot_index >= 0:
		var loaded := bool(_story_screen.call("open_from_slot", slot_index))
		if not loaded:
			_story_screen.queue_free()
			_story_screen = null
			_resume_title_bgm()
			continue_button.grab_focus()
			return
	else:
		_story_screen.call("open_with_intro")


func _close_story() -> void:
	if is_instance_valid(_story_screen):
		_story_screen.call("close")
		_story_screen.visible = false
		_story_screen.queue_free()
	_story_screen = null
	_resume_title_bgm()
	if is_instance_valid(_last_focus):
		_last_focus.grab_focus()
	elif not _busy:
		start_button.grab_focus()


func _on_story_menu_action(_action: StringName) -> void:
	# 8 个菜单动作均由序章场景内部消费；保留信号以兼容旧测试与外部观察。
	pass


func _on_continue_slot_selected(slot_index: int) -> void:
	if not StorySaveStore.has_slot(slot_index):
		return
	_close_continue()
	_start_story(slot_index)


func _on_settings() -> void:
	if _busy or settings_screen.visible:
		return
	_last_focus = get_viewport().gui_get_focus_owner()
	settings_screen.call("open")


func _close_settings(return_to_title: bool) -> void:
	settings_screen.call("close")
	if return_to_title:
		start_button.grab_focus()
	elif is_instance_valid(_last_focus):
		_last_focus.grab_focus()
	else:
		sys_button.grab_focus()


func _on_continue() -> void:
	if _busy or continue_screen.visible:
		return
	_last_focus = get_viewport().gui_get_focus_owner()
	continue_screen.call("open")


func _close_continue() -> void:
	continue_screen.call("close")
	if is_instance_valid(_last_focus):
		_last_focus.grab_focus()
	elif not _busy:
		continue_button.grab_focus()


func _on_extra() -> void:
	if _busy or extra_screen.visible:
		return
	_last_focus = get_viewport().gui_get_focus_owner()
	_pause_title_bgm()
	extra_screen.call("open")


func _close_extra() -> void:
	extra_screen.call("close")
	_resume_title_bgm()
	if is_instance_valid(_last_focus):
		_last_focus.grab_focus()
	elif not _busy:
		extra_button.grab_focus()


func _on_exit() -> void:
	if _busy:
		return
	_busy = true
	_set_buttons_enabled(false)
	fade.visible = true
	var tween := create_tween().set_parallel(true)
	tween.tween_property(fade, "color:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	if is_instance_valid(_title_bgm_player) and _title_bgm_player.playing:
		tween.tween_property(_title_bgm_player, "volume_db", -40.0, 0.28).set_trans(Tween.TRANS_SINE)
	await tween.finished
	get_tree().quit()


func _on_exit_requested() -> void:
	if _busy or exit_confirmation.visible:
		return
	_exit_focus = settings_screen.get_node("%ExitButton") if settings_screen.visible else get_viewport().gui_get_focus_owner()
	exit_confirmation.call("open")


func _on_exit_cancelled() -> void:
	if is_instance_valid(_exit_focus):
		_exit_focus.grab_focus()
	elif not _busy:
		exit_button.grab_focus()


func _on_placeholder(title: String, body: String) -> void:
	if _busy:
		return
	_last_focus = get_viewport().gui_get_focus_owner()
	modal_title.text = title
	modal_body.text = body
	modal.visible = true
	close_button.grab_focus()


func _close_modal() -> void:
	modal.visible = false
	if is_instance_valid(_last_focus):
		_last_focus.grab_focus()
	elif not _busy:
		start_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if modal.visible and event.is_action_pressed("ui_cancel"):
		_close_modal()
		get_viewport().set_input_as_handled()


func _set_buttons_enabled(enabled: bool) -> void:
	for button in [start_button, continue_button, load_button, extra_button, sys_button, exit_button]:
		button.disabled = not enabled
		button.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
