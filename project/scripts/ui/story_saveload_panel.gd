extends Control
## 原版 SaveLoad 面板：8 页 × 4 档，共 32 个真实存读档位。

signal closed
signal slot_selected(slot_index: int)
signal page_selected(page: int)

const SLOTS_PER_PAGE := 4
const PAGE_COUNT := 8
const SLOT_SCENE := preload("res://scenes/story_save_slot.tscn")
const StorySaveStore := preload("res://scripts/ui/story_save_store.gd")
const UiSound := preload("res://scripts/ui/ui_sound.gd")
const PAGE_NORMAL_TEXTURE: Texture2D = preload(
	"res://assets/ui/extra/extra_button_allbg_normal.png"
)
const PAGE_SELECTED_TEXTURE: Texture2D = preload(
	"res://assets/ui/extra/extra_button_allbg_confirm.png"
)
const PAGE_FONT: FontFile = preload(
	"res://assets/ui/settings/fonts/source_han_serif_sc_semibold.otf"
)
const CARD_START := Vector2(264.7, 175.1)
const CARD_SCALE := 0.8
const CARD_STEP := 353.6

@onready var save_title: TextureRect = %SaveTitle
@onready var load_title: TextureRect = %LoadTitle
@onready var slot_layer: Control = %SlotLayer
@onready var page_row: Control = %PageRow
@onready var back_button: TextureButton = %BackButton
@onready var status_label: Label = %StatusLabel

var mode := "load"
var current_page := 0
var slot_cards: Array[TextureButton] = []
var page_buttons: Array[TextureButton] = []
var _status_generation := 0


func _ready() -> void:
	_create_slot_cards()
	_create_page_buttons()
	back_button.pressed.connect(_on_back_pressed)
	back_button.mouse_entered.connect(func() -> void: UiSound.play_hover())
	_set_page_buttons_focus()
	visible = false


func open(panel_mode: String) -> void:
	mode = "save" if panel_mode == "save" else "load"
	save_title.visible = mode == "save"
	load_title.visible = mode == "load"
	status_label.text = ""
	status_label.visible = false
	visible = true
	refresh()
	back_button.grab_focus()


func close() -> void:
	visible = false


func refresh() -> void:
	for card_index in SLOTS_PER_PAGE:
		var slot_index := current_page * SLOTS_PER_PAGE + card_index
		var card := slot_cards[card_index]
		card.call(
			"set_slot_data",
			slot_index,
			StorySaveStore.read_slot(slot_index),
			StorySaveStore.read_preview(slot_index),
			mode
		)
	_update_page_buttons()


func show_status(message: String, success: bool = true) -> void:
	_status_generation += 1
	var generation := _status_generation
	status_label.text = message
	status_label.add_theme_color_override(
		"font_color",
		Color(0.82, 0.91, 0.72, 1.0) if success else Color(1.0, 0.58, 0.5, 1.0)
	)
	status_label.visible = true
	await get_tree().create_timer(1.8).timeout
	if generation == _status_generation and is_instance_valid(status_label):
		status_label.visible = false


func get_visible_slot_indices() -> Array[int]:
	var result: Array[int] = []
	for card_index in SLOTS_PER_PAGE:
		result.append(current_page * SLOTS_PER_PAGE + card_index)
	return result


func _create_slot_cards() -> void:
	for card_index in SLOTS_PER_PAGE:
		var card := SLOT_SCENE.instantiate() as TextureButton
		card.name = "SlotCard%d" % (card_index + 1)
		card.position = CARD_START + Vector2(CARD_STEP * card_index, 0.0)
		card.scale = Vector2(CARD_SCALE, CARD_SCALE)
		card.pressed.connect(_on_slot_card_pressed.bind(card_index))
		slot_layer.add_child(card)
		slot_cards.append(card)


func _create_page_buttons() -> void:
	for page_index in PAGE_COUNT:
		var button := TextureButton.new()
		button.name = "Page%dButton" % (page_index + 1)
		button.position = Vector2(118.0 * page_index, 0.0)
		button.size = Vector2(113.4, 90.45)
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP
		button.pressed.connect(_on_page_pressed.bind(page_index))
		page_row.add_child(button)

		var number := Label.new()
		number.name = "PageNumber"
		number.position = Vector2.ZERO
		number.size = button.size
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		number.add_theme_color_override("font_color", Color.WHITE)
		number.add_theme_font_override("font", PAGE_FONT)
		number.add_theme_font_size_override("font_size", 56)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.text = str(page_index + 1)
		button.add_child(number)
		page_buttons.append(button)


func _set_page_buttons_focus() -> void:
	for index in page_buttons.size():
		var button := page_buttons[index]
		if index > 0:
			button.focus_neighbor_left = button.get_path_to(page_buttons[index - 1])
		if index < page_buttons.size() - 1:
			button.focus_neighbor_right = button.get_path_to(page_buttons[index + 1])
		button.focus_neighbor_top = button.get_path_to(slot_cards[index % SLOTS_PER_PAGE])
		button.focus_neighbor_bottom = button.get_path_to(back_button)
	for index in slot_cards.size():
		var card := slot_cards[index]
		card.focus_neighbor_bottom = card.get_path_to(page_buttons[index])
		if index < slot_cards.size() - 1:
			card.focus_neighbor_right = card.get_path_to(slot_cards[index + 1])
			slot_cards[index + 1].focus_neighbor_left = (
				slot_cards[index + 1].get_path_to(card)
			)
	back_button.focus_neighbor_left = back_button.get_path_to(page_buttons[-1])
	back_button.focus_neighbor_top = back_button.get_path_to(slot_cards[-1])


func _update_page_buttons() -> void:
	for page_index in page_buttons.size():
		var selected := page_index == current_page
		var texture := PAGE_SELECTED_TEXTURE if selected else PAGE_NORMAL_TEXTURE
		var button := page_buttons[page_index]
		button.texture_normal = texture
		button.texture_hover = texture
		button.texture_pressed = PAGE_SELECTED_TEXTURE
		button.texture_focused = texture
		button.set_meta("selected", selected)


func _on_slot_card_pressed(card_index: int) -> void:
	var slot_index := current_page * SLOTS_PER_PAGE + card_index
	if mode == "load" and not StorySaveStore.has_slot(slot_index):
		show_status("该档位没有可读取的存档。", false)
		return
	UiSound.play_enter()
	slot_selected.emit(slot_index)


func _on_page_pressed(page_index: int) -> void:
	UiSound.play_enter()
	current_page = page_index
	refresh()
	page_selected.emit(current_page + 1)


func _on_back_pressed() -> void:
	UiSound.play_exit()
	close()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
