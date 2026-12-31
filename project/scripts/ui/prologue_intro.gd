extends Control
## 序章入场演出：右侧斜切人物画面、左侧墨纹横带与章节题签。

signal finished

const TOTAL_DURATION := 5.2
const PANEL_FADE_END := 0.68
const BAND_START := 0.22
const BAND_END := 1.18
const TEXT_START := 0.58
const TEXT_END := 1.78
const META_START := 1.02
const META_END := 1.98
const GLOW_START := 1.34
const GLOW_END := 2.18
const HOLD_END := 4.02
const TEXT_SLIDE_DISTANCE := 460.0
const META_SLIDE_DISTANCE := 180.0
const MIN_SKIP_TIME := 1.9

@onready var backdrop: ColorRect = %Backdrop
@onready var character_panel: TextureRect = %CharacterPanel
@onready var ink_band: ColorRect = %InkBand
@onready var text_group: Control = %TextGroup
@onready var chapter_meta: Control = %ChapterMeta
@onready var meta_chapter: Label = %MetaChapter
@onready var meta_prologue: Label = %MetaPrologue
@onready var chapter_title: Label = %ChapterTitle
@onready var title_glow: Label = %TitleGlow
@onready var year_label: Label = %YearLabel
@onready var year_glow: Label = %YearGlow

var _playing := false
var _elapsed := 0.0
var _text_group_final_position := Vector2.ZERO
var _chapter_meta_final_position := Vector2.ZERO


func _ready() -> void:
	_text_group_final_position = text_group.position
	_chapter_meta_final_position = chapter_meta.position
	visible = false
	set_process(false)


func play() -> void:
	visible = true
	modulate = Color.WHITE
	_elapsed = 0.0
	_playing = true
	set_process(true)
	_apply_time(0.0)


func finish() -> void:
	if not _playing:
		return
	_playing = false
	set_process(false)
	modulate = Color.WHITE
	visible = false
	finished.emit()


func cancel() -> void:
	_playing = false
	set_process(false)
	modulate = Color.WHITE
	visible = false


func is_playing() -> bool:
	return _playing


func can_finish_early() -> bool:
	return _playing and _elapsed >= MIN_SKIP_TIME


func _process(delta: float) -> void:
	if not _playing:
		return
	_elapsed = minf(_elapsed + delta, TOTAL_DURATION)
	_apply_time(_elapsed)
	if _elapsed >= TOTAL_DURATION:
		finish()


func _gui_input(event: InputEvent) -> void:
	if (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
		and event.pressed
		and can_finish_early()
	):
		accept_event()
		finish()


func _apply_time(time_seconds: float) -> void:
	var panel_progress := clampf(time_seconds / PANEL_FADE_END, 0.0, 1.0)
	panel_progress = _ease_in_out_sine(panel_progress)
	var panel_material := character_panel.material as ShaderMaterial
	if panel_material != null:
		panel_material.set_shader_parameter("reveal", panel_progress)
		panel_material.set_shader_parameter("zoom", lerpf(1.075, 1.015, panel_progress))

	var band_progress := clampf(
		(time_seconds - BAND_START) / (BAND_END - BAND_START),
		0.0,
		1.0
	)
	band_progress = _ease_out_cubic(band_progress)
	var band_material := ink_band.material as ShaderMaterial
	if band_material != null:
		band_material.set_shader_parameter("band_reveal", band_progress)
		band_material.set_shader_parameter("band_opacity", 1.0)

	var text_progress := clampf(
		(time_seconds - TEXT_START) / (TEXT_END - TEXT_START),
		0.0,
		1.0
	)
	var text_alpha := smoothstep(0.0, 0.24, text_progress)
	text_group.position.x = _text_group_final_position.x - (
		TEXT_SLIDE_DISTANCE * (1.0 - _ease_out_cubic(text_progress))
	)
	text_group.modulate.a = text_alpha

	var meta_progress := clampf(
		(time_seconds - META_START) / (META_END - META_START),
		0.0,
		1.0
	)
	chapter_meta.position.x = _chapter_meta_final_position.x - (
		META_SLIDE_DISTANCE * (1.0 - _ease_out_cubic(meta_progress))
	)
	chapter_meta.modulate.a = smoothstep(0.0, 0.36, meta_progress)

	var glow_alpha := 0.0
	if time_seconds >= GLOW_START and time_seconds <= GLOW_END:
		var glow_progress := (time_seconds - GLOW_START) / (GLOW_END - GLOW_START)
		glow_alpha = pow(sin(glow_progress * PI), 2.0) * 0.78
	title_glow.modulate.a = glow_alpha
	year_glow.modulate.a = glow_alpha * 0.82

	var fade_alpha := 1.0
	if time_seconds > HOLD_END:
		var fade_progress := clampf(
			(time_seconds - HOLD_END) / (TOTAL_DURATION - HOLD_END),
			0.0,
			1.0
		)
		fade_alpha = 1.0 - _ease_in_out_sine(fade_progress)
	modulate.a = fade_alpha


func set_time_for_test(time_seconds: float) -> void:
	visible = true
	_playing = false
	set_process(false)
	_elapsed = clampf(time_seconds, 0.0, TOTAL_DURATION)
	_apply_time(_elapsed)


func get_timeline_state() -> Dictionary:
	var panel_material := character_panel.material as ShaderMaterial
	var band_material := ink_band.material as ShaderMaterial
	return {
		"elapsed": _elapsed,
		"playing": _playing,
		"overlay_alpha": modulate.a,
		"panel_reveal": float(panel_material.get_shader_parameter("reveal")),
		"panel_zoom": float(panel_material.get_shader_parameter("zoom")),
		"band_reveal": float(band_material.get_shader_parameter("band_reveal")),
		"text_x": text_group.position.x,
		"text_alpha": text_group.modulate.a,
		"meta_x": chapter_meta.position.x,
		"meta_alpha": chapter_meta.modulate.a,
		"glow_alpha": title_glow.modulate.a,
	}


func get_title_text() -> String:
	return chapter_title.text


func get_year_text() -> String:
	return year_label.text


func get_chapter_label_text() -> String:
	return meta_chapter.text


func get_prologue_label_text() -> String:
	return meta_prologue.text


func get_character_texture_size() -> Vector2:
	return character_panel.texture.get_size() if character_panel.texture != null else Vector2.ZERO


func _ease_out_cubic(value: float) -> float:
	var inverse := 1.0 - clampf(value, 0.0, 1.0)
	return 1.0 - inverse * inverse * inverse


func _ease_in_out_sine(value: float) -> float:
	return -(cos(PI * clampf(value, 0.0, 1.0)) - 1.0) * 0.5
