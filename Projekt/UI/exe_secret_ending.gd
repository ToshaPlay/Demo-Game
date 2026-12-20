extends Control

@onready var zeike_sprite: TextureRect = $ZeikeSprite
@onready var noise_layer: Control = $NoiseLayer

var zeike_frames: Array[Texture2D] = [
	preload("res://Assets/Sprites/zeike_idle_0.png"),
	preload("res://Assets/Sprites/zeike_idle_1.png"),
]
var t: float = 0.0


func _ready() -> void:
	AudioManager.stop_bgm()
	AudioManager.play_sfx("exe_static")
	if noise_layer:
		noise_layer.draw.connect(_draw_noise)


func _process(delta: float) -> void:
	t += delta
	if zeike_sprite:
		zeike_sprite.texture = zeike_frames[int(t * 4.0) % zeike_frames.size()]
	if noise_layer:
		noise_layer.queue_redraw()


func _draw_noise() -> void:
	var w := noise_layer.size.x
	var h := noise_layer.size.y
	if w <= 1.0 or h <= 1.0:
		return
	for _i in range(65):
		var by := randf_range(0.0, h)
		var bh := randf_range(2.0, 10.0)
		var v := randf_range(0.15, 0.95)
		noise_layer.draw_rect(Rect2(0.0, by, w, bh), Color(v, v, v, randf_range(0.04, 0.14)))
	for _j in range(160):
		var sx := randf_range(0.0, w - 16.0)
		var sy := randf_range(0.0, h - 6.0)
		var sw := randf_range(4.0, 26.0)
		var sh := randf_range(2.0, 6.0)
		var c := randf_range(0.0, 1.0)
		noise_layer.draw_rect(Rect2(sx, sy, sw, sh), Color(c, c, c, 0.22))


func _on_finish_pressed() -> void:
	AudioManager.play_sfx("click")
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		GameManager.go_to_menu()
