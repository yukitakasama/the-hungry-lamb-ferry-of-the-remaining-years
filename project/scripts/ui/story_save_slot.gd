extends TextureButton
## 原版 SaveLoadItem 档位卡片：空档、缩略图、时间、标题与摘要。

signal slot_pressed(slot_index: int)

const StorySaveStore := preload("res://scripts/ui/story_save_store.gd")
const TEX_OVERWRITE: Texture2D = preload(
	"res://assets/ui/story/panels/saveload/sl_data_sub_overwrite.png"
)
const TEX_LOAD: Texture2D = preload(
	"res://assets/ui/story/panels/saveload/sl_data_sub_load.png"
)

@onready var nodata_overlay: TextureRect = %NoDataOverlay
@onready var content: Control = %Content
@onready var preview: TextureRect = %Preview
@onready var title_label: Label = %TitleLabel
@onready var date_label: Label = %DateLabel
@onready var excerpt_label: Label = %ExcerptLabel
@onready var number_label: Label = %NumberLabel
@onready var action_badge: TextureRect = %ActionBadge

var slot_index := 0
var panel_mode := "load"
var has_data := false


func _ready() -> void:
	pressed.connect(_on_pressed)


func set_slot_data(
	new_slot_index: int,
	data: Dictionary,
	preview_texture: Texture2D,
	mode: String
) -> void:
	slot_index = new_slot_index
	panel_mode = mode
	has_data = not data.is_empty()
	nodata_overlay.visible = not has_data
	content.visible = has_data
	preview.visible = has_data and preview_texture != null
	action_badge.visible = has_data
	action_badge.texture = TEX_OVERWRITE if mode == "save" else TEX_LOAD
	number_label.text = StorySaveStore.slot_label(slot_index)

	if has_data:
		preview.texture = preview_texture
		title_label.text = String(data.get("chapter_title", "良·序章"))
		date_label.text = String(data.get("saved_at", ""))
		excerpt_label.text = String(data.get("excerpt", ""))
	else:
		preview.texture = null
		title_label.text = ""
		date_label.text = ""
		excerpt_label.text = ""

	var unavailable := not has_data and mode == "load"
	disabled = unavailable
	mouse_default_cursor_shape = (
		Control.CURSOR_ARROW if unavailable else Control.CURSOR_POINTING_HAND
	)
	tooltip_text = ""
	if not unavailable:
		tooltip_text = "%s %s" % [
			StorySaveStore.slot_label(slot_index),
			"读取" if mode == "load" else "保存",
		]


func _on_pressed() -> void:
	slot_pressed.emit(slot_index)
