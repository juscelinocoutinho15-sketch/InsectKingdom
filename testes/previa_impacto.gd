extends SceneTree
## Captura a cena real sem alterar teclas nem preferências do usuário.
func _initialize() -> void:
	capturar.call_deferred()


func capturar() -> void:
	var pasta := OS.get_environment("TEMP").path_join("ik-impacto")
	DirAccess.make_dir_recursive_absolute(pasta)
	var cena := preload("res://principal.tscn").instantiate()
	root.add_child(cena)
	var painel := cena.get_node("Painel")
	var b := cena.get_node("Besouro")
	var marcas := cena.get_node("Marcas")
	b.set_physics_process(false)
	marcas.process_mode = Node.PROCESS_MODE_DISABLED
	cena.get_node("Som").musica.stop()
	cena.get_node("Som").nivel_efeitos.set_value_no_signal(0)
	await process_frame
	painel._alternar_pausa()
	painel._mostrar_teclas(true)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join("atalhos.png"))
	painel._alternar_pausa()
	b.avancar(Vector2.DOWN,1.0/60)
	for i in 96:
		if i == 0:
			Input.action_press("impacto")
		if i == 30:
			Input.action_release("impacto")
		for marca in marcas.get_children():
			marca._process(1.0/24)
		b._physics_process(1.0/24)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var area := Rect2i(img.get_width()/2-240,img.get_height()/2-160,480,320)
		img.get_region(area).save_webp(pasta.path_join("%03d.webp" % i),true,0.95)
	cena.queue_free()
	await create_timer(0.3).timeout
	quit()
