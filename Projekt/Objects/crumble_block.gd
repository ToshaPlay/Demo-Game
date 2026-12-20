extends StaticBody2D

@onready var sprite: Sprite2D = $Sprite
@onready var col: CollisionShape2D = $CollisionShape2D
@onready var sensor: Area2D = $TopSensor

var tex_normal: Texture2D = preload("res://Assets/Sprites/crumble_block.png")
var tex_cracked: Texture2D = preload("res://Assets/Sprites/crumble_cracked.png")

var state: String = "solid"
var timer: float = 0.0
var base_pos: Vector2


func _ready() -> void:
	base_pos = position


func _physics_process(delta: float) -> void:
	if state == "shaking":
		timer -= delta
		position = base_pos + Vector2(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0))
		if timer <= 0.0:
			state = "gone"
			timer = 3.2
			position = base_pos
			sprite.visible = false
			col.set_deferred("disabled", true)
			sensor.set_deferred("monitoring", false)
			AudioManager.play_sfx("crumble")
	elif state == "gone":
		timer -= delta
		if timer <= 0.0:
			state = "solid"
			sprite.texture = tex_normal
			sprite.visible = true
			col.set_deferred("disabled", false)
			sensor.set_deferred("monitoring", true)


func _on_top_sensor_body_entered(body: Node2D) -> void:
	if state == "solid" and body.is_in_group("player"):
		state = "shaking"
		timer = 0.55
		sprite.texture = tex_cracked
