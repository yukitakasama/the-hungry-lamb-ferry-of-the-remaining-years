extends SceneTree
## Verifies the continue screen's layout, focus and close behavior.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/continue_screen.tscn")
	var screen := scene.instantiate()
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame

	screen.call("open")
	await process_frame
	if not screen.visible:
		push_error("继续旅途界面未能打开")
		quit(2)
		return

	if root.gui_get_focus_owner() != screen.get_node("%Card1Button"):
		push_error("继续旅途界面默认焦点不在第一张卡")
		quit(5)
		return

	var expected := [
		Rect2(306, 183, 263, 701),
		Rect2(660, 183, 263, 701),
		Rect2(1014, 183, 263, 701),
		Rect2(1367, 183, 263, 701),
	]
	for index in expected.size():
		var actual: Rect2 = screen.get_node("Card%dButton" % (index + 1)).get_global_rect()
		if not actual.position.is_equal_approx(expected[index].position) or not actual.size.is_equal_approx(expected[index].size):
			push_error("继续旅途卡片 %d 坐标不一致: %s != %s" % [index + 1, actual, expected[index]])
			quit(3)
			return

	var back_actual: Rect2 = screen.get_node("%BackButton").get_global_rect()
	if not back_actual.position.is_equal_approx(Vector2(1721, 933)) or not back_actual.size.is_equal_approx(Vector2(77, 56)):
		push_error("继续旅途返回按钮坐标不一致: %s" % [back_actual])
		quit(4)
		return

	var normal_page_texture: Texture2D = load("res://assets/ui/extra/extra_button_allbg_normal.png")
	var selected_page_texture: Texture2D = load("res://assets/ui/extra/extra_button_allbg_confirm.png")
	var page_buttons: Array[TextureButton] = []
	for index in 8:
		var page_name := "Page%dButton" % (index + 1)
		var page_button: TextureButton = screen.get_node(page_name)
		page_buttons.append(page_button)
		var expected_page := Rect2(Vector2(496.0 + 118.0 * index, 980.0), Vector2(113.4, 90.45))
		var page_actual: Rect2 = page_button.get_global_rect()
		if not page_actual.position.is_equal_approx(expected_page.position) or not page_actual.size.is_equal_approx(expected_page.size):
			push_error("继续旅途页签 %d 坐标不一致: %s != %s" % [index + 1, page_actual, expected_page])
			quit(7)
			return
		var page_label: Label = page_button.get_node("PageNumber")
		if page_label.text != str(index + 1):
			push_error("继续旅途页签 %d 页码文字不一致: %s" % [index + 1, page_label.text])
			quit(10)
			return
		if bool(page_button.get_meta("selected", false)) != (index == 0):
			push_error("继续旅途初始选中状态错误: 页签 %d" % [index + 1])
			quit(11)
			return
		var expected_initial_texture := selected_page_texture if index == 0 else normal_page_texture
		if page_button.texture_normal != expected_initial_texture:
			push_error("继续旅途初始高亮纹理错误: 页签 %d" % [index + 1])
			quit(12)
			return

	var selected_pages: Array[int] = []
	screen.page_selected.connect(func(page: int) -> void: selected_pages.append(page))

	for index in 8:
		var page_button := page_buttons[index]
		var page_position := page_button.get_global_rect().get_center()
		_send_mouse_click(page_position, true)
		_send_mouse_click(page_position, false)
		await process_frame
		if screen.current_page != index + 1:
			push_error("继续旅途页签 %d 未正确切换" % [index + 1])
			quit(8)
			return
		for other_index in 8:
			var other_button := page_buttons[other_index]
			var is_selected := other_index == index
			if bool(other_button.get_meta("selected", false)) != is_selected:
				push_error("继续旅途页签 %d 点击后高亮状态错误: 页签 %d" % [index + 1, other_index + 1])
				quit(13)
				return
			var expected_texture := selected_page_texture if is_selected else normal_page_texture
			if other_button.texture_normal != expected_texture:
				push_error("继续旅途页签 %d 点击后高亮纹理错误: 页签 %d" % [index + 1, other_index + 1])
				quit(14)
				return
	if selected_pages != [1, 2, 3, 4, 5, 6, 7, 8]:
		push_error("继续旅途页签切换信号顺序错误: %s" % [selected_pages])
		quit(15)
		return

	if screen.save_slots.size() != 32:
		push_error("继续旅途存档位数量不一致: %d != 32" % screen.save_slots.size())
		quit(16)
		return
	for page_index in 8:
		for card_index in 4:
			var expected_slot := page_index * 4 + card_index
			if screen.save_slots[expected_slot]["page"] != page_index + 1 or screen.save_slots[expected_slot]["card"] != card_index + 1 or screen.save_slots[expected_slot]["slot"] != expected_slot:
				push_error("继续旅途存档位映射不一致: page=%d card=%d slot=%d" % [page_index + 1, card_index + 1, expected_slot])
				quit(9)
				return

	var selected_slots: Array[int] = []
	screen.save_selected.connect(func(slot_index: int) -> void: selected_slots.append(slot_index))
	var card4_position: Vector2 = screen.get_node("%Card4Button").get_global_rect().get_center()
	_send_mouse_click(card4_position, true)
	_send_mouse_click(card4_position, false)
	await process_frame
	if selected_slots != [31]:
		push_error("继续旅途第 8 页第 4 张卡存档位索引错误: %s" % [selected_slots])
		quit(17)
		return

	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	var released := InputEventAction.new()
	released.action = "ui_cancel"
	released.pressed = false
	Input.parse_input_event(released)
	await process_frame
	await process_frame
	if screen.visible:
		push_error("Esc 未关闭继续旅途界面")
		quit(6)
		return

	print("[继续旅途测试] 图 3 界面坐标、8 页页签高亮切换、32 个存档位映射、默认焦点、返回按钮与 Esc 关闭均通过")
	quit(0)


func _send_mouse_click(position: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = position
	mouse.global_position = position
	mouse.pressed = pressed
	root.push_input(mouse, true)
