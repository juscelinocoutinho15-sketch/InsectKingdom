extends SceneTree
## Verifica layout e câmera em proporções comuns usando a janela lógica do Godot.

const RESOLUCOES := [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440),
	Vector2i(3440,1440),Vector2i(1920,1200),Vector2i(1024,768)]
var falhas := 0

func _initialize() -> void:
	executar.call_deferred()

func conferir(ok: bool, descricao: String) -> void:
	if not ok:
		falhas += 1
		push_error(descricao)

func dentro(area: Rect2, limites: Rect2) -> bool:
	return limites.grow(2).encloses(area)

func executar() -> void:
	root.mode = Window.MODE_WINDOWED
	var cena = load("res://principal.tscn").instantiate()
	root.add_child(cena)
	current_scene = cena
	cena.set_process(false)
	cena.get_node("Expedicao").set_process(false)
	cena.get_node("Besouro").set_physics_process(false)
	var exp = cena.get_node("Expedicao")
	var camera: Camera2D = cena.get_node("Camera2D")
	var painel = cena.get_node("Painel")
	painel.video.arquivo = OS.get_environment("TEMP").path_join("ik-video-teste-%d.cfg" % OS.get_process_id())
	var palco = cena.get_node("Bancadas").fundo.get_child(0)
	for resolucao in RESOLUCOES:
		root.size = resolucao
		for i in 3:
			await process_frame
		var tela := root.get_visible_rect()
		print(resolucao," → ",tela.size)
		cena.get_node("Besouro").position = Vector2(50,550)
		cena._redimensionar_camera()
		var metade := tela.size*0.5/camera.zoom
		var area := Rect2(camera.get_screen_center_position()-metade,metade*2)
		conferir(dentro(area,preload("res://mundo/enquadramento.gd").LIMITES_LAB),"Câmera fora da arte do laboratório em %s: %s" % [resolucao,area])
		var palco_area: Rect2 = palco.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,preload("res://interface/palco.gd").TAMANHO)
		conferir(dentro(palco_area,tela),"Janela cortada em %s: %s" % [resolucao,palco_area])
		for controle in [exp.mini,exp.vida_chefe,exp.aviso]:
			conferir(dentro(controle.get_global_rect(),tela),"HUD cortado em %s: %s" % [resolucao,controle.name])
		exp.sala = 0
		camera.limit_left = int(exp.position.x)
		camera.limit_right = int(exp.position.x+3072)
		camera.limit_top = 0
		camera.limit_bottom = 2048
		exp._acompanhar(1.0)
		camera.force_update_scroll()
		metade = tela.size*0.5/camera.zoom
		area = Rect2(camera.get_screen_center_position()-metade,metade*2)
		conferir(dentro(area,Rect2(exp.position,Vector2(3072,2048))),"Câmera fora da expedição em %s: %s" % [resolucao,area])
		exp.sala = -1
		camera.limit_left = 0
		camera.limit_right = 2823
		camera.limit_top = 84
		camera.limit_bottom = 1025
	# As janelas do laboratório devem permanecer dentro da tela em proporções distintas.
	var lab = cena.get_node("Bancadas")
	for resolucao in [Vector2i(1280,720),Vector2i(3440,1440),Vector2i(1024,768)]:
		root.size = resolucao
		for i in 3: await process_frame
		for posto in [0,1,2,3]:
			cena.get_node("Besouro").global_position = lab.postos[posto].global_position + Vector2(0,60)
			lab._abrir()
			conferir(lab.aberta==posto,"Abrir bancada %d" % posto)
			for i in 3: await process_frame
			var caixa: Control = lab.fundo.get_child(0).get_child(0).get_child(0)
			var area_caixa: Rect2 = caixa.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,caixa.size)
			conferir(dentro(area_caixa,root.get_visible_rect()),"Bancada %d cortada em %s" % [posto,resolucao])
			lab._fechar()
	# Controles de toque ficam nos cantos após redimensionar a janela.
	painel._criar_comandos()
	painel._ajustar_toque()
	for botao in painel.comandos_toque:
		conferir(root.get_visible_rect().has_point(botao.position),"Comando de toque fora da tela")
	# O menu de vídeo deve abrir, alternar o modo e voltar à pausa.
	painel._alternar_pausa()
	painel._mostrar_video(true)
	conferir(painel.get_node("%VideoMenu").visible,"Menu de vídeo visível")
	var modo_inicial: bool = painel.video.tela_cheia
	painel._alternar_tela()
	conferir(painel.video.tela_cheia != modo_inicial,"F11 alterna o modo da janela")
	painel._alternar_tela()
	painel.get_node("%VideoMenu")._modo(1)
	conferir(not painel.video.tela_cheia,"Modo janela pelo menu")
	painel.get_node("%VideoMenu")._resolucao(0)
	var video_cfg := ConfigFile.new()
	conferir(video_cfg.load(painel.video.arquivo)==OK and video_cfg.get_value("video","tamanho")==painel.video.tamanho,"Resolução salva")
	painel._mostrar_video(false)
	painel._alternar_pausa()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(painel.video.arquivo))
	cena.get_node("Som").musica.stop()
	cena.queue_free()
	await create_timer(0.25,true).timeout
	print("Tela: %d falha(s)." % falhas)
	quit(int(falhas > 0))
