extends SceneTree

var erros := 0
var arquivo := OS.get_environment("TEMP").path_join("ik-lab-%d.cfg" % OS.get_process_id())

func _initialize() -> void:
	executar.call_deferred()

func verificar(ok: bool, texto: String) -> void:
	if not ok:
		erros += 1
		push_error(texto)

func montar():
	var cena := preload("res://principal.tscn").instantiate()
	var lab = cena.get_node("Bancadas")
	lab.arquivo = arquivo
	root.add_child(cena)
	lab.b.set_physics_process(false)
	return lab

func tecla(acao: String) -> void:
	var evento = InputMap.action_get_events(acao)[0].duplicate()
	evento.pressed = true
	root.push_input(evento)
	evento.pressed = false
	root.push_input(evento)

func executar() -> void:
	var lab = montar()
	await physics_frame
	tecla("interagir")
	verificar(not paused,"Fora de alcance")
	lab.b.position = lab.mapa.to_global(Vector2(577,215))
	lab.pets.cores = [6,5]
	lab.pets.humores = [2,0]
	lab.pets.nomear(0,"Amora")
	for n in 3:
		lab.pets.equipe = range(n)
		lab._atualizar_pets()
		tecla("interagir")
		var loja = lab.loja
		verificar(paused and lab.aberta==3 and loja.visible and not lab.clinica.visible,"Bancada pet")
		verificar(loja.seletores.size()==n and (loja.retrato==null)==(n==0),"Prévia da equipe")
		for i in 4:
			loja.abas[i].pressed.emit()
			verificar(loja.aba==i,"Categoria")
		if n==2:
			loja.seletores[1].pressed.emit()
			verificar(loja.selecionado==1 and loja.aba==3,"Segundo pet")
			loja.seletores[0].pressed.emit()
			loja.abas[0].pressed.emit()
			loja.itens[1].pressed.emit()
			verificar(loja.retrato.has_node("Cabeca") and lab.seguidores[0].corpo.has_node("Cabeca"),"Equipar orelhas")
			loja.seletores[1].pressed.emit()
			verificar(not loja.retrato.has_node("Cabeca"),"Segundo slime sem acessório")
			loja.seletores[0].pressed.emit()
			loja.itens[1].pressed.emit()
			verificar(not loja.retrato.has_node("Cabeca") and not lab.seguidores[0].corpo.get_node("Cabeca").visible,"Retirar orelhas")
			loja.itens[1].pressed.emit()
			verificar(loja.nome.text=="Amora" and lab.pets.equipe==[0,1],"Prévia sem alterar equipe")
			await provar(lab,loja)
		for quadro in 4:
			await process_frame
		verificar(loja.get_parent().size.y<=1088 and loja.get_parent().size.x<=1672,"Tamanho da loja")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://ferramentas/animacao/loja-pet-%d.png"%n)
		tecla("pausar")
		verificar(not paused,"Fechar loja")
		if n==2 and DisplayServer.get_name()!="headless":
			lab.b.position = lab.mapa.to_global(Vector2(580,354))
			lab.get_parent()._process(1.0)
			lab.get_parent().camera.force_update_scroll()
			lab._process(0.016)
			await RenderingServer.frame_post_draw
			var tela := root.get_texture().get_image()
			var pet = lab.seguidores[0]
			var escala := Vector2(tela.get_size()) / root.get_visible_rect().size
			var pos := Vector2i(Vector2(pet.get_global_transform_with_canvas().origin)*escala)
			tela.get_region(Rect2i(pos-Vector2i(165,125),Vector2i(330,200))).save_png("res://ferramentas/animacao/tiara-mapa.png")
	lab.b.position = lab.mapa.to_global(Vector2(463,270))
	verificar(lab._perto()==2,"Veterinária acessível")
	lab.b.position = lab.mapa.to_global(Vector2(1875,270))
	tecla("interagir")
	verificar(paused and lab.aberta == 1,"Interação com o cientista")
	for i in 3:
		lab._comprar(i)
	lab._comprar(0)
	verificar(lab.pontos == 0 and lab.b.combate.pesquisa == [1,1,1],"Custo e saldo")
	tecla("pausar")
	verificar(not paused and lab.aberta == -1,"Esc")
	lab.b.position = lab.mapa.to_global(Vector2(1000,360))
	var treino = lab.get_node("../Treino")
	treino.alternar()
	var combate = lab.b.combate
	combate.animacao = "golpe"
	combate._atingir(combate.kit.golpe,160,20,180)
	verificar(treino.get_child(0).vida == 76,"Quitina")
	combate.acertados.clear()
	combate.animacao = "impacto"
	combate._atingir(combate.kit.impacto,160,66,180)
	verificar(treino.get_child(0).vida == 0,"Ressonância")
	combate.limpar()
	combate.atualizar(0.01,"investir",false,false)
	verificar(is_equal_approx(combate.recarga,1.1),"Fibras")
	lab.get_parent().queue_free()
	await process_frame
	lab = montar()
	verificar(lab.pontos == 0 and lab.b.combate.pesquisa == [1,1,1],"Persistência")
	verificar(lab.pets.visual(0)==1 and lab.seguidores[0].corpo.has_node("Cabeca"),"Persistência das orelhas")
	lab.get_parent().queue_free()
	await create_timer(0.3).timeout
	print("Bancadas: %d falhas" % erros)
	quit(erros)

func provar(lab,loja) -> void:
	var fotos := Image.create(1056,476,false,Image.FORMAT_RGB8)
	var indice := 0
	for codigo in [2,3,4,5,8,32,64,16]:
		var aba := 0
		while codigo not in loja.GRUPOS[aba]:
			aba += 1
		loja.abas[aba].pressed.emit()
		loja.itens[codigo].pressed.emit()
		verificar(lab.pets.visual(0)==codigo and lab.pets.visual(1)==0,"Testar "+str(codigo))
		if DisplayServer.get_name()!="headless":
			await process_frame
			await RenderingServer.frame_post_draw
			var tela := root.get_texture().get_image()
			if codigo==16:
				tela.save_png("res://ferramentas/animacao/loja-monoculo.png")
			tela.convert(Image.FORMAT_RGB8)
			var pos: Vector2 = loja.palco.get_global_transform_with_canvas()* (loja.palco.size/2)
			pos *= Vector2(tela.get_size())/root.get_visible_rect().size
			fotos.blit_rect(tela,Rect2i(Vector2i(pos)-Vector2i(132,116),Vector2i(264,238)),Vector2i(indice%4*264,indice/4*238))
		indice += 1
		loja.itens[codigo].pressed.emit()
		verificar(lab.pets.visual(0)==0,"Retirar "+str(codigo))
	if DisplayServer.get_name()!="headless":
		fotos.save_png("res://ferramentas/animacao/acessorios.png")
	loja.abas[0].pressed.emit()
	loja.itens[2].pressed.emit()
	loja.abas[4].pressed.emit()
	loja.itens[8].pressed.emit()
	verificar(lab.pets.visual(0)==10,"Conjunto de morcego")
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://ferramentas/animacao/morcego.png")
	loja.itens[8].pressed.emit()
	loja.abas[0].pressed.emit()
	loja.itens[1].pressed.emit()
	if DisplayServer.get_name()!="headless":
		await conferir_encaixes(lab)

func conferir_encaixes(lab) -> void:
	var fundo := ColorRect.new()
	fundo.color = Color("271831")
	fundo.size = Vector2(1672,1088)
	lab.add_child(fundo)
	for h in 6:
		for codigo in range(1,6):
			var pet := TextureRect.new()
			pet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pet.size = Vector2(194,194)
			pet.position = Vector2(51+h*275,25+205*(codigo-1))
			fundo.add_child(pet)
			lab.pets.pintar(pet,4,h)
			lab.pets.Acessorios.aplicar(pet,codigo,h,194)
			verificar(pet.material.get_shader_parameter("encaixe").z>0,"Encaixe da cabeça")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://ferramentas/animacao/encaixes.png")
	fundo.queue_free()
