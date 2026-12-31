extends Control
## 序章第一版视觉小说舞台。
##
## 章节文本与素材调度来自 `chapter.json`。画面规则：
## - CG 独占舞台，显示 CG 时隐藏全部立绘；
## - 立绘只在场景背景图上方显示；
## - 物品卡面显示时隐藏全部立绘，避免与角色立绘重叠；
## - 满穗立绘固定为原画布 0.87 倍、顶部 y=184；单人出场时水平居中；
## - 原对白底栏与 8 个功能按钮保持既有布局和原版交互。

signal close_requested
signal menu_action_requested(action: StringName)

const CHAPTER_PATH := "res://assets/ui/story/prologue/chapter.json"
const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_PATH_ENV := "LINGSUI_SETTINGS_PATH"
const READ_HISTORY_PATH_ENV := "LINGSUI_READ_HISTORY_PATH"
const DEFAULT_READ_HISTORY_PATH := "user://story_read_history.cfg"
const MIN_FONT_SIZE := 28
const MAX_FONT_SIZE := 34
const SPRITE_SCALE := 0.87
const SPRITE_TOP_Y := 184.0
const SOLO_SPRITE_CENTER_X := 960.0
const LEFT_SPRITE_CENTER_X := 460.0
const RIGHT_SPRITE_CENTER_X := 1360.0
const SPRITE_FADE_OUT_SECONDS := 0.16
const SPRITE_FADE_IN_SECONDS := 0.22
const SCENE_FADE_OUT_SECONDS := 0.28
const SCENE_FADE_IN_SECONDS := 0.38
const SKIP_DELAY := 0.045
const WHEAT_CYCLE_SECONDS := 1.1
const WHEAT_GAP_X := 12.0
const WHEAT_OFFSET_Y := 2.0
const WHEAT_DIM_VALUE := 0.34
const WHEAT_DIM_ALPHA := 0.42
const WHEAT_BRIGHT_VALUE := 1.0
const WHEAT_BRIGHT_ALPHA := 1.0

const StorySaveStore := preload("res://scripts/ui/story_save_store.gd")
const SaveLoadPanelScene := preload("res://scenes/story_saveload_panel.tscn")
const BacklogPanelScene := preload("res://scenes/story_backlog_panel.tscn")
const PlotMapPanelScene := preload("res://scenes/story_plotmap_panel.tscn")
const SettingsScene := preload("res://scenes/settings_screen.tscn")
const PrologueIntroScene := preload("res://scenes/prologue_intro.tscn")
const UiSound := preload("res://scripts/ui/ui_sound.gd")

const BUTTON_ACTIONS := {
	&"FlowchartButton": &"flowchart",
	&"LoadButton": &"load",
	&"SaveButton": &"save",
	&"AutoButton": &"auto",
	&"SkipButton": &"skip",
	&"HistoryButton": &"history",
	&"SysButton": &"settings",
	&"CloseMenuButton": &"hide_ui",
}

const BUTTON_TEXTURE_NAMES := {
	&"FlowchartButton": "flowchart",
	&"LoadButton": "load",
	&"SaveButton": "save",
	&"AutoButton": "automode",
	&"SkipButton": "skipmode",
	&"HistoryButton": "history",
	&"SysButton": "sys",
	&"CloseMenuButton": "closemenu",
}

const BUTTON_ORDER: Array[StringName] = [
	&"FlowchartButton",
	&"LoadButton",
	&"SaveButton",
	&"AutoButton",
	&"SkipButton",
	&"HistoryButton",
	&"SysButton",
	&"CloseMenuButton",
]

const BUTTON_EXPLANATIONS := {
	&"flowchart": "打开剧情导图",
	&"load": "读取存档",
	&"save": "保存进度",
	&"auto": "自动播放",
	&"skip": "快进已读剧情",
	&"history": "打开历史记录",
	&"settings": "打开系统设置",
	&"hide_ui": "隐藏界面",
}

@export var auto_start := true
@export var auto_finish := false

@onready var background: TextureRect = %Background
@onready var sprite_layer: Control = %SpriteLayer
@onready var left_sprite: TextureRect = %LeftSprite
@onready var right_sprite: TextureRect = %RightSprite
@onready var cg_layer: TextureRect = %CgLayer
@onready var item_card: TextureRect = %ItemCard
@onready var scene_fade: ColorRect = %SceneFade
@onready var advance_area: Control = %AdvanceArea
@onready var dialog: Control = %Dialog
@onready var speaker_label: Label = %SpeakerName
@onready var message_label: Label = %MessageText
@onready var waiting_icon: TextureRect = %WaitingIcon
@onready var explain_image: TextureRect = %ExplainImage
@onready var explain_text: Label = %ExplainText
@onready var panel_layer: Control = %PanelLayer
@onready var intro_layer: Control = %IntroLayer

var _lines: Array[Dictionary] = []
var _texture_cache: Dictionary = {}
var _buttons: Dictionary = {}
var _button_textures: Dictionary = {}
var _line_index := 0
var _full_text := ""
var _current_speaker := ""
var _visible_chars := 0.0
var _playing := false
var _finished := false
var _auto_mode := false
var _skip_mode := false
var _auto_elapsed := 0.0
var _char_interval := 0.044
var _auto_base_delay := 1.25
var _auto_char_delay := 0.012
var _configured_skip_mode := "read"
var _read_lines: Dictionary = {}
var _read_since_save := 0
var _ui_hidden := false
var _overlay_open := false
var _active_panel: Control
var _active_panel_kind: StringName = &""
var _pending_save_capture: Image
var _wheat_phase := 0.0
var _current_main_signature := ""
var _scene_transition_phase := ""
var _scene_transition_target := ""
var _scene_transition_entry: Dictionary = {}
var _scene_tween: Tween
var _sprite_tween: Tween

var save_load_panel: Control
var backlog_panel: Control
var plotmap_panel: Control
var settings_screen: Control


func _ready() -> void:
	_load_runtime_settings()
	_load_read_history()
	_create_panels()
	_connect_buttons()
	intro_layer.connect("finished", _on_intro_finished)
	advance_area.gui_input.connect(_on_advance_gui_input)
	_load_chapter()
	_reset_stage()
	if auto_start:
		call_deferred("open")


func _load_runtime_settings() -> void:
	var config := ConfigFile.new()
	if config.load(_settings_path()) != OK:
		_char_interval = 0.044
		_auto_base_delay = 1.25
		_auto_char_delay = 0.012
		_configured_skip_mode = "read"
		return
	var speed := clampf(
		float(config.get_value("sliders", "MessageSpeedSlider", 0.5)),
		0.0,
		1.0
	)
	_char_interval = lerpf(0.075, 0.008, speed)
	var auto_speed := clampf(
		float(config.get_value("sliders", "AutoSpeedSlider", 0.5)),
		0.0,
		1.0
	)
	_auto_base_delay = lerpf(3.0, 0.5, auto_speed)
	_auto_char_delay = lerpf(0.04, 0.004, auto_speed)
	var saved_skip_mode := String(config.get_value("choices", "skip_mode", "read"))
	_configured_skip_mode = saved_skip_mode if saved_skip_mode in ["read", "all"] else "read"


func _settings_path() -> String:
	var override := OS.get_environment(SETTINGS_PATH_ENV).strip_edges()
	return override if not override.is_empty() else SETTINGS_PATH


func _load_read_history() -> void:
	_read_lines.clear()
	var config := ConfigFile.new()
	if config.load(_read_history_path()) != OK:
		return
	var stored: Variant = config.get_value("history", "read_indices", [])
	if stored is Array or stored is PackedInt32Array:
		for value in stored:
			_read_lines[int(value)] = true


func _save_read_history() -> void:
	var config := ConfigFile.new()
	var values: Array = _read_lines.keys()
	values.sort()
	config.set_value("history", "read_indices", values)
	var error := config.save(_read_history_path())
	if error == OK:
		_read_since_save = 0
	else:
		push_warning("阅读历史保存失败: %s (err=%d)" % [_read_history_path(), error])


func _read_history_path() -> String:
	var override := OS.get_environment(READ_HISTORY_PATH_ENV).strip_edges()
	return override if not override.is_empty() else DEFAULT_READ_HISTORY_PATH


func _create_panels() -> void:
	save_load_panel = SaveLoadPanelScene.instantiate() as Control
	save_load_panel.name = "SaveLoadPanel"
	panel_layer.add_child(save_load_panel)
	save_load_panel.connect("closed", _on_panel_closed)
	save_load_panel.connect("slot_selected", _on_save_load_slot_selected)

	backlog_panel = BacklogPanelScene.instantiate() as Control
	backlog_panel.name = "BacklogPanel"
	panel_layer.add_child(backlog_panel)
	backlog_panel.connect("closed", _on_panel_closed)

	plotmap_panel = PlotMapPanelScene.instantiate() as Control
	plotmap_panel.name = "PlotMapPanel"
	panel_layer.add_child(plotmap_panel)
	plotmap_panel.connect("closed", _on_panel_closed)
	plotmap_panel.connect("chapter_selected", _on_plotmap_chapter_selected)

	settings_screen = SettingsScene.instantiate() as Control
	settings_screen.name = "StorySettingsScreen"
	panel_layer.add_child(settings_screen)
	settings_screen.connect("close_requested", _on_settings_close_requested)
	settings_screen.visible = false


func _load_chapter() -> void:
	var text := FileAccess.get_file_as_string(CHAPTER_PATH)
	if text.is_empty():
		push_error("序章章节数据加载失败: %s" % CHAPTER_PATH)
		return
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("序章章节数据格式错误: %s" % CHAPTER_PATH)
		return
	var raw_lines = (parsed as Dictionary).get("lines", [])
	if not raw_lines is Array:
		push_error("序章章节数据缺少 lines: %s" % CHAPTER_PATH)
		return
	_lines.clear()
	for value in raw_lines:
		if value is Dictionary:
			_lines.append(value as Dictionary)
	if _lines.is_empty():
		push_error("序章章节数据为空: %s" % CHAPTER_PATH)


func open() -> void:
	if _lines.is_empty():
		close_requested.emit()
		return
	intro_layer.call("cancel")
	_cancel_visual_transitions()
	_hide_all_panels()
	_hide_explanation()
	get_viewport().gui_release_focus()
	visible = true
	_ui_hidden = false
	dialog.visible = true
	_line_index = 0
	_finished = false
	_playing = true
	_auto_elapsed = 0.0
	_set_auto_mode(false)
	_set_skip_mode(false)
	_show_line(0, false, false)
	set_process(true)


func open_with_intro() -> void:
	open()
	if _lines.is_empty():
		return
	_playing = false
	set_process(false)
	intro_layer.call("play")


func open_at_line(index: int, complete: bool = true) -> bool:
	if _lines.is_empty():
		return false
	var clamped := clampi(index, 0, _lines.size() - 1)
	open()
	_show_line(clamped, complete, false)
	return true


func open_from_slot(slot_index: int) -> bool:
	var data := StorySaveStore.read_slot(slot_index)
	if data.is_empty():
		return false
	open()
	_apply_save_data(data)
	return true


func close() -> void:
	_playing = false
	set_process(false)
	intro_layer.call("cancel")
	_cancel_visual_transitions()
	_waiting_icon_visible(false)
	_hide_explanation()
	_hide_all_panels()
	_save_read_history()


func _process(delta: float) -> void:
	if waiting_icon.visible and _playing and not _overlay_open and not _ui_hidden:
		_wheat_phase = fmod(_wheat_phase + delta / WHEAT_CYCLE_SECONDS, 1.0)
		_apply_wheat_phase()
	if not _playing or _overlay_open or _ui_hidden:
		return
	if _visible_chars < float(_full_text.length()):
		if _skip_mode and _can_skip_current_line():
			_visible_chars = float(_full_text.length())
			_auto_elapsed = 0.0
			_refresh_typed_text()
		else:
			_visible_chars = minf(
				float(_full_text.length()),
				_visible_chars + delta / maxf(_char_interval, 0.001)
			)
			_refresh_typed_text()
			if _visible_chars < float(_full_text.length()):
				return

	if _skip_mode:
		if not _can_skip_current_line():
			_set_skip_mode(false)
			return
		_auto_elapsed += delta
		if _auto_elapsed >= SKIP_DELAY:
			advance()
	elif _auto_mode:
		_auto_elapsed += delta
		var delay := _auto_base_delay + float(_full_text.length()) * _auto_char_delay
		if _auto_elapsed >= delay:
			advance()


func advance() -> void:
	if (
		not _playing
		or _overlay_open
		or _ui_hidden
		or bool(intro_layer.call("is_playing"))
	):
		return
	if _visible_chars < float(_full_text.length()):
		_complete_current_line()
		return
	_mark_line_read(_line_index)
	_maybe_auto_save(false)
	if _line_index + 1 < _lines.size():
		_line_index += 1
		_auto_elapsed = 0.0
		_show_line(_line_index, false, true)
		return
	_finished = true
	_playing = false
	_maybe_auto_save(true)
	_save_read_history()
	close()
	close_requested.emit()


func _show_line(index: int, complete: bool, animate_visual: bool = true) -> void:
	if index < 0 or index >= _lines.size():
		return
	_line_index = index
	var entry: Dictionary = _lines[index]
	_current_speaker = String(entry.get("speaker", ""))
	_full_text = String(entry.get("text", entry.get("raw_text", "")))
	_visible_chars = float(_full_text.length()) if complete else 0.0
	_auto_elapsed = 0.0
	_wheat_phase = 0.0
	speaker_label.text = _current_speaker
	speaker_label.visible = not _current_speaker.is_empty()
	_apply_text_fit(_full_text)
	_apply_visual(entry, animate_visual)
	_refresh_typed_text()


func _apply_text_fit(text: String) -> void:
	var fitted_size := MAX_FONT_SIZE
	message_label.add_theme_font_size_override("font_size", fitted_size)
	message_label.text = text
	var available_height := maxf(message_label.size.y, 1.0)
	while fitted_size > MIN_FONT_SIZE:
		var line_count := message_label.get_line_count()
		var line_height := maxf(float(message_label.get_line_height()), 1.0)
		var visible_line_capacity := maxi(int(floor(available_height / line_height)), 1)
		if line_count <= visible_line_capacity:
			break
		fitted_size -= 1
		message_label.add_theme_font_size_override("font_size", fitted_size)


func _refresh_typed_text() -> void:
	var visible_count := mini(ceili(_visible_chars), _full_text.length())
	message_label.text = _full_text.substr(0, visible_count)
	_waiting_icon_visible(visible_count >= _full_text.length())


func _complete_current_line() -> void:
	_visible_chars = float(_full_text.length())
	_auto_elapsed = 0.0
	_refresh_typed_text()


func _visual_signature(entry: Dictionary) -> String:
	var visual: Dictionary = entry.get("visual", {})
	return "%s|%s" % [
		String(visual.get("kind", "背景")),
		String(visual.get("resource_path", "")),
	]


func _apply_visual(entry: Dictionary, animate_visual: bool = true) -> void:
	if not animate_visual:
		_cancel_visual_transitions()
	var target_signature := _visual_signature(entry)
	if animate_visual and _scene_transition_phase == "out":
		if target_signature != _current_main_signature:
			_scene_transition_entry = entry
			_scene_transition_target = target_signature
			return
		_cancel_scene_transition_to_current()
	if (
		animate_visual
		and not _current_main_signature.is_empty()
		and target_signature != _current_main_signature
	):
		_start_scene_transition(entry, target_signature)
		return
	var same_main := (
		not _current_main_signature.is_empty()
		and target_signature == _current_main_signature
	)
	_apply_main_visual(entry, animate_visual and same_main)
	_current_main_signature = target_signature


func _start_scene_transition(entry: Dictionary, target_signature: String) -> void:
	_scene_transition_entry = entry
	_scene_transition_target = target_signature
	if _scene_transition_phase == "out":
		return
	_kill_scene_tween()
	scene_fade.visible = true
	var start_alpha := clampf(scene_fade.color.a, 0.0, 1.0)
	_scene_transition_phase = "out"
	_scene_tween = create_tween()
	_scene_tween.tween_property(
		scene_fade,
		"color:a",
		1.0,
		maxf(SCENE_FADE_OUT_SECONDS * (1.0 - start_alpha), 0.04)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_scene_tween.tween_callback(Callable(self, "_commit_scene_transition"))


func _commit_scene_transition() -> void:
	if _scene_transition_phase != "out":
		return
	var entry := _scene_transition_entry
	_current_main_signature = _scene_transition_target
	_apply_main_visual(entry, false)
	_scene_tween = null
	_begin_scene_fade_in()


func _begin_scene_fade_in() -> void:
	_kill_scene_tween()
	_scene_transition_phase = "in"
	_scene_tween = create_tween()
	_scene_tween.tween_property(
		scene_fade,
		"color:a",
		0.0,
		SCENE_FADE_IN_SECONDS
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_scene_tween.tween_callback(Callable(self, "_finish_scene_transition"))


func _finish_scene_transition() -> void:
	_scene_transition_phase = ""
	_scene_transition_target = ""
	_scene_transition_entry = {}
	_scene_tween = null
	scene_fade.visible = false
	scene_fade.color = Color(0, 0, 0, 0)


func _cancel_scene_transition_to_current() -> void:
	_kill_scene_tween()
	_scene_transition_target = ""
	_scene_transition_entry = {}
	if not scene_fade.visible or scene_fade.color.a <= 0.001:
		_finish_scene_transition()
		return
	_scene_transition_phase = "in"
	_scene_tween = create_tween()
	_scene_tween.tween_property(
		scene_fade,
		"color:a",
		0.0,
		maxf(SCENE_FADE_OUT_SECONDS * scene_fade.color.a, 0.04)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_scene_tween.tween_callback(Callable(self, "_finish_scene_transition"))


func _kill_scene_tween() -> void:
	if _scene_tween != null:
		_scene_tween.kill()
		_scene_tween = null


func _kill_sprite_tween() -> void:
	if _sprite_tween != null:
		_sprite_tween.kill()
		_sprite_tween = null


func _cancel_visual_transitions() -> void:
	_kill_scene_tween()
	_kill_sprite_tween()
	_scene_transition_phase = ""
	_scene_transition_target = ""
	_scene_transition_entry = {}
	scene_fade.visible = false
	scene_fade.color = Color(0, 0, 0, 0)
	if sprite_layer.visible:
		sprite_layer.modulate = Color.WHITE


func _apply_main_visual(entry: Dictionary, animate_sprites: bool) -> void:
	var visual: Dictionary = entry.get("visual", {})
	var kind := String(visual.get("kind", "背景"))
	var texture := _load_texture(String(visual.get("resource_path", "")))
	var item_texture := _load_item_texture(entry.get("item"))
	if kind == "CG":
		cg_layer.texture = texture
		cg_layer.visible = true
		background.visible = false
		_transition_sprites([], false)
		_apply_item_texture(item_texture)
		return
	background.texture = texture
	background.visible = true
	cg_layer.visible = false
	cg_layer.texture = null
	if item_texture != null:
		if animate_sprites:
			_apply_item_texture(null)
			_transition_sprites(
				[],
				true,
				Callable(self, "_apply_item_texture").bind(item_texture)
			)
		else:
			_transition_sprites([], false)
			_apply_item_texture(item_texture)
	else:
		_apply_item_texture(null)
		_transition_sprites(
			_collect_sprites(entry.get("sprites", [])),
			animate_sprites
		)


func _collect_sprites(raw_sprites: Variant) -> Array[Dictionary]:
	var active_sprites: Array[Dictionary] = []
	if not raw_sprites is Array:
		return active_sprites
	for value in raw_sprites:
		if not value is Dictionary:
			continue
		var sprite_data := value as Dictionary
		var character := String(sprite_data.get("character", "满穗"))
		if character == "良":
			continue
		var texture := _load_texture(String(sprite_data.get("resource_path", "")))
		if texture == null:
			continue
		active_sprites.append({
			"texture": texture,
			"resource_path": String(sprite_data.get("resource_path", "")),
		})
	if active_sprites.is_empty():
		return []
	var placed_sprites: Array[Dictionary] = []
	if active_sprites.size() == 1:
		placed_sprites.append({
			"slot": "right",
			"center_x": SOLO_SPRITE_CENTER_X,
			"texture": active_sprites[0]["texture"],
			"resource_path": active_sprites[0]["resource_path"],
		})
	else:
		placed_sprites.append({
			"slot": "left",
			"center_x": LEFT_SPRITE_CENTER_X,
			"texture": active_sprites[0]["texture"],
			"resource_path": active_sprites[0]["resource_path"],
		})
		placed_sprites.append({
			"slot": "right",
			"center_x": RIGHT_SPRITE_CENTER_X,
			"texture": active_sprites[1]["texture"],
			"resource_path": active_sprites[1]["resource_path"],
		})
	return placed_sprites


func _sprites_signature(sprites: Array[Dictionary]) -> String:
	var parts: Array[String] = []
	for sprite_data in sprites:
		parts.append("%s:%s" % [
			String(sprite_data.get("slot", "")),
			String(sprite_data.get("resource_path", "")),
		])
	return "|".join(PackedStringArray(parts))


func _displayed_sprites_signature() -> String:
	var parts: Array[String] = []
	if left_sprite.visible and left_sprite.texture != null:
		parts.append("left:%s" % left_sprite.texture.resource_path)
	if right_sprite.visible and right_sprite.texture != null:
		parts.append("right:%s" % right_sprite.texture.resource_path)
	return "|".join(PackedStringArray(parts))


func _transition_sprites(
	desired_sprites: Array[Dictionary],
	animate: bool,
	on_finished: Callable = Callable()
) -> void:
	var desired_signature := _sprites_signature(desired_sprites)
	var current_signature := _displayed_sprites_signature()
	_kill_sprite_tween()
	if not animate:
		_place_sprite_list(desired_sprites, 1.0)
		if on_finished.is_valid():
			on_finished.call()
		return
	if desired_signature == current_signature:
		if desired_sprites.is_empty():
			_hide_all_sprites()
		elif sprite_layer.modulate.a < 0.999:
			_start_sprite_fade_in()
		else:
			sprite_layer.modulate = Color.WHITE
		if on_finished.is_valid():
			on_finished.call()
		return
	var current_alpha := sprite_layer.modulate.a if sprite_layer.visible else 0.0
	if not current_signature.is_empty() and sprite_layer.visible and current_alpha > 0.001:
		_sprite_tween = create_tween()
		_sprite_tween.tween_property(
			sprite_layer,
			"modulate:a",
			0.0,
			maxf(SPRITE_FADE_OUT_SECONDS * current_alpha, 0.04)
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_sprite_tween.tween_callback(
			Callable(self, "_finish_sprite_fade_out").bind(desired_sprites, on_finished)
		)
		return
	_finish_sprite_fade_out(desired_sprites, on_finished)


func _finish_sprite_fade_out(
	desired_sprites: Array[Dictionary],
	on_finished: Callable
) -> void:
	_place_sprite_list(desired_sprites, 0.0)
	if on_finished.is_valid():
		on_finished.call()
	if desired_sprites.is_empty():
		_sprite_tween = null
		return
	_start_sprite_fade_in()


func _start_sprite_fade_in() -> void:
	if not sprite_layer.visible or _displayed_sprites_signature().is_empty():
		_sprite_tween = null
		return
	var start_alpha := clampf(sprite_layer.modulate.a, 0.0, 1.0)
	if start_alpha >= 0.999:
		sprite_layer.modulate = Color.WHITE
		_sprite_tween = null
		return
	_sprite_tween = create_tween()
	_sprite_tween.tween_property(
		sprite_layer,
		"modulate:a",
		1.0,
		maxf(SPRITE_FADE_IN_SECONDS * (1.0 - start_alpha), 0.04)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sprite_tween.tween_callback(Callable(self, "_finish_sprite_fade_in"))


func _finish_sprite_fade_in() -> void:
	sprite_layer.modulate = Color.WHITE
	_sprite_tween = null


func _place_sprite_list(sprites: Array[Dictionary], alpha: float) -> void:
	for target in [left_sprite, right_sprite]:
		target.texture = null
		target.visible = false
		target.modulate = Color.WHITE
	for sprite_data in sprites:
		var slot := String(sprite_data.get("slot", ""))
		var target := left_sprite if slot == "left" else right_sprite
		_place_sprite(
			target,
			sprite_data.get("texture") as Texture2D,
			float(sprite_data.get("center_x", SOLO_SPRITE_CENTER_X))
		)
	sprite_layer.visible = not sprites.is_empty()
	sprite_layer.modulate = Color(1, 1, 1, clampf(alpha, 0.0, 1.0) if sprite_layer.visible else 1.0)


func _place_sprite(target: TextureRect, texture: Texture2D, center_x: float) -> void:
	if texture == null:
		return
	target.texture = texture
	var source_size := texture.get_size()
	var display_size := source_size * SPRITE_SCALE
	target.position = Vector2(
		center_x - display_size.x * 0.5,
		SPRITE_TOP_Y
	)
	target.size = display_size
	target.visible = true


func _hide_all_sprites() -> void:
	for sprite in [left_sprite, right_sprite]:
		sprite.texture = null
		sprite.visible = false
		sprite.modulate = Color.WHITE
	sprite_layer.visible = false
	sprite_layer.modulate = Color.WHITE


func _load_item_texture(raw_item: Variant) -> Texture2D:
	if not raw_item is Dictionary:
		return null
	var item_data := raw_item as Dictionary
	return _load_texture(String(item_data.get("resource_path", "")))


func _apply_item_texture(texture: Texture2D) -> void:
	item_card.texture = texture
	item_card.visible = texture != null
	if texture != null:
		var source_size := texture.get_size()
		var max_side := 500.0
		var scale := minf(1.0, max_side / maxf(maxf(source_size.x, source_size.y), 1.0))
		item_card.size = source_size * scale
		item_card.position = Vector2(960.0, 350.0) - item_card.size * 0.5


func _load_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D
	var texture := load(path) as Texture2D
	if texture == null:
		push_warning("序章素材加载失败: %s" % path)
	_texture_cache[path] = texture
	return texture


func _waiting_icon_visible(show_icon: bool) -> void:
	waiting_icon.visible = show_icon
	if show_icon:
		_layout_wheat_at_text_end()
		_apply_wheat_phase()


func _layout_wheat_at_text_end() -> void:
	if _full_text.is_empty():
		return
	var font := message_label.get_theme_font("font")
	var font_size := message_label.get_theme_font_size("font_size")
	var paragraph := TextParagraph.new()
	paragraph.width = message_label.size.x
	paragraph.break_flags = (
		TextServer.BREAK_MANDATORY
		| TextServer.BREAK_WORD_BOUND
		| TextServer.BREAK_ADAPTIVE
		| TextServer.BREAK_TRIM_EDGE_SPACES
	)
	paragraph.add_string(
		_full_text,
		font,
		font_size,
		"zh"
	)
	var last_line := maxi(paragraph.get_line_count() - 1, 0)
	var last_line_width := paragraph.get_line_width(last_line)
	var line_height := maxf(float(message_label.get_line_height()), waiting_icon.size.y)
	var line_top := float(last_line) * line_height
	var icon_center_offset := (line_height - waiting_icon.size.y) * 0.5
	var target_position := message_label.position + Vector2(
		last_line_width + WHEAT_GAP_X,
		line_top + maxf(icon_center_offset, 0.0) + WHEAT_OFFSET_Y
	)
	target_position.x = minf(target_position.x, 1908.0 - waiting_icon.size.x)
	target_position.y = clampf(
		target_position.y,
		message_label.position.y,
		message_label.position.y + message_label.size.y - waiting_icon.size.y
	)
	waiting_icon.position = target_position


func _apply_wheat_phase() -> void:
	var glow := 0.5 + 0.5 * cos(TAU * _wheat_phase)
	var value := lerpf(WHEAT_DIM_VALUE, WHEAT_BRIGHT_VALUE, glow)
	var alpha := lerpf(WHEAT_DIM_ALPHA, WHEAT_BRIGHT_ALPHA, glow)
	waiting_icon.modulate = Color(value, value, value, alpha)


func _reset_stage() -> void:
	_cancel_visual_transitions()
	_current_main_signature = ""
	background.texture = null
	background.visible = false
	cg_layer.texture = null
	cg_layer.visible = false
	_hide_all_sprites()
	item_card.texture = null
	item_card.visible = false
	dialog.visible = true
	_current_speaker = ""
	speaker_label.text = ""
	speaker_label.visible = false
	message_label.text = ""
	_wheat_phase = 0.0
	_waiting_icon_visible(false)


func _connect_buttons() -> void:
	for node_name in BUTTON_ACTIONS:
		var button := get_node_or_null("%" + String(node_name)) as TextureButton
		if button == null:
			continue
		var action: StringName = BUTTON_ACTIONS[node_name]
		var texture_name := String(BUTTON_TEXTURE_NAMES[node_name])
		button.set_meta("texture_name", texture_name)
		button.set_meta("action", action)
		button.pressed.connect(_on_menu_button.bind(action))
		button.mouse_entered.connect(_show_explanation.bind(action))
		button.mouse_exited.connect(_hide_explanation)
		button.focus_entered.connect(_show_explanation.bind(action))
		button.focus_exited.connect(_hide_explanation)
		_buttons[node_name] = button
		_apply_button_state(button, false)

	for index in BUTTON_ORDER.size():
		var button := _buttons.get(BUTTON_ORDER[index]) as TextureButton
		if button == null:
			continue
		var previous_name := BUTTON_ORDER[wrapi(index - 1, 0, BUTTON_ORDER.size())]
		var next_name := BUTTON_ORDER[wrapi(index + 1, 0, BUTTON_ORDER.size())]
		button.focus_neighbor_left = button.get_path_to(_buttons[previous_name])
		button.focus_neighbor_right = button.get_path_to(_buttons[next_name])


func _apply_button_state(button: TextureButton, active: bool) -> void:
	var texture_name := String(button.get_meta("texture_name", "flowchart"))
	var normal := _load_button_texture(texture_name, "confirm" if active else "normal")
	var click := _load_button_texture(texture_name, "click")
	button.texture_normal = normal
	button.texture_hover = normal
	button.texture_pressed = click
	button.texture_focused = normal
	button.texture_disabled = _load_button_texture(texture_name, "normal")
	button.set_meta("active_state", active)


func _load_button_texture(texture_name: String, state: String) -> Texture2D:
	var key := "%s:%s" % [texture_name, state]
	if _button_textures.has(key):
		return _button_textures[key] as Texture2D
	var path := (
		"res://assets/ui/story/dialog/dialog_menu_button_%s_%s.png"
		% [texture_name, state]
	)
	var texture := load(path) as Texture2D
	_button_textures[key] = texture
	return texture


func _show_explanation(action: StringName) -> void:
	if _ui_hidden or _overlay_open:
		return
	var button: TextureButton
	for node_name in BUTTON_ACTIONS:
		if BUTTON_ACTIONS[node_name] == action:
			button = _buttons.get(node_name) as TextureButton
			break
	if button == null:
		return
	var explanation := String(BUTTON_EXPLANATIONS.get(action, ""))
	if action == &"skip":
		explanation = "快进已读剧情" if _configured_skip_mode == "read" else "快进全部剧情"
	explain_text.text = explanation
	var center_x := button.get_global_rect().get_center().x
	explain_image.position = Vector2(clampf(center_x - explain_image.size.x * 0.5, 16.0, 1505.0), 905.0)
	explain_image.visible = true


func _hide_explanation() -> void:
	explain_image.visible = false


func _on_advance_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			advance_area.accept_event()
			if _overlay_open:
				return
			if _ui_hidden:
				_set_ui_hidden(false)
				return
			advance()


func _on_menu_button(action: StringName) -> void:
	if _overlay_open:
		return
	if action != &"hide_ui":
		UiSound.play_enter()
	menu_action_requested.emit(action)
	match action:
		&"auto":
			_set_auto_mode(not _auto_mode)
		&"skip":
			_set_skip_mode(not _skip_mode)
		&"flowchart":
			_open_plotmap()
		&"load":
			_open_save_load_panel("load")
		&"save":
			_open_save_panel_with_capture()
		&"history":
			_open_backlog()
		&"settings":
			_open_settings()
		&"hide_ui":
			_set_ui_hidden(true)


func _set_auto_mode(enabled: bool) -> void:
	if enabled and _skip_mode:
		_skip_mode = false
		var skip_button := _buttons.get(&"SkipButton") as TextureButton
		if skip_button != null:
			_apply_button_state(skip_button, false)
		set_meta("skip_mode_enabled", false)
	_auto_mode = enabled
	_auto_elapsed = 0.0
	set_meta("auto_mode_enabled", _auto_mode)
	var auto_button := _buttons.get(&"AutoButton") as TextureButton
	if auto_button != null:
		_apply_button_state(auto_button, _auto_mode)


func _set_skip_mode(enabled: bool) -> void:
	if enabled and _auto_mode:
		_auto_mode = false
		var auto_button := _buttons.get(&"AutoButton") as TextureButton
		if auto_button != null:
			_apply_button_state(auto_button, false)
		set_meta("auto_mode_enabled", false)
	_skip_mode = enabled
	_auto_elapsed = 0.0
	set_meta("skip_mode_enabled", _skip_mode)
	var skip_button := _buttons.get(&"SkipButton") as TextureButton
	if skip_button != null:
		_apply_button_state(skip_button, _skip_mode)


func _can_skip_current_line() -> bool:
	if _configured_skip_mode == "all":
		return true
	return _read_lines.has(_line_index)


func _mark_line_read(index: int) -> void:
	if _read_lines.has(index):
		return
	_read_lines[index] = true
	_read_since_save += 1
	if _read_since_save >= 16:
		_save_read_history()


func _set_ui_hidden(hidden: bool) -> void:
	_ui_hidden = hidden
	dialog.visible = not hidden
	_hide_explanation()
	set_meta("ui_hidden", hidden)
	if hidden:
		get_viewport().gui_release_focus()


func _open_plotmap() -> void:
	if _begin_overlay(plotmap_panel, &"flowchart"):
		plotmap_panel.call("open", _line_index, _lines.size(), _read_lines.size())


func _open_backlog() -> void:
	if _begin_overlay(backlog_panel, &"history"):
		backlog_panel.call("open", _build_history_entries())


func _open_settings() -> void:
	if _begin_overlay(settings_screen, &"settings"):
		settings_screen.call("open")


func _open_save_load_panel(mode: String) -> void:
	if _begin_overlay(save_load_panel, StringName(mode)):
		save_load_panel.call("open", mode)


func _open_save_panel_with_capture() -> void:
	if _overlay_open:
		return
	_overlay_open = true
	_active_panel = save_load_panel
	_active_panel_kind = &"saving_capture"
	_hide_explanation()
	await get_tree().process_frame
	if not visible or _active_panel_kind != &"saving_capture":
		return
	_pending_save_capture = null
	if DisplayServer.get_name() != "headless":
		var frame := get_viewport().get_texture().get_image()
		if frame != null and not frame.is_empty():
			_pending_save_capture = frame.duplicate() as Image
	_active_panel_kind = &"save"
	dialog.visible = false
	save_load_panel.call("open", "save")


func _begin_overlay(panel: Control, kind: StringName) -> bool:
	if _overlay_open or panel == null:
		return false
	_overlay_open = true
	_active_panel = panel
	_active_panel_kind = kind
	dialog.visible = false
	_hide_explanation()
	return true


func _finish_overlay(release_focus: bool = true) -> void:
	if is_instance_valid(_active_panel):
		_active_panel.call("close")
	_overlay_open = false
	_active_panel = null
	_active_panel_kind = &""
	_pending_save_capture = null
	dialog.visible = not _ui_hidden
	if release_focus:
		get_viewport().gui_release_focus()


func _on_panel_closed() -> void:
	_finish_overlay()


func _on_plotmap_chapter_selected(chapter_id: StringName) -> void:
	_finish_overlay()
	if chapter_id != &"L0":
		return
	# 当前版本只有“良·序章”，选择已解锁节点后返回当前阅读位置。
	_flash_explanation("当前章节：良·序章")


func _on_settings_close_requested(return_to_title: bool) -> void:
	if is_instance_valid(settings_screen):
		settings_screen.call("close")
	_finish_overlay()
	_load_runtime_settings()
	if return_to_title:
		close()
		close_requested.emit()


func _on_save_load_slot_selected(slot_index: int) -> void:
	var mode := String(save_load_panel.get("mode"))
	if mode == "save":
		var data := _build_save_data()
		var error := StorySaveStore.write_slot(slot_index, data, _pending_save_capture)
		if error == OK:
			save_load_panel.call("refresh")
			save_load_panel.call(
				"show_status",
				"已保存到 %s" % StorySaveStore.slot_label(slot_index),
				true
			)
		else:
			save_load_panel.call(
				"show_status",
				"保存失败，错误码 %d" % error,
				false
			)
		return

	var data := StorySaveStore.read_slot(slot_index)
	if data.is_empty():
		save_load_panel.call("show_status", "读取失败：存档数据无效", false)
		return
	_finish_overlay(false)
	_apply_save_data(data)


func _build_save_data() -> Dictionary:
	var entry := _lines[_line_index] if _line_index < _lines.size() else {}
	var ratio := 1.0
	if not _full_text.is_empty():
		ratio = clampf(_visible_chars / float(_full_text.length()), 0.0, 1.0)
	var excerpt := String(entry.get("text", _full_text)).left(120)
	return {
		"version": 1,
		"chapter_title": "良·序章",
		"line_index": _line_index,
		"source_line": int(entry.get("line", 0)),
		"shot": String(entry.get("shot", "")),
		"speaker": String(entry.get("speaker", "")),
		"excerpt": excerpt,
		"complete": _visible_chars >= float(_full_text.length()),
		"typing_ratio": ratio,
		"saved_at": Time.get_datetime_string_from_system(false, true).replace("T", " "),
	}


func _apply_save_data(data: Dictionary) -> void:
	if _lines.is_empty():
		return
	var index := clampi(int(data.get("line_index", 0)), 0, _lines.size() - 1)
	var ratio := clampf(float(data.get("typing_ratio", 1.0)), 0.0, 1.0)
	if bool(data.get("complete", true)):
		ratio = 1.0
	_set_auto_mode(false)
	_set_skip_mode(false)
	_finished = false
	_playing = true
	_ui_hidden = false
	dialog.visible = true
	_show_line(index, false, false)
	_visible_chars = float(_full_text.length()) * ratio
	_auto_elapsed = 0.0
	_refresh_typed_text()
	set_process(true)
	get_viewport().gui_release_focus()


func _maybe_auto_save(force: bool) -> void:
	if not force and (_line_index + 1) % 10 != 0:
		return
	var data := _build_save_data()
	data["is_auto_save"] = true
	var error := StorySaveStore.write_slot(0, data)
	if error != OK:
		push_warning("自动存档失败: err=%d" % error)


func _build_history_entries() -> Array:
	var entries: Array = []
	var last_index := mini(_line_index, _lines.size() - 1)
	for index in last_index + 1:
		entries.append(_lines[index])
	return entries


func _flash_explanation(message: String) -> void:
	explain_text.text = message
	explain_image.position = Vector2(
		clampf(960.0 - explain_image.size.x * 0.5, 16.0, 1505.0),
		905.0
	)
	explain_image.visible = true
	var timer := get_tree().create_timer(1.2)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(explain_image):
			explain_image.visible = false
	)


func _hide_all_panels() -> void:
	_overlay_open = false
	_active_panel = null
	_active_panel_kind = &""
	for panel in [save_load_panel, backlog_panel, plotmap_panel, settings_screen]:
		if is_instance_valid(panel):
			panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if bool(intro_layer.call("is_playing")):
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			close()
			close_requested.emit()
			return
		if (
			event.is_action_pressed("ui_accept")
			or event.is_action_pressed("ui_right")
		):
			get_viewport().set_input_as_handled()
			if bool(intro_layer.call("can_finish_early")):
				intro_layer.call("finish")
			return
	if _overlay_open:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _ui_hidden:
			_set_ui_hidden(false)
		else:
			close()
			close_requested.emit()
		return
	if _ui_hidden:
		if (
			event.is_action_pressed("ui_accept")
			or event.is_action_pressed("ui_right")
		):
			get_viewport().set_input_as_handled()
			_set_ui_hidden(false)
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is BaseButton and is_ancestor_of(focus_owner):
		return
	if (
		event.is_action_pressed("ui_accept")
		or event.is_action_pressed("ui_right")
	):
		get_viewport().set_input_as_handled()
		advance()


func set_line_for_test(
	index: int,
	complete: bool = true,
	animate_visual: bool = false
) -> void:
	if index < 0 or index >= _lines.size():
		return
	intro_layer.call("cancel")
	_playing = false
	_finished = false
	_ui_hidden = false
	dialog.visible = true
	_set_auto_mode(false)
	_set_skip_mode(false)
	set_process(false)
	if not animate_visual:
		_cancel_visual_transitions()
	_show_line(index, complete, animate_visual)


func set_char_interval_for_test(seconds: float) -> void:
	_char_interval = maxf(seconds, 0.001)


func set_wheat_phase_for_test(phase: float) -> void:
	_wheat_phase = fposmod(phase, 1.0)
	_apply_wheat_phase()


func resume_after_test() -> void:
	if _finished:
		return
	if bool(intro_layer.call("is_playing")):
		intro_layer.call("cancel")
	_playing = true
	set_process(true)


func is_intro_playing() -> bool:
	return bool(intro_layer.call("is_playing"))


func get_intro_timeline_state() -> Dictionary:
	return intro_layer.call("get_timeline_state")


func set_intro_time_for_test(time_seconds: float) -> void:
	_playing = false
	set_process(false)
	intro_layer.call("set_time_for_test", time_seconds)


func finish_intro_for_test() -> void:
	intro_layer.call("cancel")
	if not _finished and visible:
		_playing = true
		set_process(true)


func _on_intro_finished() -> void:
	if not visible or _finished:
		return
	_playing = true
	set_process(true)


func get_visible_text() -> String:
	return message_label.text


func get_full_text() -> String:
	return _full_text


func get_current_speaker() -> String:
	return _current_speaker


func get_active_line() -> int:
	return _line_index


func get_source_line() -> int:
	if _line_index < 0 or _line_index >= _lines.size():
		return 0
	return int(_lines[_line_index].get("line", 0))


func get_current_shot() -> String:
	if _line_index < 0 or _line_index >= _lines.size():
		return ""
	return String(_lines[_line_index].get("shot", ""))


func get_current_visual_kind() -> String:
	if _line_index < 0 or _line_index >= _lines.size():
		return ""
	var visual: Dictionary = _lines[_line_index].get("visual", {})
	return String(visual.get("kind", ""))


func get_line_count() -> int:
	return _lines.size()


func get_render_state_for_test() -> Dictionary:
	return {
		"background_visible": background.visible,
		"background_item": background,
		"cg_visible": cg_layer.visible,
		"cg_item": cg_layer,
		"sprite_layer_visible": sprite_layer.visible,
		"sprite_layer_item": sprite_layer,
		"left_sprite_visible": left_sprite.visible,
		"left_sprite_item": left_sprite,
		"right_sprite_visible": right_sprite.visible,
		"right_sprite_item": right_sprite,
		"item_visible": item_card.visible,
		"scene_fade_visible": scene_fade.visible,
		"scene_fade_alpha": scene_fade.color.a,
	}


func get_transition_state_for_test() -> Dictionary:
	return {
		"scene_phase": _scene_transition_phase,
		"scene_target": _scene_transition_target,
		"scene_fade_visible": scene_fade.visible,
		"scene_fade_alpha": scene_fade.color.a,
		"scene_tween_active": _scene_tween != null,
		"sprite_layer_alpha": sprite_layer.modulate.a,
		"sprite_tween_active": _sprite_tween != null,
		"sprite_tween_running": _sprite_tween.is_running() if _sprite_tween != null else false,
		"sprite_tween_elapsed": _sprite_tween.get_total_elapsed_time() if _sprite_tween != null else 0.0,
		"current_main_signature": _current_main_signature,
	}


func is_playing() -> bool:
	return _playing


func is_finished() -> bool:
	return _finished


func is_auto_mode_enabled() -> bool:
	return _auto_mode


func is_skip_mode_enabled() -> bool:
	return _skip_mode


func is_ui_hidden() -> bool:
	return _ui_hidden


func is_overlay_open() -> bool:
	return _overlay_open


func get_overlay_kind() -> StringName:
	return _active_panel_kind


func get_active_panel() -> Control:
	return _active_panel


func get_history_count() -> int:
	return _build_history_entries().size()


func get_button(node_name: StringName) -> TextureButton:
	return _buttons.get(node_name) as TextureButton


func get_runtime_panel(panel_name: StringName) -> Control:
	match panel_name:
		&"save_load":
			return save_load_panel
		&"backlog":
			return backlog_panel
		&"plotmap":
			return plotmap_panel
		&"settings":
			return settings_screen
		_:
			return null
