extends SceneTree

const Pets := preload("res://mundo/pets.gd")

func _initialize() -> void:
	executar.call_deferred()

func executar() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.size = Vector2i(1045,760)
	root.position = Vector2i(-10000,-10000)
	var pets := Pets.new()
	var painel := Control.new()
	root.add_child(painel)
	for cor in 10:
		var nome := Label.new()
		nome.text = Pets.NOMES[cor]
		nome.position = Vector2(4,32+cor*70)
		painel.add_child(nome)
		for humor in 6:
			for salto in 2:
				var retrato := TextureRect.new()
				retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				retrato.size = Vector2(66,66)
				retrato.position = Vector2(100+(humor*2+salto)*76,18+cor*70)
				painel.add_child(retrato)
				pets.pintar(retrato,cor,humor)
				if salto:
					retrato.texture = pets.textura(humor,true)
					retrato.material.set_shader_parameter("parado",false)
					retrato.material.set_shader_parameter("passo_quadro",516.)
					retrato.material.set_shader_parameter("margem_quadro",2.)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0])
	quit()
