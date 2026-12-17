extends SceneTree
var erros := 0
var arquivo := OS.get_environment("TEMP").path_join("ik-pets-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()])
var lab
var cena

func _initialize() -> void:
	executar.call_deferred()

func conferir(ok: bool, descricao: String) -> void:
	if not ok:
		push_error(descricao)
		erros += 1

func montar() -> void:
	cena = preload("res://principal.tscn").instantiate()
	lab = cena.get_node("Bancadas")
	lab.arquivo = arquivo
	root.add_child(cena)
	lab.b.set_physics_process(false)
	lab.b.position = lab.mapa.to_global(Vector2(525,285))
	cena._process(1.0)
	cena.camera.force_update_scroll()

func foto(nome: String) -> void:
	for i in 5:
		await process_frame
	if lab.aberta==2:
		var caixa = lab.clinica.get_parent()
		conferir(caixa.size.x<=1672 and caixa.size.y<=1088,"Tamanho da janela "+nome+str(caixa.size))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://ferramentas/animacao/"+nome+".png")

func executar() -> void:
	montar()
	await physics_frame
	var vet = lab.mapa.get_node("Veterinaria")
	var origem: Vector2 = lab.b.position
	lab.b.position = lab.mapa.to_global(Vector2(425,155))
	lab.b.avancar(Vector2.RIGHT,110.0/lab.b.velocidade)
	cena._atualizar_profundidade()
	conferir(lab.mapa.to_local(lab.b.position).x>505 and vet.z_index+lab.mapa.z_index>lab.b.z_index,"Passagem atrás da veterinária")
	lab.b.position = origem
	cena._atualizar_profundidade()
	conferir(vet.z_index+lab.mapa.z_index<lab.b.z_index,"Passagem à frente")
	var poses := {}
	for i in 360:
		vet._process(1.0/60)
		poses[vet.corpo.frame] = true
	conferir(poses.size()==4,"Escrita na prancheta")
	lab._abrir()
	var c = lab.clinica
	var pets = lab.pets
	conferir(lab.aberta==2,"Clínica")
	pets.cores = []
	pets.humores = []
	c._render()
	conferir(c.retrato==null,"Coleção vazia")
	for i in 29:
		pets.cores.append((i*7+2)%10)
		pets.humores.append((i*5+i/6)%6)
	c._render()
	c._equipar(3)
	c._equipar(14)
	c.grade.get_child(6).pressed.emit()
	conferir(c.pagina==6 and pets.equipe==[3,14],"Selecionar sem equipar")
	await foto("terrario-colecao")
	c._selecionar(24)
	conferir(c.grade.get_child(5).disabled,"Última página parcial")
	c._alternar_troca()
	await foto("terrario-troca")
	c._clicar_slot(0)
	conferir(pets.equipe==[24,14] and lab.seguidores.has(24),"Substituir na vaga correta")
	c._clicar_slot(1)
	conferir(c.pagina==14,"Rever slime equipado")
	c._equipar(14)
	c._equipar(24)
	c._selecionar(0)
	pets.cores = [0]
	pets.humores = [4]
	c._render()
	c.set_process(false)
	conferir(not c.retrato.has_node("Mechas"),"Retrato sem cabelo duplicado")
	c._process(1.0)
	await foto("retrato-medroso")
	c._process(1.1)
	conferir(c.retrato.material.get_shader_parameter("piscar")>0.99,"Piscada no retrato")
	await foto("retrato-piscada")
	c.set_process(true)
	pets.cores = [2,5]
	pets.humores = [0,2]
	c._equipar(0)
	c._equipar(1)
	conferir(c.campo_nome.text=="","Coleção anterior sem nomes")
	c.campo_nome.text = "  Rubi  "
	c.campo_nome.text_changed.emit(c.campo_nome.text)
	c.campo_nome.text_submitted.emit(c.campo_nome.text)
	conferir(c._nome(0)=="Rubi" and pets.apelido(1)=="","Nome individual")
	c.campo_nome.text = "Gotinha"
	c.campo_nome.text_changed.emit(c.campo_nome.text)
	c.campo_nome.get_parent().get_child(1).pressed.emit()
	await foto("terrario-slimes")
	c._selecionar(1)
	await foto("terrario-laranja")
	c._trocar(1)
	await foto("incubadoras-livres")
	for i in 4:
		pets.estoque.append(i+1)
		c._escolher(i)
		c._inserir(i+1)
		conferir(not pets.recolher(i),"Esperar eclosão")
	pets.prazos[0] = 0
	pets.prazos[1] = Time.get_unix_time_from_system()+37
	pets.prazos[2] = Time.get_unix_time_from_system()+18
	await foto("incubadoras-slimes")
	conferir(lab.visores.size()==4 and lab.visores[0].segundos==0,"Visor de eclosão")
	var casca = lab.ovos_mapa[0]
	conferir(casca.texture!=null and casca.material.get_shader_parameter("eclodido") and casca.get_child_count()==0,"Casca rachada sem slime")
	lab.fundo.hide()
	await foto("casca-incubadora")
	lab.fundo.show()
	for i in range(1,4):
		conferir(lab.ovos_mapa[i].texture!=null and lab.visores[i].segundos>0,"Ovo com contagem")
		conferir(not lab.ovos_mapa[i].material.get_shader_parameter("eclodido"),"Casca intacta durante incubação")
	var copia := preload("res://mundo/pets.gd").new()
	for cor in 10:
		copia.estoque.append(cor)
		conferir(copia.incubar(0,cor),"Incubar cada cor")
		copia.prazos[0] = 0
		conferir(copia.nascer() and not copia.nascer(),"Humor único")
		conferir(copia.recolher(0) and copia.cores.back()==cor,"Cor preservada")
	var humor: int = pets.nascidos[0]
	conferir(humor>=0,"Humor no nascimento")
	c._acolher(0)
	conferir(lab.visores[0].segundos==-1,"Visor livre após acolher")
	conferir(casca.texture==null and casca.material==null,"Retirar a casca ao acolher")
	conferir(pets.cores[2]==1 and pets.humores[2]==humor,"Herança de cor e humor")
	lab._fechar()
	cena.queue_free()
	await process_frame
	montar()
	await physics_frame
	conferir(lab.pets.humores[2]==humor and lab.seguidores.size()==2,"Persistência")
	conferir(lab.pets.apelido(0)=="Gotinha" and lab.pets.apelido(2)=="","Persistência do nome após renomear")
	conferir(lab.seguidores[0].find_children("*","Label",true,false).is_empty(),"Sem nome no mapa")
	lab.b.position = lab.mapa.to_global(Vector2(535,352))
	for i in 65:
		lab.b.avancar(Vector2.RIGHT,1.0/60)
		cena._process(1.0/60)
		lab._process(1.0/60)
	conferir(absf(lab.seguidores[0].fase-lab.seguidores[1].fase)>0.05,"Ritmos independentes")
	var pet = lab.seguidores[0]
	for seguidor in lab.seguidores.values():
		conferir(not seguidor.corpo.has_node("Mechas"),"Cabelo original no mapa")
	conferir(absf(pet.global_position.distance_to(lab.b.position)-81)<2,"Seguir")
	conferir(pet.estado=="movimento","Movimento")
	await foto("slimes-salto")
	lab.b.avancar(Vector2.ZERO,0.016)
	for i in 35:
		lab._process(1.0/60)
	conferir(pet.estado=="repouso","Repouso")
	var piscou := false
	for i in 360:
		lab._process(1.0/60)
		if pet.corpo.texture == pet.piscada:
			piscou = true
		conferir(pet.corpo.position.y in [-23.0,-24.5],"Base no chão")
	conferir(piscou,"Piscar em repouso")
	await foto("slimes-laboratorio")
	lab.b.combate.som.emit("impacto")
	lab._process(0.15)
	conferir(pet.estado=="repouso","Ação do besouro não ativa o slime")
	for i in 166:
		if i%45==0:
			lab.b.combate.som.emit("acerto")
		lab._process(1.0/60)
	conferir(pet.estado=="habilidade","Habilidade")
	await foto("slimes-habilidade")
	var maior := 0.0
	for dir in [Vector2.LEFT,Vector2.DOWN,Vector2.UP,Vector2.RIGHT]:
		for i in 40:
			var antes: Vector2 = pet.global_position
			lab.b.avancar(dir,1.0/60)
			lab._process(1.0/60)
			maior = maxf(maior,antes.distance_to(pet.global_position))
			var outro = lab.seguidores[1]
			conferir(pet.global_position.distance_to(outro.global_position)>=58,"Slimes separados")
			for s in [pet,outro]:
				conferir(s.global_position.distance_to(lab.b.global_position)>51,"Distância do jogador")
	conferir(maior<=10.2,"Sem saltos laterais")
	conferir(not pet.rastro.is_empty(),"Poça ao pular")
	for i in 120:
		lab._process(1.0/60)
	conferir(pet.rastro.is_empty(),"Poça temporária")
	if DisplayServer.get_name()!="headless":
		var fundo := ColorRect.new()
		fundo.color = Color("23152f")
		fundo.size = Vector2(1672,1088)
		lab.add_child(fundo)
		for i in 10:
			for j in 6:
				var icone := Sprite2D.new()
				fundo.add_child(icone)
				icone.position = Vector2(332+j*233,57+i*102)
				icone.scale = Vector2.ONE*0.184
				lab.pets.pintar(icone,i,j)
				if i==0:
					var l := Label.new()
					l.text = lab.pets.HUMORES[j]
					l.position = Vector2(232+233*j,3)
					l.size = Vector2(200,32)
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					l.add_theme_font_size_override("font_size",27)
					fundo.add_child(l)
				icone.position.y += 30
			var nome := Label.new()
			nome.text = lab.pets.NOMES[i]
			nome.position = Vector2(68,68+102*i)
			nome.add_theme_font_size_override("font_size",27)
			fundo.add_child(nome)
		await foto("slimes-60")
	cena.queue_free()
	await create_timer(0.3).timeout
	print("Slimes: %d falhas" % erros)
	quit(erros)
