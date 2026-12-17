extends SceneTree

func _initialize() -> void:
	executar.call_deferred()


func testar_ritmo(fps: int) -> void:
	var npc := preload("res://mundo/cientista.gd").new()
	var corpo := Sprite2D.new()
	corpo.name = "Corpo"
	npc.add_child(corpo)
	root.add_child(npc)
	var ordem := [0]
	var duracao := 0.0
	for i in range(fps*2):
		npc.observar(Vector2.ZERO,1.0/fps)
		if ordem[-1] != npc.quadro:
			ordem.append(npc.quadro)
		if not npc.saudando:
			duracao = float(i+1)/fps
			break
	assert(ordem == [0,1,2,3,4,5,6,7,9,10,11,10,9,8,6,5,4,3,2,1,0])
	assert(absf(duracao-1.52) < 0.06)
	print("%d FPS: %.3f s, %d mudanças de pose" % [fps,duracao,ordem.size()-1])
	npc.queue_free()


func executar() -> void:
	for fps in [30,60,120]:
		testar_ritmo(fps)
	var cena := preload("res://principal.tscn").instantiate()
	cena.get_node("Bancadas").arquivo = OS.get_environment("TEMP").path_join("ik-previa.cfg")
	root.add_child(cena)
	var npc = cena.get_node("Laboratorio/Mapa/Cientista")
	cena.besouro.set_physics_process(false)
	cena.besouro.position = npc.global_position + Vector2(-215,160)
	cena.camera.position.x = cena._alvo_camera()
	cena.set_process(false)
	var vistos := {}
	for i in 600:
		npc.observar(npc.global_position + Vector2(500,0),1.0/60)
		assert(npc.quadro == 0 and not npc.saudando)
	var angulo = npc.lentes.get_shader_parameter("angulo")
	npc.observar(npc.global_position + Vector2(500,0),0.1)
	assert(npc.lentes.get_shader_parameter("angulo") != angulo)
	for i in 240:
		npc.observar(cena.besouro.position,1.0/60)
		vistos[npc.quadro] = true
		assert(npc.corpo.region_rect.end.y <= 1086)
		assert(npc.corpo.region_rect.end.x <= 1448)
		assert(is_zero_approx(npc.corpo.position.y+(npc.corpo.region_rect.size.y/2-10)*npc.corpo.scale.y))
	assert(vistos.size() == 12)
	assert(npc.perto)
	for i in 600:
		npc.observar(cena.besouro.position,1.0/60)
		assert(npc.quadro == 0 and not npc.saudando)
	npc.observar(npc.global_position + Vector2(340,0),0.02)
	assert(npc.perto and not npc.saudando)
	npc.observar(npc.global_position + Vector2(450,0),0.02)
	assert(not npc.perto)
	npc.observar(cena.besouro.position,0.02)
	assert(npc.saudando)
	if DisplayServer.get_name() != "headless":
		npc.mostrar(0)
		cena.camera.force_update_scroll()
		await RenderingServer.frame_post_draw
		var centro: Vector2 = npc.get_global_transform_with_canvas() * Vector2(3,-110)
		var escala := Vector2(root.get_texture().get_image().get_size()) / Vector2(1672,1088)
		var area := Rect2i(Vector2i(centro*escala)-Vector2i(18,6),Vector2i(36,12))
		var referencia: Image
		print("Área das lentes: ",area)
		for ang in [0.0,PI]:
			npc.lentes.set_shader_parameter("angulo",ang)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var lentes := root.get_texture().get_image().get_region(area)
			if referencia:
				print("Lentes em movimento: ",referencia.get_data() != lentes.get_data())
			referencia = lentes
		# Mesmo quadro do corpo e mesma fase dos óculos nas duas capturas.
		var asas := Image.create(600,180,false,Image.FORMAT_RGB8)
		var posicao := Vector2i(centro*escala)-Vector2i(100,73)
		for i in 3:
			npc.tempo = [0.15,1.55,3.85][i]
			npc.queue_redraw()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var repouso := root.get_texture().get_image()
			repouso.convert(Image.FORMAT_RGB8)
			asas.blit_rect(repouso,Rect2i(posicao,Vector2i(200,180)),Vector2i(i*200,0))
			assert(npc.quadro == 0)
		asas.save_png("res://ferramentas/animacao/asas-cientista.png")
		var previa := Image.create(800,540,false,Image.FORMAT_RGB8)
		for i in 12:
			npc.observar(cena.besouro.position,0.15)
			npc.mostrar(i)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var tela := root.get_texture().get_image()
			tela.convert(Image.FORMAT_RGB8)
			previa.blit_rect(tela,Rect2i(700,65,200,180),Vector2i(i%4*200,i/4*180))
			if i == 11:
				tela.save_png("res://ferramentas/animacao/saudacao.png")
		previa.save_png("res://ferramentas/animacao/cientista.png")
		var camadas := Image.create(520,210,false,Image.FORMAT_RGB8)
		npc.mostrar(0)
		for i in 2:
			cena.besouro.position = npc.global_position + [Vector2(-43,-92),Vector2(-43,60)][i]
			cena._atualizar_profundidade()
			await RenderingServer.frame_post_draw
			var captura := root.get_texture().get_image()
			captura.convert(Image.FORMAT_RGB8)
			camadas.blit_rect(captura,Rect2i(posicao-Vector2i(30,10),Vector2i(260,210)),Vector2i(i*260,0))
		camadas.save_png("res://ferramentas/animacao/profundidade-cientista.png")
	print("Cientista: 12 poses, pés alinhados.")
	cena.queue_free()
	await create_timer(0.3).timeout
	quit()
