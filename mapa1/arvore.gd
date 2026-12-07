extends Node2D

@onready var sprite = $AnimatedSprite2D

func _ready():
	sprite.stop()

func _on_visible_on_screen_notifier_2d_screen_entered():
	sprite.play("parado")

func _on_visible_on_screen_notifier_2d_screen_exited():
	sprite.stop()
