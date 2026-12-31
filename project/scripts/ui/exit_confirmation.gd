extends Control
## 原版退出确认弹窗：使用 APK 内的 smallwindow 素材与原始坐标。

signal confirmed
signal cancelled

const UiSound := preload("res://scripts/ui/ui_sound.gd")

@onready var confirm_button: TextureButton = %ConfirmButton
@onready var cancel_button: TextureButton = %CancelButton


func _ready() -> void:
	for button in [confirm_button, cancel_button]:
		button.mouse_entered.connect(func() -> void: UiSound.play_hover())
		button.pressed.connect(func() -> void: UiSound.play_click())
	confirm_button.pressed.connect(_on_confirm)
	cancel_button.pressed.connect(_on_cancel)
	visible = false


func open() -> void:
	visible = true
	confirm_button.grab_focus()


func close() -> void:
	visible = false


func _on_confirm() -> void:
	close()
	confirmed.emit()


func _on_cancel() -> void:
	close()
	cancelled.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_on_cancel()
		get_viewport().set_input_as_handled()
