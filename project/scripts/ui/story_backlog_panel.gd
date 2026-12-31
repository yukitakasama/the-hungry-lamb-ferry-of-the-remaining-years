extends Control
## 原版 BackLog 面板：按演出顺序显示当前进度之前的对白。

signal closed

const UiSound := preload("res://scripts/ui/ui_sound.gd")
const FONT_REGULAR: FontFile = preload(
	"res://assets/ui/story/fonts/source_han_serif_cn_regular.otf"
)
const FONT_BOLD: FontFile = preload(
	"res://assets/ui/story/fonts/source_han_serif_cn_bold.otf"
)
const SPEAKER_COLOR := Color(0.84, 0.73, 0.5, 1.0)
const TEXT_COLOR := Color(0.96, 0.95, 0.91, 1.0)

@onready var scroll: ScrollContainer = %HistoryScroll
@onready var list: VBoxContainer = %HistoryList
@onready var back_button: TextureButton = %BackButton
@onready var empty_label: Label = %EmptyLabel

var _history_item_count := 0


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	back_button.mouse_entered.connect(func() -> void: UiSound.play_hover())
	visible = false


func open(entries: Array) -> void:
	_clear_items()
	for entry in entries:
		if entry is Dictionary:
			_add_history_item(entry as Dictionary)
	_history_item_count = list.get_child_count()
	empty_label.visible = _history_item_count == 0
	visible = true
	back_button.grab_focus()
	_scroll_to_bottom.call_deferred()


func close() -> void:
	visible = false


func get_history_item_count() -> int:
	return _history_item_count


func _clear_items() -> void:
	for child in list.get_children():
		child.free()


func _add_history_item(entry: Dictionary) -> void:
	var margin := MarginContainer.new()
	margin.custom_minimum_size = Vector2(1540, 0)
	margin.add_theme_constant_override("margin_bottom", 22)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 28)
	margin.add_child(row)

	var speaker := Label.new()
	speaker.custom_minimum_size = Vector2(170, 0)
	speaker.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speaker.add_theme_font_override("font", FONT_BOLD)
	speaker.add_theme_font_size_override("font_size", 30)
	speaker.add_theme_color_override("font_color", SPEAKER_COLOR)
	speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speaker.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	speaker.text = String(entry.get("speaker", ""))
	row.add_child(speaker)

	var message := RichTextLabel.new()
	message.custom_minimum_size = Vector2(1280, 0)
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message.fit_content = true
	message.scroll_active = false
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.add_theme_font_override("normal_font", FONT_REGULAR)
	message.add_theme_font_size_override("normal_font_size", 36)
	message.add_theme_color_override("default_color", TEXT_COLOR)
	message.text = String(entry.get("text", entry.get("raw_text", "")))
	row.add_child(message)

	list.add_child(margin)


func _scroll_to_bottom() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(scroll) or not visible:
		return
	var scrollbar := scroll.get_v_scroll_bar()
	scroll.scroll_vertical = int(scrollbar.max_value)


func _on_back_pressed() -> void:
	UiSound.play_exit()
	close()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
