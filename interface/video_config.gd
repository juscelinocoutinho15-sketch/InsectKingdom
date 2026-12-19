extends RefCounted
## Preferências de janela do jogador local.

var arquivo := "user://video.cfg"
var tela_cheia := true
var tamanho := Vector2i(1280,720)
var janela: Window

func iniciar(raiz: Window) -> void:
	janela = raiz
	var cfg := ConfigFile.new()
	if cfg.load(arquivo) == OK:
		tela_cheia = bool(cfg.get_value("video","tela_cheia",true))
		var salvo = cfg.get_value("video","tamanho",tamanho)
		if salvo is Vector2i and salvo.x >= 800 and salvo.y >= 600:
			tamanho = salvo
	aplicar(false)

func area_disponivel() -> Rect2i:
	if DisplayServer.get_name() == "headless":
		return Rect2i(0,0,3840,2160)
	return DisplayServer.screen_get_usable_rect(janela.current_screen)

func resolucoes() -> Array[Vector2i]:
	var area := area_disponivel().size - Vector2i(32,64)
	var opcoes: Array[Vector2i] = []
	for opcao in [Vector2i(1024,768),Vector2i(1280,720),Vector2i(1440,900),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(2560,1440),Vector2i(3440,1440)]:
		if opcao.x <= area.x and opcao.y <= area.y:
			opcoes.append(opcao)
	if opcoes.is_empty():
		opcoes.append(Vector2i(maxi(1,area.x),maxi(1,area.y)))
	return opcoes

func aplicar(gravar := true) -> void:
	if not tela_cheia:
		var opcoes := resolucoes()
		if tamanho not in opcoes:
			tamanho = opcoes[0]
	if DisplayServer.get_name() != "headless":
		if tela_cheia:
			janela.mode = Window.MODE_FULLSCREEN
		else:
			janela.mode = Window.MODE_WINDOWED
			janela.size = tamanho
			var area := area_disponivel()
			janela.position = area.position + (area.size - tamanho) / 2
	if gravar:
		var cfg := ConfigFile.new()
		cfg.set_value("video","tela_cheia",tela_cheia)
		cfg.set_value("video","tamanho",tamanho)
		cfg.save(arquivo)

func alternar() -> void:
	tela_cheia = not tela_cheia
	aplicar()
