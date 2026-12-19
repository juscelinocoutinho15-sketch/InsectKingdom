extends SceneTree

func _initialize() -> void:
	testar.call_deferred()

func testar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	var lab = cena.get_node("Bancadas")
	var exp = cena.get_node("Expedicao")
	lab.arquivo = OS.get_environment("TEMP").path_join("ik-vida-%d.cfg"%Time.get_ticks_usec())
	root.add_child(cena)
	await physics_frame
	await exp._carregar()
	exp.hordas.set_physics_process(false)
	var b: Besouro = lab.b
	b.set_physics_process(false)
	b.vida = 76
	b.combate.energia = 5
	lab.pets.cores = [0,1]
	lab.pets.humores = [0,1]
	lab.pets.equipe = [0,1]
	lab.pets.visuais = [3,8]
	lab._atualizar_pets()
	await process_frame
	await foto("solo")
	var fx = b.feira.efeitos
	assert(fx.cor_efeito("furioso")==fx.cor_efeito("forca"))
	assert(fx.cor_efeito("po")==fx.cor_efeito("agilidade"))
	assert(fx.cor_efeito("desconhecido")==Color("fff0ba"))
	fx.set_physics_process(false)
	b.feira._equipar(0,8,1)
	b.feira._equipar(1,10,1)
	assert(b.feira.usar(0) and b.vida==56 and b.tem_efeito("furioso"))
	assert(b.feira.usar(1) and b.tem_efeito("po"))
	await process_frame
	await foto("furioso")
	fx._physics_process(20.)
	assert(not b.tem_efeito("po") and b.tem_efeito("furioso"))
	await process_frame
	fx._physics_process(10.)
	assert(fx.ativos.is_empty())
	fx.set_physics_process(true)
	b.vida = 76
	var quantidades := [2,0,1,2]
	for i in range(1,4):
		var outro := b.duplicate() as Besouro
		cena.add_child(outro)
		outro.hide()
		outro.process_mode = Node.PROCESS_MODE_DISABLED
		outro.vida = [76,100,39,87][i]
		outro.combate.energia = [5,0,8,3][i]
		var pets := preload("res://mundo/pets.gd").new()
		pets.cores = [i+3,i+5]
		pets.humores = [i,i+2]
		pets.equipe = range(quantidades[i])
		exp.adicionar_jogador(outro,pets)
	await create_timer(.9).timeout
	for i in 4:
		assert(exp.equipe.get_child(i).retratos.size()==quantidades[i])
	assert(exp.equipe.size.x<=1652)
	await foto("grupo")
	for i in 4:
		var jogador: Besouro = exp.equipe.get_child(i).jogador
		assert(jogador.itens_rapidos.size()==2)
		assert(jogador.equipar_item(0,&"teste",preload("res://arte/icone.svg"),3))
		assert(jogador.equipar_item(1,&"outro",preload("res://interface/icones/janela.svg")))
		assert(not jogador.equipar_item(2,&"extra",preload("res://arte/icone.svg")))
		await process_frame
		jogador.retirar_item(0)
		assert(jogador.itens_rapidos[0].is_empty() and jogador.itens_rapidos[1].id==&"outro")
		jogador.retirar_item(1)
	cena.queue_free()
	await create_timer(.25).timeout
	print("HUD verificado")
	quit()

func foto(nome: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://ferramentas/animacao/exp-hud-"+nome+".png")
