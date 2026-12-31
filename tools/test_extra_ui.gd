extends SceneTree
## Verifies the extra screen's layout, view switching, audio and close behavior.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/extra_screen.tscn")
	var screen := scene.instantiate()
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame

	var all_requested := [false]
	screen.all_gallery_requested.connect(func() -> void: all_requested[0] = true)
	screen.call("open")
	await process_frame
	if not screen.visible:
		push_error("驻足回想界面未能打开")
		quit(2)
		return
	if root.gui_get_focus_owner() != screen.get_node("%GalleryItem1Button"):
		push_error("驻足回想默认焦点不在第一张回想卡")
		quit(3)
		return

	var expected_items := [
		Rect2(80, 322, 344, 226),
		Rect2(523, 322, 344, 226),
	]
	for index in expected_items.size():
		var item: Control = screen.get_node("%%GalleryItem%dButton" % (index + 1))
		if not item.get_global_rect().is_equal_approx(expected_items[index]):
			push_error("驻足回想卡片 %d 坐标不一致: %s != %s" % [index + 1, item.get_global_rect(), expected_items[index]])
			quit(4)
			return

	var expected_buttons := {
		"AllGalleryButton": Rect2(747, 463, 84, 67),
		"MusicSwitchButton": Rect2(1519, 923, 201, 73),
		"GalleryBackButton": Rect2(1719, 923, 201, 73),
	}
	for node_name in expected_buttons:
		var button: Control = screen.get_node("%" + node_name)
		if not button.get_global_rect().is_equal_approx(expected_buttons[node_name]):
			push_error("%s 坐标不一致: %s != %s" % [node_name, button.get_global_rect(), expected_buttons[node_name]])
			quit(5)
			return

	_click(screen.get_node("%AllGalleryButton").get_global_rect().get_center())
	await process_frame
	if not all_requested[0]:
		push_error("全部回想按钮未发出信号")
		quit(6)
		return
	if screen.selected_gallery_item != -2:
		push_error("全部回想按钮未进入全部选中状态")
		quit(17)
		return

	_click(screen.get_node("%MusicSwitchButton").get_global_rect().get_center())
	await process_frame
	if screen.current_view != "music" or not screen.get_node("%MusicView").visible or screen.get_node("%GalleryView").visible:
		push_error("点击“乐曲鉴赏”后未切换到乐曲视图")
		quit(7)
		return
	if root.gui_get_focus_owner() != screen.get_node("%MusicRow1Button"):
		push_error("乐曲视图默认焦点不在第一条乐曲")
		quit(8)
		return

	_click(screen.get_node("%MusicRow2Button").get_global_rect().get_center())
	await process_frame
	await process_frame
	if screen.selected_music != 1 or not screen.get_node("MusicPlayer").playing:
		push_error("第二条乐曲未正常播放")
		quit(9)
		return

	_click(screen.get_node("%GallerySwitchButton").get_global_rect().get_center())
	await process_frame
	if screen.current_view != "gallery" or not screen.get_node("%GalleryView").visible:
		push_error("点击“CG鉴赏”后未返回回想视图")
		quit(10)
		return

	_click(screen.get_node("%GalleryItem2Button").get_global_rect().get_center())
	await process_frame
	if screen.selected_gallery_item != 1:
		push_error("第二张回想卡未正确选中")
		quit(11)
		return

	_send_cancel()
	await process_frame
	await process_frame
	if screen.visible:
		push_error("Esc 未关闭驻足回想界面")
		quit(12)
		return

	print("[驻足回想测试] 图 4 坐标、全部回想、乐曲切换与播放、CG切换、Esc 关闭均通过")
	quit(0)


func _click(position: Vector2) -> void:
	var pressed := InputEventMouseButton.new()
	pressed.button_index = MOUSE_BUTTON_LEFT
	pressed.position = position
	pressed.global_position = position
	pressed.pressed = true
	root.push_input(pressed, true)
	var released := InputEventMouseButton.new()
	released.button_index = MOUSE_BUTTON_LEFT
	released.position = position
	released.global_position = position
	root.push_input(released, true)


func _send_cancel() -> void:
	var pressed := InputEventAction.new()
	pressed.action = "ui_cancel"
	pressed.pressed = true
	Input.parse_input_event(pressed)
	var released := InputEventAction.new()
	released.action = "ui_cancel"
	released.pressed = false
	Input.parse_input_event(released)
