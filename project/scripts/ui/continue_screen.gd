extends Control
## “继续旅途”界面：按图 3 的原始截图做一比一还原。

signal close_requested
signal save_selected(slot_index: int)
signal page_selected(page: int)

const SLOTS_PER_PAGE := 4
const PAGE_COUNT := 8
const PAGE_NORMAL_TEXTURE: Texture2D = preload("res://assets/ui/extra/extra_button_allbg_normal.png")
const PAGE_SELECTED_TEXTURE: Texture2D = preload("res://assets/ui/extra/extra_button_allbg_confirm.png")
const SLOT_SCENE := preload("res://scenes/story_save_slot.tscn")
const StorySaveStore := preload("res://scripts/ui/story_save_store.gd")
const UiSound := preload("res://scripts/ui/ui_sound.gd")

@onready var card_buttons: Array[TextureButton] = [
	%Card1Button,
	%Card2Button,
	%Card3Button,
	%Card4Button,
]
@onready var back_button: TextureButton = %BackButton
@onready var page_buttons: Array[TextureButton] = [
	%Page1Button,
	%Page2Button,
	%Page3Button,
	%Page4Button,
	%Page5Button,
	%Page6Button,
	%Page7Button,
	%Page8Button,
]

var current_page := 1
var save_slots: Array[Dictionary] = []
var _slot_visuals: Array[TextureButton] = []


func _ready() -> void:
	for page in PAGE_COUNT:
		for card in SLOTS_PER_PAGE:
			save_slots.append({
				"page": page + 1,
				"card": card + 1,
				"slot": page * SLOTS_PER_PAGE + card,
			})
	_create_slot_visuals()

	for index in card_buttons.size():
		card_buttons[index].pressed.connect(_on_card_pressed.bind(index))
		card_buttons[index].pressed.connect(func() -> void: UiSound.play_enter())

	back_button.pressed.connect(_on_back_pressed)
	back_button.pressed.connect(func() -> void: UiSound.play_exit())

	for index in page_buttons.size():
		page_buttons[index].pressed.connect(_on_page_pressed.bind(index))
		if index > 0:
			page_buttons[index].focus_neighbor_left = page_buttons[index].get_path_to(page_buttons[index - 1])
		if index < page_buttons.size() - 1:
			page_buttons[index].focus_neighbor_right = page_buttons[index].get_path_to(page_buttons[index + 1])
		page_buttons[index].focus_neighbor_top = page_buttons[index].get_path_to(card_buttons[index % card_buttons.size()])
		page_buttons[index].focus_neighbor_bottom = page_buttons[index].get_path_to(back_button)

	for index in card_buttons.size():
		if index < card_buttons.size() - 1:
			card_buttons[index].focus_neighbor_right = card_buttons[index].get_path_to(card_buttons[index + 1])
			card_buttons[index + 1].focus_neighbor_left = card_buttons[index + 1].get_path_to(card_buttons[index])
		card_buttons[index].focus_neighbor_bottom = card_buttons[index].get_path_to(back_button)
		back_button.focus_neighbor_top = back_button.get_path_to(card_buttons[index])

	_update_page_buttons()


func open() -> void:
	visible = true
	_update_page_buttons()
	_refresh_visible_saves()
	card_buttons[0].grab_focus()


func close() -> void:
	visible = false


func _on_card_pressed(index: int) -> void:
	var slot_index := (current_page - 1) * SLOTS_PER_PAGE + index
	save_selected.emit(slot_index)


func _on_back_pressed() -> void:
	close_requested.emit()
	close()


func _on_page_pressed(index: int) -> void:
	current_page = index + 1
	_update_page_buttons()
	_refresh_visible_saves()
	page_selected.emit(current_page)


func _create_slot_visuals() -> void:
	for index in card_buttons.size():
		var button := card_buttons[index]
		var visual := SLOT_SCENE.instantiate() as TextureButton
		visual.name = "SlotVisual"
		visual.position = Vector2.ZERO
		visual.scale = Vector2(
			button.size.x / 432.0,
			button.size.y / 896.0
		)
		visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.focus_mode = Control.FOCUS_NONE
		button.add_child(visual)
		_slot_visuals.append(visual)


func _refresh_visible_saves() -> void:
	for card_index in card_buttons.size():
		var slot_index := (current_page - 1) * SLOTS_PER_PAGE + card_index
		var has_save := StorySaveStore.has_slot(slot_index)
		card_buttons[card_index].set_meta("has_save", has_save)
		if card_index < _slot_visuals.size():
			_slot_visuals[card_index].call(
				"set_slot_data",
				slot_index,
				StorySaveStore.read_slot(slot_index),
				StorySaveStore.read_preview(slot_index),
				"load"
			)


func _update_page_buttons() -> void:
	for index in page_buttons.size():
		var selected := index + 1 == current_page
		var texture := PAGE_SELECTED_TEXTURE if selected else PAGE_NORMAL_TEXTURE
		var page_button := page_buttons[index]
		page_button.texture_normal = texture
		page_button.texture_pressed = texture
		page_button.texture_hover = texture
		page_button.texture_focused = texture
		page_button.set_meta("selected", selected)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_requested.emit()
		close()
		get_viewport().set_input_as_handled()
