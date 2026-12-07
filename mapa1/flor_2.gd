extends Node2D

@onready var sprite = $animaçãoflor2

func _ready():
	sprite.stop()
	sprite.frame = 0

func _on_visible_on_screen_notifier_2d_screen_entered():
	sprite.frame = 0
	sprite.play("parado")

func _on_visible_on_screen_notifier_2d_screen_exited():
	sprite.stop()
	sprite.frame = 0
