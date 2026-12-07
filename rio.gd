extends Node2D

@onready var animacao: AnimatedSprite2D = $AnimatedSprite2D

func _ready():
	animacao.stop()

func _on_visible_on_screen_notifier_2d_screen_entered():
	animacao.play()

func _on_visible_on_screen_notifier_2d_screen_exited():
	animacao.stop()
