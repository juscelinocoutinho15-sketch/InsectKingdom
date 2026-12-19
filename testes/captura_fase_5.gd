extends SceneTree

# Executar com renderização gráfica e -- seguido de uma pasta existente.
func _initialize() -> void:
	capturar.call_deferred()

func imagem(caminho: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(caminho)

func capturar() -> void:
	var pasta := OS.get_environment("IK_BENCH_CAPTURE")
	if pasta.is_empty() or DisplayServer.get_name() == "headless":
		quit(1)
		return
	var cena = preload("res://principal.tscn").instantiate()
	cena.get_node("Bancadas").arquivo = OS.get_temp_dir().path_join("ik-captura-%d.cfg" % OS.get_process_id())
	root.add_child(cena)
	await create_timer(0.7).timeout
	root.mode = Window.MODE_WINDOWED
	await create_timer(0.25).timeout
	root.borderless = true
	root.size = Vector2i(1045,680)
	root.position = Vector2i(-10000,-10000)
	await create_timer(0.5).timeout
	cena.set_process(false)
	await imagem(pasta.path_join("laboratorio.png"))
	var exp = cena.get_node("Expedicao")
	await exp._carregar()
	exp._entrar(0,Vector2.RIGHT)
	exp.set_process(false)
	exp.set_physics_process(false)
	await imagem(pasta.path_join("expedicao.png"))
	cena.queue_free()
	await process_frame
	quit()
