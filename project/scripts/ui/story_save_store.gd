extends RefCounted
## 序章存读档文件读写。
##
## 每个档位使用独立 JSON 与 PNG 缩略图，避免章节进度和设置文件互相耦合。

const SLOT_COUNT := 32
const SAVE_DIR_ENV := "LINGSUI_SAVE_DIR"
const DEFAULT_SAVE_DIR := "user://saves"


static func save_dir() -> String:
	var override := OS.get_environment(SAVE_DIR_ENV).strip_edges()
	return override if not override.is_empty() else DEFAULT_SAVE_DIR


static func normalize_slot(slot: int) -> int:
	return clampi(slot, 0, SLOT_COUNT - 1)


static func slot_label(slot: int) -> String:
	var normalized := normalize_slot(slot)
	return "Auto" if normalized == 0 else "No.%02d" % normalized


static func metadata_path(slot: int) -> String:
	return save_dir().path_join("slot_%02d.json" % normalize_slot(slot))


static func preview_path(slot: int) -> String:
	return save_dir().path_join("slot_%02d.png" % normalize_slot(slot))


static func has_slot(slot: int) -> bool:
	return not read_slot(slot).is_empty()


static func read_slot(slot: int) -> Dictionary:
	var path := metadata_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {}
	var data := parsed as Dictionary
	if not data.has("line_index"):
		return {}
	return data


static func write_slot(
	slot: int,
	data: Dictionary,
	preview: Image = null
) -> Error:
	var normalized := normalize_slot(slot)
	var directory_error := _ensure_save_directory()
	if directory_error != OK:
		return directory_error

	var file := FileAccess.open(metadata_path(normalized), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

	if preview != null and not preview.is_empty():
		var image := preview.duplicate() as Image
		if image.get_width() != 300 or image.get_height() != 169:
			image.resize(300, 169, Image.INTERPOLATE_LANCZOS)
		var preview_error := image.save_png(
			ProjectSettings.globalize_path(preview_path(normalized))
		)
		if preview_error != OK:
			return preview_error
	return OK


static func read_preview(slot: int) -> Texture2D:
	var path := ProjectSettings.globalize_path(preview_path(slot))
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)


static func remove_slot(slot: int) -> void:
	for path in [metadata_path(slot), preview_path(slot)]:
		var absolute := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)


static func _ensure_save_directory() -> Error:
	var absolute := ProjectSettings.globalize_path(save_dir())
	if DirAccess.dir_exists_absolute(absolute):
		return OK
	return DirAccess.make_dir_recursive_absolute(absolute)
