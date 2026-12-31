extends Control
## 原版系统设置页：固定 1920×1080 布局、可拖动滑块与选项切换。

signal close_requested(return_to_title: bool)
signal exit_requested
signal control_pressed

const UiSound := preload("res://scripts/ui/ui_sound.gd")
const DEFAULT_SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_PATH_ENV := "LINGSUI_SETTINGS_PATH"
const HANDLE_TRAVEL := 448.0
const HANDLE_CENTER_OFFSET := 14.5

const TEX_SKIP_READ_NORMAL := preload("res://assets/ui/settings/button_skip_read_normal.png")
const TEX_SKIP_READ_PRESSED := preload("res://assets/ui/settings/button_skip_read_pressed.png")
const TEX_SKIP_ALL_NORMAL := preload("res://assets/ui/settings/button_skip_all_normal.png")
const TEX_SKIP_ALL_PRESSED := preload("res://assets/ui/settings/button_skip_all_pressed.png")
const TEX_VOICE_CLICK_NORMAL := preload("res://assets/ui/settings/button_voice_click_normal.png")
const TEX_VOICE_CLICK_PRESSED := preload("res://assets/ui/settings/button_voice_click_pressed.png")
const TEX_VOICE_NEXT_NORMAL := preload("res://assets/ui/settings/button_voice_next_normal.png")
const TEX_VOICE_NEXT_PRESSED := preload("res://assets/ui/settings/button_voice_next_pressed.png")
const TEX_HANDLE_NORMAL := preload("res://assets/ui/settings/slider_handle_normal.png")
const TEX_HANDLE_PRESSED := preload("res://assets/ui/settings/slider_handle_pressed.png")

const DEFAULT_VALUES := {
	"MessageSpeedSlider": 0.5,
	"AutoSpeedSlider": 0.5,
	"WindowTransparencySlider": 0.0,
	"MasterVolumeSlider": 1.0,
	"BgmVolumeSlider": 0.5,
	"SeVolumeSlider": 0.5,
	"AmbienceVolumeSlider": 0.5,
	"VoiceVolumeSlider": 0.75,
}

const AUDIO_BUS_BY_SLIDER := {
	"MasterVolumeSlider": "Master",
	"BgmVolumeSlider": "BGM",
	"SeVolumeSlider": "SE",
	"AmbienceVolumeSlider": "Ambience",
	"VoiceVolumeSlider": "Voice",
}

const LANGUAGE_OPTIONS := [
	"简体中文",
	"繁體中文",
	"English",
	"日本語",
]

@onready var sliders := {
	"MessageSpeedSlider": %MessageSpeedSlider,
	"AutoSpeedSlider": %AutoSpeedSlider,
	"WindowTransparencySlider": %WindowTransparencySlider,
	"MasterVolumeSlider": %MasterVolumeSlider,
	"BgmVolumeSlider": %BgmVolumeSlider,
	"SeVolumeSlider": %SeVolumeSlider,
	"AmbienceVolumeSlider": %AmbienceVolumeSlider,
	"VoiceVolumeSlider": %VoiceVolumeSlider,
}
@onready var skip_read_button: TextureButton = %SkipReadButton
@onready var skip_all_button: TextureButton = %SkipAllButton
@onready var voice_click_button: TextureButton = %VoiceClickButton
@onready var voice_next_button: TextureButton = %VoiceNextButton
@onready var language_prev_button: TextureButton = %LanguagePrevButton
@onready var language_next_button: TextureButton = %LanguageNextButton
@onready var language_value: Label = %LanguageValue
@onready var reset_button: TextureButton = %ResetButton
@onready var exit_button: TextureButton = %ExitButton
@onready var title_button: TextureButton = %TitleButton
@onready var back_button: TextureButton = %BackButton

var _values: Dictionary = {}
var _dragging_slider := ""
var _skip_mode := "read"
var _voice_break_mode := "next"
var _language_index := 0
var _settings_path := DEFAULT_SETTINGS_PATH


func _ready() -> void:
	var path_override := OS.get_environment(SETTINGS_PATH_ENV)
	if path_override != "":
		_settings_path = path_override
	for slider_name in sliders:
		var slider: Control = sliders[slider_name]
		slider.mouse_filter = Control.MOUSE_FILTER_STOP
		slider.gui_input.connect(_on_slider_gui_input.bind(slider_name))
		_values[slider_name] = DEFAULT_VALUES[slider_name]

	skip_read_button.pressed.connect(_set_skip_mode.bind("read"))
	skip_all_button.pressed.connect(_set_skip_mode.bind("all"))
	voice_click_button.pressed.connect(_set_voice_break_mode.bind("click"))
	voice_next_button.pressed.connect(_set_voice_break_mode.bind("next"))
	language_prev_button.pressed.connect(_change_language.bind(-1))
	language_next_button.pressed.connect(_change_language.bind(1))
	reset_button.pressed.connect(_reset_options)
	exit_button.pressed.connect(_on_exit_pressed)
	title_button.pressed.connect(_on_title_pressed)
	back_button.pressed.connect(_on_back_pressed)

	_load_settings()


func open() -> void:
	visible = true
	_dragging_slider = ""
	_refresh_slider_textures()
	back_button.grab_focus()


func close() -> void:
	_dragging_slider = ""
	_refresh_slider_textures()
	_save_settings()
	visible = false


func _apply_defaults() -> void:
	for slider_name in DEFAULT_VALUES:
		_set_slider_value(slider_name, DEFAULT_VALUES[slider_name])
	_skip_mode = "read"
	_voice_break_mode = "next"
	_language_index = 0
	_update_choice_buttons()
	update_language_text()


func _reset_options() -> void:
	UiSound.play_enter()
	control_pressed.emit()
	_apply_defaults()
	_save_settings()


func _set_skip_mode(mode: String) -> void:
	_skip_mode = mode
	_update_choice_buttons()
	_save_settings()
	control_pressed.emit()


func _set_voice_break_mode(mode: String) -> void:
	_voice_break_mode = mode
	_update_choice_buttons()
	_save_settings()
	control_pressed.emit()


func _update_choice_buttons() -> void:
	_style_choice_button(skip_read_button, _skip_mode == "read", TEX_SKIP_READ_NORMAL, TEX_SKIP_READ_PRESSED)
	_style_choice_button(skip_all_button, _skip_mode == "all", TEX_SKIP_ALL_NORMAL, TEX_SKIP_ALL_PRESSED)
	_style_choice_button(voice_click_button, _voice_break_mode == "click", TEX_VOICE_CLICK_NORMAL, TEX_VOICE_CLICK_PRESSED)
	_style_choice_button(voice_next_button, _voice_break_mode == "next", TEX_VOICE_NEXT_NORMAL, TEX_VOICE_NEXT_PRESSED)


func _style_choice_button(button: TextureButton, selected: bool, normal_texture: Texture2D, pressed_texture: Texture2D) -> void:
	var resting_texture := pressed_texture if selected else normal_texture
	button.texture_normal = resting_texture
	button.texture_hover = resting_texture
	button.texture_pressed = pressed_texture
	button.texture_focused = resting_texture
	button.texture_disabled = resting_texture


func _change_language(step: int) -> void:
	control_pressed.emit()
	_language_index = wrapi(_language_index + step, 0, LANGUAGE_OPTIONS.size())
	update_language_text()
	_save_settings()


func update_language_text() -> void:
	language_value.text = LANGUAGE_OPTIONS[_language_index]


func _on_slider_gui_input(event: InputEvent, slider_name: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging_slider = slider_name
			_set_slider_from_mouse(slider_name, event.position.x)
			_refresh_slider_textures()
			control_pressed.emit()
		else:
			_dragging_slider = ""
			_refresh_slider_textures()
			_save_settings()
		accept_event()


func _input(event: InputEvent) -> void:
	if _dragging_slider == "":
		return
	if event is InputEventMouseMotion:
		var slider: Control = sliders[_dragging_slider]
		var local_event := slider.make_input_local(event)
		_set_slider_from_mouse(_dragging_slider, local_event.position.x)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_dragging_slider = ""
		_refresh_slider_textures()
		_save_settings()


func _set_slider_from_mouse(slider_name: String, local_x: float) -> void:
	var normalized := clampf((local_x - HANDLE_CENTER_OFFSET) / HANDLE_TRAVEL, 0.0, 1.0)
	_set_slider_value(slider_name, normalized)


func _set_slider_value(slider_name: String, value: float) -> void:
	var normalized := clampf(value, 0.0, 1.0)
	_values[slider_name] = normalized
	var slider: Control = sliders[slider_name]
	var handle: TextureRect = slider.get_node("Handle")
	handle.position.x = normalized * HANDLE_TRAVEL
	if AUDIO_BUS_BY_SLIDER.has(slider_name):
		_apply_audio_volume(slider_name)


func _refresh_slider_textures() -> void:
	for slider_name in sliders:
		var slider: Control = sliders[slider_name]
		var handle: TextureRect = slider.get_node("Handle")
		handle.texture = TEX_HANDLE_PRESSED if slider_name == _dragging_slider else TEX_HANDLE_NORMAL


func get_slider_value(slider_name: String) -> float:
	return float(_values.get(slider_name, 0.0))


func get_skip_mode() -> String:
	return _skip_mode


func get_voice_break_mode() -> String:
	return _voice_break_mode


func get_language() -> String:
	return LANGUAGE_OPTIONS[_language_index]


func _apply_audio_volume(slider_name: String) -> void:
	var bus := AudioServer.get_bus_index(AUDIO_BUS_BY_SLIDER[slider_name])
	if bus < 0:
		return
	var volume := float(_values.get(slider_name, 0.0))
	AudioServer.set_bus_volume_db(bus, -80.0 if volume <= 0.0001 else linear_to_db(volume))


func _apply_audio_volumes() -> void:
	for slider_name in AUDIO_BUS_BY_SLIDER:
		_apply_audio_volume(slider_name)


func _load_settings() -> void:
	_apply_defaults()
	var config := ConfigFile.new()
	if config.load(_settings_path) != OK:
		return
	for slider_name in DEFAULT_VALUES:
		var value := clampf(float(config.get_value("sliders", slider_name, DEFAULT_VALUES[slider_name])), 0.0, 1.0)
		_set_slider_value(slider_name, value)
	var saved_skip_mode := String(config.get_value("choices", "skip_mode", "read"))
	_skip_mode = saved_skip_mode if saved_skip_mode in ["read", "all"] else "read"
	var saved_voice_mode := String(config.get_value("choices", "voice_break_mode", "next"))
	_voice_break_mode = saved_voice_mode if saved_voice_mode in ["click", "next"] else "next"
	var saved_language := String(config.get_value("general", "language", LANGUAGE_OPTIONS[0]))
	var language_index := LANGUAGE_OPTIONS.find(saved_language)
	_language_index = language_index if language_index >= 0 else 0
	_update_choice_buttons()
	update_language_text()
	_apply_audio_volumes()


func _save_settings() -> void:
	var config := ConfigFile.new()
	for slider_name in DEFAULT_VALUES:
		config.set_value("sliders", slider_name, float(_values.get(slider_name, DEFAULT_VALUES[slider_name])))
	config.set_value("choices", "skip_mode", _skip_mode)
	config.set_value("choices", "voice_break_mode", _voice_break_mode)
	config.set_value("general", "language", LANGUAGE_OPTIONS[_language_index])
	var err := config.save(_settings_path)
	if err != OK:
		push_warning("设置保存失败: %s (err=%d)" % [_settings_path, err])


func _on_exit_pressed() -> void:
	UiSound.play_exit()
	control_pressed.emit()
	exit_requested.emit()


func _on_title_pressed() -> void:
	UiSound.play_exit()
	control_pressed.emit()
	close_requested.emit(true)


func _on_back_pressed() -> void:
	UiSound.play_exit()
	control_pressed.emit()
	close_requested.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_requested.emit(false)
		get_viewport().set_input_as_handled()
