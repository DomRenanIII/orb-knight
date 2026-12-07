class_name Quadros
extends RefCounted
## Monta SpriteFrames a partir das tiras horizontais de PNG (um quadro do lado do outro).
## Assim todas as animações ficam padronizadas: mesmo tamanho de quadro, mesma escala.

static var _cache := {}


## anims: { "nome": ["arquivo.png", fps, loop] }
## tamanho: tamanho de cada quadro em pixels (ex.: Vector2i(100, 100))
static func criar(pasta: String, anims: Dictionary, tamanho: Vector2i) -> SpriteFrames:
	var chave := pasta + str(anims) + str(tamanho)
	if _cache.has(chave):
		return _cache[chave]
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for nome in anims:
		var info: Array = anims[nome]
		var tex: Texture2D = load(pasta.path_join(info[0]))
		if tex == null:
			push_warning("Quadros: não achei " + pasta.path_join(info[0]))
			continue
		sf.add_animation(nome)
		sf.set_animation_speed(nome, info[1])
		sf.set_animation_loop(nome, info[2])
		var n := int(tex.get_width() / tamanho.x)
		for i in n:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * tamanho.x, 0, tamanho.x, tamanho.y)
			sf.add_frame(nome, at)
	_cache[chave] = sf
	return sf


## Uma única animação a partir de uma tira.
static func tira(caminho: String, tamanho: Vector2i, fps := 10.0, loop := true) -> SpriteFrames:
	return criar(caminho.get_base_dir(), {"default": [caminho.get_file(), fps, loop]}, tamanho)


## Primeiro quadro de uma tira como textura (para ícones e fantasmas de construção).
static func primeiro(caminho: String, tamanho: Vector2i) -> Texture2D:
	var at := AtlasTexture.new()
	at.atlas = load(caminho)
	at.region = Rect2(0, 0, tamanho.x, tamanho.y)
	return at
