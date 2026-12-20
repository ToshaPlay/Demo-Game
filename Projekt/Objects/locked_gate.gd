extends StaticBody2D

@export var height_tiles: int = 4
@export var trigger_type: String = "key"  # "key" or "boss"

@onready var sprite: Sprite2D = $Sprite
@onready var col: CollisionShape2D = $CollisionShape2D
@onready var sensor: Area2D = $Sensor

var opened: bool = false


func _ready() -> void:
	var h := float(height_tiles * 16)
	sprite.scale = Vector2(1.0, h / 32.0)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16.0, h)
	col.shape = rect
	var srect := RectangleShape2D.new()
	srect.size = Vector2(36.0, h)
	$Sensor/CollisionShape2D.shape = srect
	if trigger_type == "boss":
		GameManager.boss_defeated.connect(_on_boss_defeated)


func _on_boss_defeated() -> void:
	if not opened and trigger_type == "boss":
		open_gate()


func _on_sensor_body_entered(body: Node2D) -> void:
	if opened or trigger_type != "key" or not body.is_in_group("player"):
		return
	if GameManager.use_key():
		open_gate()


func open_gate() -> void:
	if opened:
		return
	opened = true
	AudioManager.play_sfx("unlock")
	col.set_deferred("disabled", true)
	sensor.set_deferred("monitoring", false)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y - float(height_tiles * 16), 0.55)
	tw.tween_property(self, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(queue_free)
