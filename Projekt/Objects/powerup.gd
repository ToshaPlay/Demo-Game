extends Area2D

@export var power_kind: String = "shield"  # shield | speed | magnet | feather | oneup

@onready var sprite: Sprite2D = $Sprite

var base_y: float = 0.0
var t: float = 0.0
var taken: bool = false

const TEX_PATHS := {
	"shield": "res://Assets/Sprites/power_shield.png",
	"speed": "res://Assets/Sprites/power_speed.png",
	"magnet": "res://Assets/Sprites/power_magnet.png",
	"feather": "res://Assets/Sprites/power_feather.png",
	"oneup": "res://Assets/Sprites/power_1up.png",
}


func _ready() -> void:
	base_y = position.y
	t = randf() * TAU
	var path: String = TEX_PATHS.get(power_kind, TEX_PATHS["shield"])
	if ResourceLoader.exists(path):
		sprite.texture = load(path)


func _process(delta: float) -> void:
	if taken:
		return
	t += delta
	position.y = base_y + sin(t * 3.4) * 3.0
	sprite.scale = Vector2.ONE * (1.0 + sin(t * 5.0) * 0.08)


func _on_body_entered(body: Node2D) -> void:
	if taken or not body.is_in_group("player"):
		return
	taken = true
	set_deferred("monitoring", false)
	GameManager.apply_powerup(power_kind)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y - 22.0, 0.35)
	tw.tween_property(self, "scale", Vector2(1.6, 1.6), 0.35)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(queue_free)
