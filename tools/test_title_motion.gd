extends SceneTree

## Verifies the title CG motion shader, mask channels, and deterministic phase override.

const SHADER_PATH := "res://assets/ui/title/title_motion.gdshader"
const MASK_PATH := "res://assets/ui/title/title_motion_mask.png"


func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/title_screen.tscn")
	var title := packed.instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame

	var background: TextureRect = title.get_node("Background")
	var material := background.material as ShaderMaterial
	if material == null:
		_fail("标题背景未挂载 ShaderMaterial", 2)
		return
	if material.shader == null or material.shader.resource_path != SHADER_PATH:
		_fail("标题人物流动 Shader 路径不正确", 3)
		return

	var mask := load(MASK_PATH) as Texture2D
	if mask == null or mask.get_size() != Vector2(1920, 1080):
		_fail("人物流动遮罩缺失或尺寸不是 1920x1080", 4)
		return
	var mask_image := mask.get_image()
	if mask_image == null or mask_image.is_empty():
		_fail("人物流动遮罩无法读取像素", 10)
		return
	var channel_coverage := [0, 0, 0, 0]
	for y in range(0, 1080, 12):
		for x in range(0, 1920, 12):
			var sample := mask_image.get_pixel(x, y)
			var channels := [sample.r, sample.g, sample.b, sample.a]
			for index in channel_coverage.size():
				if channels[index] > 0.25:
					channel_coverage[index] += 1
	for coverage in channel_coverage:
		if coverage < 500:
			_fail("人物流动遮罩四通道覆盖不足：%s" % str(channel_coverage), 11)
			return
	if material.get_shader_parameter("source_texture") == null:
		_fail("人物流动 Shader 未绑定背景 CG", 5)
		return
	if material.get_shader_parameter("motion_mask") != mask:
		_fail("人物流动 Shader 未绑定分区遮罩", 6)
		return

	title.call("set_title_motion_time", 0.0, 1.0)
	if not is_equal_approx(float(material.get_shader_parameter("time_override")), 0.0):
		_fail("标题人物流动时间覆盖未生效", 7)
		return
	title.call("set_title_motion_time", 1.35, 0.8)
	if not is_equal_approx(float(material.get_shader_parameter("time_override")), 1.35):
		_fail("标题人物流动第二相位未生效", 8)
		return
	if not is_equal_approx(float(material.get_shader_parameter("motion_strength")), 0.8):
		_fail("标题人物流动强度参数未生效", 9)
		return

	print("[标题人物流动] Shader、1920x1080 四通道遮罩与双相位参数通过")
	title.queue_free()
	quit(0)


func _fail(message: String, code: int) -> void:
	push_error("[标题人物流动] %s" % message)
	quit(code)
