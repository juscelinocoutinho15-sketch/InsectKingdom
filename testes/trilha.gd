extends SceneTree

var erros := 0
func _initialize() -> void:
	executar.call_deferred()

func exigir(ok: bool, texto: String) -> void:
	if not ok:
		erros += 1
		push_error(texto)

var previa := Image.create(900,320,false,Image.FORMAT_RGB8)
var coluna := 0

func foto(cena, centro: Node2D) -> void:
	if DisplayServer.get_name()=="headless":
		return
	cena.camera.position.x = cena._alvo_camera()
	cena.camera.force_update_scroll()
	await RenderingServer.frame_post_draw
	var tela := root.get_texture().get_image()
	tela.convert(Image.FORMAT_RGB8)
	var pos := Vector2i(centro.get_global_transform_with_canvas().origin * Vector2(tela.get_size()) / root.get_visible_rect().size)
	var origem := (pos-Vector2i(150,170)).clampi(0,9999).min(tela.get_size()-Vector2i(300,320))
	previa.blit_rect(tela,Rect2i(origem,Vector2i(300,320)),Vector2i(coluna*300,0))
	coluna += 1
	if coluna==3:
		previa.save_png("res://ferramentas/animacao/trilha.png")

func executar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	var lab = cena.get_node("Bancadas")
	lab.arquivo = OS.get_environment("TEMP").path_join("trilha-%d.cfg" % OS.get_process_id())
	root.add_child(cena)
	var b = lab.b
	b.set_physics_process(false)
	await physics_frame
	lab.set_process(false)
	cena.set_process(false)
	lab.pets.cores = [0,1]
	lab.pets.humores = [0,1]
	lab.pets.equipe = [0,1]
	lab._atualizar_pets()
	var a = lab.seguidores[0]
	var c = lab.seguidores[1]
	var marcas := cena.get_node("Marcas") as Node2D
	exigir(lab.mapa.z_index < marcas.z_index and marcas.z_index < b.z_index,"Marcas entre piso e besouro")
	for npc in [lab.mapa.get_node("Veterinaria"),lab.mapa.get_node("Cientista")]:
		b.position = npc.global_position+Vector2(226,290)
		a.global_position = npc.global_position+Vector2(-42,-77)
		a.trilha.assign([b.position])
		c.global_position = b.position+Vector2(-81,0)
		c.trilha.assign([b.position])
		for i in 240:
			lab._process(1.0/60)
		print(npc.name," distâncias ",a.position.distance_to(b.position)," ",c.position.distance_to(b.position))
		exigir(a.position.distance_to(b.position)<190 and c.position.distance_to(b.position)<190,"Retorno após contornar "+npc.name)
		a.global_position = npc.global_position+Vector2(-46,-73)
		cena._atualizar_profundidade()
		exigir(a.z_index<npc.z_index+lab.mapa.z_index,"Atrás de "+npc.name)
		exigir(marcas.z_index<a.z_index,"Impacto abaixo do slime atrás de "+npc.name)
		await foto(cena,npc)
		a.global_position = npc.global_position+Vector2(-46,58)
		cena._atualizar_profundidade()
		exigir(a.z_index>=npc.z_index+lab.mapa.z_index,"À frente de "+npc.name)
	b.position = lab.mapa.to_global(Vector2(1000,360))
	for pet in [a,c]:
		pet.global_position = b.position+Vector2(0,67)
		pet.trilha.assign([pet.position,b.position])
	for i in 120:
		lab._process(1.0/60)
	exigir(a.position.distance_to(c.position)>=59,"Separar após coincidência")
	cena._atualizar_profundidade()
	await foto(cena,b)
	a.global_position = b.position + Vector2(-60,40)
	c.global_position = b.position + Vector2(60,40)
	cena._atualizar_profundidade()
	cena._marcar_solo(b.position,1.0)
	var marca = marcas.get_child(0)
	marca.set_process(false)
	marca.idade = 1.0
	exigir(marcas.z_index+marca.z_index<mini(a.z_index,c.z_index),"Impacto abaixo dos dois pets")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var tela := root.get_texture().get_image()
		tela.get_region(Rect2i(tela.get_size()/2-Vector2i(210,150),Vector2i(420,300))).save_png("res://ferramentas/animacao/impacto-pets.png")
	# O corredor horizontal é livre. Nas demais direções a pista simulada
	# ultrapassa os móveis, então isolamos o desvio do jogador.
	var mascara: int = b.collision_mask
	for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(1,-1).normalized(),Vector2(-1,1).normalized(),Vector2(1,1).normalized(),Vector2(-1,-1).normalized()]:
		b.collision_mask = mascara if dir.y==0 else 0
		for lado in [-72,72]:
			for preso in [a,c]:
				b.position = Vector2(1412,560)-dir*200
				for pet in [a,c]:
					pet.desvio = Vector2.INF
					pet.trilha.assign([b.position-dir*200,b.position])
					pet.position = b.position + (dir*62+dir.orthogonal()*lado if pet==preso else -dir*pet.distancia)
				var maior := 0.0
				for i in 66:
					var antes: Vector2 = preso.position
					b.position += dir*b.velocidade/60
					lab._process(1.0/60)
					maior = maxf(maior,antes.distance_to(preso.position))
				var atraso: float = (b.position-preso.position).dot(dir)
				exigir(atraso>55 and maior<10.2,"Retomar fila %s pet %d atrás %.1f passo %.1f" % [dir,preso.ordem_pet,atraso,maior])
				for i in 66:
					b.position -= dir*b.velocidade/60
					lab._process(1.0/60)
				for pet in [a,c]:
					var relativo: Vector2 = pet.position-b.position
					exigir(relativo.dot(dir)>55 and absf(relativo.cross(dir))<35,"Inversão %s pet %d posição %s" % [dir,pet.ordem_pet,relativo])
	print("Trilha: ",erros," falhas")
	cena.queue_free()
	await create_timer(0.25).timeout
	await create_timer(0.25).timeout
	quit(erros)
