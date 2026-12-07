class_name PosProcesso
extends CanvasLayer
## Tratamento de imagem por cima do jogo (abaixo da HUD): cores mais vivas e profundas,
## sombras puxadas pro azul-petróleo, luzes quentes, vinheta escura e um leve grão.
## Deixa o visual menos "infantil" sem perder a leitura do pixel art.

const SHADER := """
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform float saturacao = 1.18;
uniform float contraste = 1.12;
uniform float vinheta = 0.55;
uniform vec3 sombra_cor : source_color = vec3(0.10, 0.16, 0.22);
uniform vec3 luz_cor : source_color = vec3(1.0, 0.86, 0.68);
uniform float tom = 0.18;
uniform float escurecer = 0.0;
void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturacao);
	c = (c - 0.5) * contraste + 0.5;
	// tonalização: sombras frias, luzes quentes
	c = mix(c, c * mix(sombra_cor * 3.0, luz_cor, smoothstep(0.15, 0.75, l)), tom);
	vec2 uv = SCREEN_UV - 0.5;
	float v = smoothstep(0.85, 0.25, length(uv * vec2(1.0, 0.8)) * (1.0 + vinheta));
	c *= mix(1.0 - vinheta * 0.85, 1.0, v);
	float grao = fract(sin(dot(SCREEN_UV * 900.0 + TIME, vec2(12.9898, 78.233))) * 43758.5453);
	c += (grao - 0.5) * 0.025;
	c *= 1.0 - escurecer;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
"""

var material: ShaderMaterial


static func adicionar(pai: Node, ajustes := {}) -> PosProcesso:
	var p := PosProcesso.new()
	p.name = "PosProcesso"
	p.layer = 2
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	p.material = ShaderMaterial.new()
	p.material.shader = sh
	for k in ajustes:
		p.material.set_shader_parameter(k, ajustes[k])
	r.material = p.material
	p.add_child(r)
	pai.add_child(p)
	return p


func _ready() -> void:
	add_to_group("pos_processo")


## Escurece a tela por um tempo (usado pela Fome Sem Rosto) e volta devagar
func escurecer(quanto: float, duracao: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float): material.set_shader_parameter("escurecer", v), 0.0, quanto, 0.5)
	tw.tween_interval(duracao)
	tw.tween_method(func(v: float): material.set_shader_parameter("escurecer", v), quanto, 0.0, 1.2)
