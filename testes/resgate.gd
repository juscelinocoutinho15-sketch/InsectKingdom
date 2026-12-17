extends SceneTree

var erros := 0

func _initialize() -> void:
	testar.call_deferred()

func verificar(ok: bool, motivo: String) -> void:
	if not ok:
		push_error(motivo)
		erros += 1

func foto(nome: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://ferramentas/animacao/exp-"+nome+".png")

func testar() -> void:
	var cena = preload("res://principal.tscn").instantiate()
	var lab = cena.get_node("Bancadas")
	lab.arquivo = OS.get_environment("TEMP").path_join("ik-resgate-%d.cfg"%Time.get_ticks_usec())
	root.add_child(cena)
	var exp = lab.expedicao
	var b: Besouro = lab.b
	await exp._carregar()
	exp.set_physics_process(false)
	exp.hordas.set_physics_process(false)
	b.set_physics_process(false)
	var f = b.feira
	var fx = f.efeitos
	var r = exp.resgate
	var c = b.combate
	verificar(fx.consumir(5),"Mel de rainha")
	for i in 3:
		verificar(c.atualizar(.02,"impacto",false,false),"Ativar ultimate")
		c.atualizar(.2,"",false,false)
		c.atualizar(.4,"",false,false)
		verificar(fx.ultimates==2-i,"Descontar carga")
	verificar(not c.atualizar(.02,"impacto",false,false),"Impedir quarta ultimate")
	fx.aplicar(0)
	fx.aplicar(2)
	fx.aplicar(4)
	verificar(fx.consumir(6) and fx.ativos.keys()==["forca"],"Orvalho preserva bônus")
	verificar(fx.consumir(8) and b.vida==80 and fx.ativos.furioso==30,"Furioso")
	verificar(fx.consumir(9) and b.receber_dano(10)==0 and b.receber_dano(15)==0 and b.receber_dano(5)==5,"Casca")
	verificar(fx.consumir(10) and c.atualizar(.3,"golpear",false,false) and not c.atualizar(.04,"",false,false),"Pó de asa")
	f._equipar(0,7,1)
	b.vida = 0
	r.atualizar(.1)
	verificar(b.vida==50 and b.itens_rapidos[0].is_empty(),"Casulo automático")
	b.position = exp.to_global(Vector2(1950,1090))
	await physics_frame
	for especie in [exp.hordas.Tatu, exp.hordas.Larva]:
		var mob = especie.new()
		mob.terreno = exp.terreno
		mob.jogador = b
		mob.position = Vector2(1060,1090)
		exp.hordas.add_child(mob)
		mob.set_physics_process(false)
		await physics_frame
		for passo in 900:
			var anterior: Vector2 = mob.position
			exp.hordas.perseguir(mob,126.,1./60.)
			if mob.position.distance_to(anterior)>3.:
				verificar(false,"Salto na perseguição")
				break
			if mob.global_position.distance_to(b.global_position)<80.:
				break
		verificar(mob.global_position.distance_to(b.global_position)<80.,"Contornar tronco: "+str(mob.position))
		mob.queue_free()
	var outro: Besouro = b.duplicate()
	cena.add_child(outro)
	exp.adicionar_jogador(outro,lab.pets)
	outro.global_position = b.global_position+Vector2.RIGHT*88
	await physics_frame
	b.vida = 0
	r.atualizar(1.)
	verificar(r.caidos.has(b) and exp.lider()==outro,"Queda com aliado vivo")
	exp._acompanhar(1.)
	cena.camera.force_update_scroll()
	await foto("queda")
	Input.action_press("interagir")
	r.atualizar(2.5)
	await foto("ajuda")
	Input.action_release("interagir")
	r.atualizar(.1)
	verificar(r.caidos[b].ajuda==0,"Soltar interrompe a ajuda")
	Input.action_press("interagir")
	r.atualizar(4.99)
	verificar(b.vida==0,"Esperar 5 s")
	r.atualizar(.01)
	Input.action_release("interagir")
	verificar(b.vida==50,"Levantar após 5 s")
	b.vida = 0
	r.atualizar(39.99)
	verificar(not r.caidos[b].morto,"Janela de resgate")
	r.atualizar(.01)
	verificar(r.caidos[b].morto,"Fim dos 40 s")
	exp._entrar(exp.Rota.ESPECIAL,Vector2.UP)
	verificar(b.vida==100 and r.caidos.is_empty() and outro.position.distance_to(b.position)<80.,"Reunir equipe na sala especial")
	exp._entrar(0,Vector2.RIGHT)
	outro.vida = 0
	b.vida = 0
	r.atualizar(1.2)
	verificar(paused and r.tela.visible,"Derrota")
	await foto("renascer")
	r.botao.pressed.emit()
	verificar(not paused and exp.sala==-1 and b.vida==100 and outro.vida==100,"Renascer no laboratório")
	cena.queue_free()
	await create_timer(.3).timeout
	print("Resgate: ",erros," falhas")
	quit(erros)
