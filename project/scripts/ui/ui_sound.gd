extends Node
## 原版 Utage.UguiButtonSe 按键反馈声。
##
## 音频直接取自原版 sharedassets0.resource 中 FSB5 音频流：
## - enter：原版 AudioClip「按下_进入」（Canvas-AdvUI/Title 主按钮、Config/InitButton、
##   Gallery 页签与 CG/乐曲条目、SaveLoadItem 等）
## - exit：原版 AudioClip「按下_退出」（Config 返回/回到标题/结束游戏、Gallery 与
##   SaveLoad 的 ButtonBack 等）
## - click：原版 AudioClip「mouse_click_1」（系统弹窗按钮、退出确认弹窗）
## - hover：原版 AudioClip「mouse_hover_1」（与系统弹窗按钮绑定的悬停音）
##
## 播放走 SE 总线，对应原版 SoundManager.PlaySe 受 SE 音量控制；
## 每条音效使用多个播放器，对应原版 SoundPlayMode.Add 的叠加播放模式。

const STREAM_PATHS := {
	&"enter": "res://assets/ui/title/press_enter.wav",
	&"exit": "res://assets/ui/title/press_exit.wav",
	&"click": "res://assets/ui/title/click.wav",
	&"hover": "res://assets/ui/title/hover.wav",
}
const VOICE_COUNT := 4

static var _host: Node
static var _voices: Dictionary = {}
static var _next_voice: Dictionary = {}


static func play_enter() -> void:
	play(&"enter")


static func play_exit() -> void:
	play(&"exit")


static func play_click() -> void:
	play(&"click")


static func play_hover() -> void:
	play(&"hover")


static func play(kind: StringName) -> void:
	if not _ensure_host():
		return
	var players: Array = _voices.get(kind, [])
	if players.is_empty():
		return
	var start: int = _next_voice.get(kind, 0)
	for step in players.size():
		var index: int = (start + step) % players.size()
		var player: AudioStreamPlayer = players[index]
		if not player.playing:
			_next_voice[kind] = (index + 1) % players.size()
			player.play()
			return
	var fallback: AudioStreamPlayer = players[start]
	_next_voice[kind] = (start + 1) % players.size()
	fallback.play()


static func _ensure_host() -> bool:
	if is_instance_valid(_host) and _host.is_inside_tree() and _host.get_parent() != null:
		return not _voices.is_empty()
	_voices.clear()
	_next_voice.clear()
	_host = null
	var main_loop := Engine.get_main_loop()
	if not main_loop is SceneTree:
		return false
	var tree := main_loop as SceneTree
	if tree.root == null:
		return false
	var host: Node = (load("res://scripts/ui/ui_sound.gd") as Script).new()
	host.name = "UiButtonSound"
	tree.root.add_child(host)
	_host = host
	for kind in STREAM_PATHS:
		var stream := load(STREAM_PATHS[kind]) as AudioStream
		if stream == null:
			push_warning("按键音效资源缺失: %s" % STREAM_PATHS[kind])
			continue
		var players: Array[AudioStreamPlayer] = []
		for index in VOICE_COUNT:
			var player := AudioStreamPlayer.new()
			player.name = "ButtonSe_%s_%d" % [String(kind), index]
			player.bus = &"SE"
			player.stream = stream
			host.add_child(player)
			players.append(player)
		_voices[kind] = players
		_next_voice[kind] = 0
	return not _voices.is_empty()
