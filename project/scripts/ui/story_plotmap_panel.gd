extends Control
## 原版剧情导图：显示六章节点、解锁条件与当前章节进度。

signal closed
signal chapter_selected(chapter_id: StringName)

const UiSound := preload("res://scripts/ui/ui_sound.gd")
const FONT_SEMIBOLD: FontFile = preload(
	"res://assets/ui/settings/fonts/source_han_serif_sc_semibold.otf"
)
const TEX_NODE_L: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_data_bg_L.png"
)
const TEX_NODE_BE: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_data_bg_BE.png"
)
const TEX_LOCK: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_data_lock_bg.png"
)
const TEX_UNLOCK_BG: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_unlockbg.png"
)
const TEX_TITLE_L0: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_data_title_L0.png"
)
const TEX_TITLE_L1: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_data_title_L1.png"
)
const TEX_TITLE_L2: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_data_title_L2.png"
)
const TEX_TITLE_L3: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_data_title_L3.png"
)
const TEX_TITLE_E1: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_data_title_E1.png"
)
const TEX_TITLE_S0: Texture2D = preload(
	"res://assets/ui/story/panels/plotmap/flowchart_data_title_S0.png"
)

const NODE_DEFINITIONS := [
	{
		"id": &"L0",
		"position": Vector2(0, 212),
		"background": TEX_NODE_L,
		"title": TEX_TITLE_L0,
		"unlocked": true,
		"unlock_text": "",
	},
	{
		"id": &"L1",
		"position": Vector2(598, 212),
		"background": TEX_NODE_L,
		"title": TEX_TITLE_L1,
		"unlocked": false,
		"unlock_text": "解锁条件：完成良·序章",
	},
	{
		"id": &"L2",
		"position": Vector2(1196, 212),
		"background": TEX_NODE_L,
		"title": TEX_TITLE_L2,
		"unlocked": false,
		"unlock_text": "解锁条件：完成良·第一章",
	},
	{
		"id": &"L3",
		"position": Vector2(1794, 212),
		"background": TEX_NODE_L,
		"title": TEX_TITLE_L3,
		"unlocked": false,
		"unlock_text": "解锁条件：完成良·第二章",
	},
	{
		"id": &"E1",
		"position": Vector2(1196, 0),
		"background": TEX_NODE_BE,
		"title": TEX_TITLE_E1,
		"unlocked": false,
		"unlock_text": "解锁条件：完成当前主线",
	},
	{
		"id": &"S0",
		"position": Vector2(1196, 424),
		"background": TEX_NODE_L,
		"title": TEX_TITLE_S0,
		"unlocked": false,
		"unlock_text": "解锁条件：完成良篇主线",
	},
]

@onready var map_canvas: Control = %MapCanvas
@onready var progress_label: Label = %ProgressLabel
@onready var progress_handle: TextureRect = %ProgressHandle
@onready var back_button: TextureButton = %BackButton

var _chapter_buttons: Dictionary = {}


func _ready() -> void:
	_build_map()
	back_button.pressed.connect(_on_back_pressed)
	back_button.mouse_entered.connect(func() -> void: UiSound.play_hover())
	visible = false


func open(current_line: int, total_lines: int, read_count: int) -> void:
	var ratio := 0.0
	if total_lines > 0:
		ratio = clampf(float(current_line + 1) / float(total_lines), 0.0, 1.0)
	var percent := int(round(ratio * 100.0))
	progress_label.text = "完成度：%d%%  ·  已读 %d/%d 句" % [
		percent,
		read_count,
		total_lines,
	]
	progress_handle.position.x = 1260.0 + 480.0 * ratio
	visible = true
	back_button.grab_focus()


func close() -> void:
	visible = false


func is_chapter_unlocked(chapter_id: StringName) -> bool:
	var button := _chapter_buttons.get(chapter_id) as TextureButton
	return button != null and bool(button.get_meta("unlocked", false))


func get_chapter_button(chapter_id: StringName) -> TextureButton:
	return _chapter_buttons.get(chapter_id) as TextureButton


func _build_map() -> void:
	for definition in NODE_DEFINITIONS:
		var node_data := definition as Dictionary
		var chapter_id: StringName = node_data["id"]
		var unlocked := bool(node_data["unlocked"])
		var button := TextureButton.new()
		button.name = "Chapter_%s" % String(chapter_id)
		button.position = node_data["position"]
		button.size = Vector2(548, 132)
		button.focus_mode = Control.FOCUS_ALL if unlocked else Control.FOCUS_NONE
		button.mouse_default_cursor_shape = (
			Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
		)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.texture_normal = node_data["background"]
		button.texture_hover = node_data["background"]
		button.texture_pressed = node_data["background"]
		button.texture_focused = node_data["background"]
		button.texture_disabled = node_data["background"]
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP
		button.set_meta("unlocked", unlocked)
		button.set_meta("chapter_id", chapter_id)
		if unlocked:
			button.pressed.connect(_on_chapter_pressed.bind(chapter_id))
			button.mouse_entered.connect(func() -> void: UiSound.play_hover())
		map_canvas.add_child(button)
		_chapter_buttons[chapter_id] = button

		var title := TextureRect.new()
		title.name = "Title"
		title.position = Vector2(93, 9)
		title.size = Vector2(362, 114)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		title.texture = node_data["title"]
		title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		title.stretch_mode = TextureRect.STRETCH_KEEP
		button.add_child(title)

		if not unlocked:
			_add_lock_overlay(button, String(node_data["unlock_text"]))


func _add_lock_overlay(button: TextureButton, unlock_text: String) -> void:
	var lock_background := TextureRect.new()
	lock_background.name = "LockBackground"
	lock_background.position = Vector2.ZERO
	lock_background.size = Vector2(548, 132)
	lock_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lock_background.texture = TEX_LOCK
	lock_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock_background.stretch_mode = TextureRect.STRETCH_SCALE
	button.add_child(lock_background)

	var unlock_background := TextureRect.new()
	unlock_background.name = "UnlockTextBackground"
	unlock_background.position = Vector2(35, 50)
	unlock_background.size = Vector2(478, 41)
	unlock_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unlock_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	unlock_background.texture = TEX_UNLOCK_BG
	unlock_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	unlock_background.stretch_mode = TextureRect.STRETCH_SCALE
	button.add_child(unlock_background)

	var unlock_label := Label.new()
	unlock_label.name = "UnlockText"
	unlock_label.position = Vector2(50, 54)
	unlock_label.size = Vector2(448, 33)
	unlock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unlock_label.add_theme_font_override("font", FONT_SEMIBOLD)
	unlock_label.add_theme_font_size_override("font_size", 23)
	unlock_label.add_theme_color_override("font_color", Color(0.08, 0.07, 0.06, 1))
	unlock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	unlock_label.text = unlock_text
	button.add_child(unlock_label)


func _on_chapter_pressed(chapter_id: StringName) -> void:
	UiSound.play_enter()
	close()
	chapter_selected.emit(chapter_id)


func _on_back_pressed() -> void:
	UiSound.play_exit()
	close()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
