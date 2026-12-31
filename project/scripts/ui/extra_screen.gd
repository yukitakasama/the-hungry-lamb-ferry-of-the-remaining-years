extends Control
## “驻足回想”界面：按图 4 还原，并提供 CG 与乐曲两个可交互视图。

signal close_requested
signal gallery_item_selected(index: int)
signal music_selected(index: int)
signal all_gallery_requested
signal view_changed(view: String)

const MUSIC_PATHS := [
	"res://assets/ui/extra/music_1.wav",
	"res://assets/ui/extra/music_2.wav",
	"res://assets/ui/extra/music_3.wav",
]
const UiSound := preload("res://scripts/ui/ui_sound.gd")

@onready var gallery_view: Control = %GalleryView
@onready var music_view: Control = %MusicView
@onready var gallery_item_buttons: Array[TextureButton] = [
	%GalleryItem1Button,
	%GalleryItem2Button,
]
@onready var all_gallery_button: TextureButton = %AllGalleryButton
@onready var music_switch_button: TextureButton = %MusicSwitchButton
@onready var gallery_back_button: TextureButton = %GalleryBackButton
@onready var music_row_buttons: Array[TextureButton] = [
	%MusicRow1Button,
	%MusicRow2Button,
	%MusicRow3Button,
]
@onready var gallery_switch_button: TextureButton = %GallerySwitchButton
@onready var music_back_button: TextureButton = %MusicBackButton

var current_view := "gallery"
var selected_gallery_item := -1
var selected_music := -1

var _music_player: AudioStreamPlayer


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "BGM"
	_music_player.volume_db = -6.0
	add_child(_music_player)

	for index in gallery_item_buttons.size():
		gallery_item_buttons[index].pressed.connect(_on_gallery_item_pressed.bind(index))
		gallery_item_buttons[index].pressed.connect(func() -> void: UiSound.play_enter())
	for index in music_row_buttons.size():
		music_row_buttons[index].pressed.connect(_on_music_row_pressed.bind(index))
		music_row_buttons[index].pressed.connect(func() -> void: UiSound.play_enter())

	all_gallery_button.pressed.connect(_on_all_gallery_pressed)
	music_switch_button.pressed.connect(_on_music_switch_pressed)
	music_switch_button.pressed.connect(func() -> void: UiSound.play_enter())
	gallery_back_button.pressed.connect(_on_back_pressed)
	gallery_back_button.pressed.connect(func() -> void: UiSound.play_exit())
	gallery_switch_button.pressed.connect(_on_gallery_switch_pressed)
	gallery_switch_button.pressed.connect(func() -> void: UiSound.play_enter())
	music_back_button.pressed.connect(_on_back_pressed)
	music_back_button.pressed.connect(func() -> void: UiSound.play_exit())

	gallery_item_buttons[0].focus_neighbor_right = gallery_item_buttons[0].get_path_to(gallery_item_buttons[1])
	gallery_item_buttons[1].focus_neighbor_left = gallery_item_buttons[1].get_path_to(gallery_item_buttons[0])
	gallery_item_buttons[0].focus_neighbor_bottom = gallery_item_buttons[0].get_path_to(music_switch_button)
	gallery_item_buttons[1].focus_neighbor_bottom = gallery_item_buttons[1].get_path_to(music_switch_button)
	music_switch_button.focus_neighbor_top = music_switch_button.get_path_to(gallery_item_buttons[0])
	gallery_back_button.focus_neighbor_top = gallery_back_button.get_path_to(gallery_item_buttons[1])

	for index in music_row_buttons.size():
		if index < music_row_buttons.size() - 1:
			music_row_buttons[index].focus_neighbor_bottom = music_row_buttons[index].get_path_to(music_row_buttons[index + 1])
			music_row_buttons[index + 1].focus_neighbor_top = music_row_buttons[index + 1].get_path_to(music_row_buttons[index])
	music_row_buttons[0].focus_neighbor_right = music_row_buttons[0].get_path_to(gallery_switch_button)
	gallery_switch_button.focus_neighbor_top = gallery_switch_button.get_path_to(music_row_buttons[0])
	music_back_button.focus_neighbor_top = music_back_button.get_path_to(music_row_buttons[music_row_buttons.size() - 1])

	_set_view("gallery", false)


func open() -> void:
	visible = true
	selected_gallery_item = -1
	_update_gallery_selection()
	_set_view("gallery", true)


func close() -> void:
	_music_player.stop()
	visible = false


func _set_view(view: String, take_focus: bool) -> void:
	current_view = view
	gallery_view.visible = view == "gallery"
	music_view.visible = view == "music"
	if view == "music":
		_music_player.stop()
		selected_music = -1
		_update_music_selection()
	if take_focus:
		if view == "gallery":
			gallery_item_buttons[0].grab_focus()
		else:
			music_row_buttons[0].grab_focus()
	view_changed.emit(view)


func _on_gallery_item_pressed(index: int) -> void:
	selected_gallery_item = index
	_update_gallery_selection()
	gallery_item_selected.emit(index)


func _on_music_row_pressed(index: int) -> void:
	selected_music = index
	_update_music_selection()
	_music_player.stream = load(MUSIC_PATHS[index])
	_music_player.play()
	music_selected.emit(index)


func _on_all_gallery_pressed() -> void:
	selected_gallery_item = -2
	_update_gallery_selection()
	all_gallery_requested.emit()


func _on_music_switch_pressed() -> void:
	_set_view("music", true)


func _on_gallery_switch_pressed() -> void:
	_set_view("gallery", true)


func _on_back_pressed() -> void:
	close_requested.emit()
	close()


func _update_gallery_selection() -> void:
	for index in gallery_item_buttons.size():
		var selected := selected_gallery_item == -2 or selected_gallery_item == index
		gallery_item_buttons[index].self_modulate = Color(1.08, 1.05, 0.9, 1.0) if selected else Color.WHITE


func _update_music_selection() -> void:
	for index in music_row_buttons.size():
		var selected := selected_music == index
		music_row_buttons[index].self_modulate = Color(1.08, 1.05, 0.9, 1.0) if selected else Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_requested.emit()
		close()
		get_viewport().set_input_as_handled()
