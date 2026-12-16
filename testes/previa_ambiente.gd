extends SceneTree
## Executar com o renderizador gráfico. Exporta uma sequência de quadros WebP.
const TAMANHO := Vector2i(1440,480)
const FPS := 24
const TOTAL := FPS * 8

func _initialize() -> void:
	capturar.call_deferred()

func capturar() -> void:
	var pasta := OS.get_environment("TEMP").path_join("ik-ambiente")
	DirAccess.make_dir_recursive_absolute(pasta)
	var tela := SubViewport.new()
	tela.size = TAMANHO
	tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(tela)
	var lab := preload("res://mundo/laboratorio.tscn").instantiate()
	tela.add_child(lab)
	var mapa: Sprite2D = lab.get_node("Mapa")
	var camada: Node2D = mapa.get_node("Ambiente")
	camada.set_process(false)
	mapa.position = Vector2.ZERO
	mapa.scale = Vector2.ONE * TAMANHO.x / mapa.texture.get_width()
	var primeiro: Image
	for i in TOTAL:
		camada.tempo = float(i)/FPS
		camada.queue_redraw()
		await RenderingServer.frame_post_draw
		var quadro := tela.get_texture().get_image()
		if quadro == null or quadro.is_empty():
			quit(1)
			return
		if i == 0:
			primeiro = quadro
		elif i == FPS*3:
			for coluna in 3:
				var area := Rect2i(coluna*480,0,480,480)
				if quadro.get_region(area).get_data() == primeiro.get_region(area).get_data():
					push_error("Área estática no laboratório: %d" % coluna)
					quit(1)
					return
			quadro.save_png(pasta.path_join("amostra.png"))
		var erro := quadro.save_webp(pasta.path_join("quadro-%03d.webp" % i),true,0.89)
		if erro != OK:
			quit(erro)
			return
	print("Laboratório: %d quadros renderizados." % TOTAL)
	quit()
