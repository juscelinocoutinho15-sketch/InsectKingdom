extends SceneTree
## Captura os sprites importados sobre fundo escuro com o filtro da cena.
func _initialize() -> void:
	capturar.call_deferred()

func capturar() -> void:
	var tela := SubViewport.new()
	tela.size = Vector2i(960, 600)
	tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(tela)
	var fundo := ColorRect.new()
	fundo.size = tela.size
	fundo.color = Color("381328")
	tela.add_child(fundo)
	var besouro := preload("res://personagem/besouro.tscn").instantiate()
	for linha in 4:
		for i in 6:
			var quadro: AnimatedSprite2D = besouro.get_node("Animacao").duplicate()
			quadro.animation = "corrida_frente" if linha % 2 == 0 else "corrida_costas"
			quadro.frame = i * 2
			quadro.position = Vector2(80 + i * 160, 138 + linha * 150)
			if linha >= 2:
				quadro.scale *= 1045.0 / 1672
			tela.add_child(quadro)
	besouro.free()
	await RenderingServer.frame_post_draw
	var imagem := tela.get_texture().get_image()
	if imagem == null or imagem.is_empty():
		quit(1)
		return
	quit(imagem.save_png(OS.get_environment("TEMP").path_join("ik-vertical.png")))
