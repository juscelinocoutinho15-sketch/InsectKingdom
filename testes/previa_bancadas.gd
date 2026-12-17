extends SceneTree

func _initialize() -> void:
	executar.call_deferred()

func executar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	var postos := cena.get_node("Bancadas")
	postos.arquivo = OS.get_environment("TEMP").path_join("ik-previa.cfg")
	root.add_child(cena)
	var b := cena.get_node("Besouro")
	b.set_physics_process(false)
	for i in 4:
		b.position = postos.mapa.to_global([Vector2(1660,412),Vector2(1260,255),Vector2(1875,265),Vector2(1875,265)][i])
		cena._process(1.0)
		if i == 1 or i == 3:
			postos._abrir()
		for j in 4:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("ala%d.png" % i))
		if postos.aberta >= 0:
			postos._fechar()
	cena.queue_free()
	await create_timer(0.3).timeout
	quit()


