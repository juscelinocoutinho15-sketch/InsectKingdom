extends SceneTree

var erros := 0

func _initialize() -> void:
	executar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	if not ok:
		erros += 1
		push_error(nome)

func executar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	var lab = cena.get_node("Bancadas")
	lab.arquivo = OS.get_environment("TEMP").path_join("ik-reserva-%d.cfg" % OS.get_process_id())
	root.add_child(cena)
	var t = lab.mapa.get_node("Terrario")
	lab.b.set_physics_process(false)
	lab.b.position = lab.mapa.to_global(Vector2(350,310))
	cena._process(1.0)
	cena.camera.force_update_scroll()
	lab.pets.cores = [0,7,5,8,6,3,4,1,9,2]
	lab.pets.humores = [0,4,2,0,3,1,5,2,0,5]
	lab.pets.equipe = [8,9]
	lab._atualizar_pets()
	var presentes: Array = t.exibidos.duplicate()
	conferir(t.reserva.size()==8 and presentes.size()==4 and 54 not in presentes and 17 not in presentes,"Quatro de oito")
	t.set_process(false)
	var acoes := {}
	var livre := true
	for quadro in 3600:
		t._process(1.0/30)
		livre = livre and Rect2(187,203,24,12).has_point(t.pes[t.CUPULA]) and Rect2(333,166,15,9).has_point(t.pes[t.TOCA])
		for i in 4:
			acoes[t.atividades[i].acao] = true
			for tigela in [Vector2(249,209),Vector2(317,188)]:
				var d: Vector2 = (t.pes[i]-tigela)/Vector2(36,21)
				if d.length()<1:
					livre = false
	conferir(livre,"Manter os pés dentro dos abrigos e longe das tigelas")
	conferir(acoes.size()==5 and t.exibidos==presentes,"Atividades variadas sem rodízio")
	if DisplayServer.get_name()!="headless":
		t._mostrar([9*6,5,7*6,6*6+3])
		for a in t.atividades:
			a.merge({"acao":t.Acao.OBSERVAR,"t":0.,"de":0,"para":0},true)
		t._animar()
		await RenderingServer.frame_post_draw
		var tela := root.get_texture().get_image()
		var tamanho := Vector2i(Vector2(700,570)*Vector2(tela.get_size())/root.get_visible_rect().size)
		tela.get_region(Rect2i(Vector2i.ZERO,tamanho)).save_png("res://ferramentas/animacao/terrario-mapa.png")
		t._mostrar(presentes)
	t.fim_de_missao()
	t._process(30.0)
	conferir(t.exibidos==presentes,"Nenhuma troca diante do jogador")
	lab.b.position.x = 2400
	cena._process(1.0)
	cena.camera.force_update_scroll()
	t._process(0.1)
	conferir(t.exibidos.all(func(tipo): return tipo not in presentes),"Nova seleção fora da câmera")
	lab.pets.equipe = [0,1]
	lab._atualizar_pets()
	conferir(0 not in t.exibidos and 46 not in t.exibidos,"Remover equipados")
	cena.queue_free()
	await process_frame
	await rede()
	print("Terrário: ",erros," falhas")
	quit(erros)

func rede() -> void:
	var salas := []
	var porta := 31000+OS.get_process_id()%15000
	for i in 4:
		var sala := Node.new()
		root.add_child(sala)
		var api := MultiplayerAPI.create_default_interface()
		set_multiplayer(api,sala.get_path())
		var peer := ENetMultiplayerPeer.new()
		peer.set_bind_ip("127.0.0.1")
		var resultado := peer.create_server(porta,3) if i==0 else peer.create_client("127.0.0.1",porta)
		conferir(resultado==OK,"Conectar teste local")
		api.multiplayer_peer = peer
		var t := preload("res://mundo/terrario.gd").new()
		t.name = "Terrario"
		sala.add_child(t)
		salas.append(t)
		var pets := preload("res://mundo/pets.gd").new()
		pets.cores = [i,9,8,7]
		pets.humores = [0,1,2,3]
		pets.equipe = [1]
		t.atualizar(pets)
	await create_timer(0.6).timeout
	for t in salas:
		var lista: Array = t.exibidos.duplicate()
		lista.sort()
		conferir(lista==[0,6,12,18] and t.exibidos==salas[0].exibidos,"Quatro donos sincronizados "+str(lista))
	salas[3].multiplayer.multiplayer_peer.close()
	await create_timer(0.4).timeout
	for i in 3:
		conferir(18 not in salas[i].exibidos and 50 in salas[i].exibidos,"Repor vaga na saída")
		salas[i].multiplayer.multiplayer_peer.close()
