extends SceneTree

var erros := 0
var arquivo := OS.get_environment("TEMP").path_join("ik-feira-%d.cfg"%Time.get_ticks_usec())

func _initialize() -> void:
	testar.call_deferred()

func conferir(ok: bool, texto: String) -> void:
	if not ok:
		push_error(texto)
		erros += 1

func montar():
	var cena = preload("res://principal.tscn").instantiate()
	var lab = cena.get_node("Bancadas")
	lab.arquivo = arquivo
	root.add_child(cena)
	var exp = lab.expedicao
	exp.adicionar_jogador(lab.b,lab.pets)
	lab.b.combate.em_expedicao = true
	for i in range(1,4):
		var outro = lab.b.duplicate()
		cena.add_child(outro)
		exp.adicionar_jogador(outro,preload("res://mundo/pets.gd").new())
	return lab

func testar() -> void:
	var lab = montar()
	var b = lab.b
	var f = b.feira
	for raridade in f.CHANCE.size():
		var precos := []
		for id in f.IDS.size():
			if f.RARIDADE[id]==raridade:
				precos.append(f.PRECO[id])
		conferir(precos.max()-precos.min()<=1,"Preços próximos na raridade %d"%raridade)
		conferir(precos.min()==[3,8,21,31][raridade],"Preço mínimo na raridade %d"%raridade)
	var agora := int(Time.get_unix_time_from_system())
	conferir(f.renovar(agora) and f.prazo==agora+86400,"24h reais")
	var prazo: int = f.prazo
	f.estoque = f.LIMITE.duplicate()
	conferir(not f.comprar(0),"Sem seiva")
	var exp = lab.expedicao
	var contagem := [0,0,0,0]
	for n in range(1,101):
		contagem[exp.hordas.quantidade_seiva(n)] += 1
	conferir(contagem==[70,18,9,3],"Distribuição do drop")
	exp.hordas.espalhar(exp.to_global(Vector2(1500,1000)),exp.equipe.get_child(0),3)
	conferir(exp.gotas_seiva.get_child_count()==3 and f.seiva==0,"Gotas no mundo")
	var gota = exp.gotas_seiva.get_child(0)
	var parceiro = exp.equipe.get_child(1).jogador
	gota.saltos = 2
	parceiro.global_position = gota.global_position
	gota._physics_process(1./60)
	conferir(parceiro.feira.seiva==1 and f.seiva==0 and gota.is_queued_for_deletion(),"Coleta por qualquer jogador")
	parceiro.feira.seiva = 0
	exp.hordas.limpar()
	conferir(exp.gotas_seiva.get_child_count()==0,"Limpar gotas ao mudar de sala")
	f.seiva = 80
	conferir(f.comprar(0) and f.comprar(0) and f.comprar(1),"Poções")
	conferir(not f.comprar(2) and f.seiva==66,"Dois espaços ocupados")
	conferir(not f.usar(0),"Não gastar se cheio")
	b.vida = 20
	conferir(f.usar(0) and b.vida==40 and b.itens_rapidos[0].quantidade==1,"Cura 20 e pilha")
	conferir(f.usar(1) and b.vida==90,"Cura 50")
	b.combate.energia = 0
	conferir(f.comprar(2) and f.usar(1) and b.combate.energia==b.combate.ACERTOS_ULT,"Mel")
	conferir(f.comprar(3) and f.usar(1) and f.efeitos.ativos.size()==1,"Cogumelo")
	f.efeitos.limpar()
	for i in 5:
		b.vida = 100
		var fx = f.efeitos
		fx.aplicar(i)
		if i==3:
			conferir(b.vida==200 and b.vida_maxima()==200,"Vigor")
		var duracao: int = [10,20,20,50,30][i]
		for passo in duracao*60-1:
			fx._physics_process(1./60)
		conferir(b.tem_efeito(fx.TIPOS[i]),"Duração de "+fx.TIPOS[i])
		fx._physics_process(1./60)
		conferir(fx.ativos.is_empty() and b.vida==(90 if i==0 else 100),"Fim de "+fx.TIPOS[i])
	for i in range(1,4):
		var outra = lab.expedicao.equipe.get_child(i).jogador.feira
		conferir(outra.seiva==0 and outra.renovar(agora),"Perfil separado")
		outra.estoque = [4,-1,-1,-1,1,-1,-1,-1,-1,-1,2]
		outra.seiva = 22+i
		conferir(outra.comprar(4) and outra.seiva==i,"Compra independente")
	conferir(f.seiva==36 and f.estoque.slice(0,5)==[2,1,0,0,1],"Saldo do primeiro jogador")
	lab.get_parent().queue_free()
	await create_timer(.15).timeout
	lab = montar()
	f = lab.b.feira
	conferir(f.seiva==36 and f.prazo==prazo and f.estoque.slice(0,5)==[2,1,0,0,1] and lab.b.itens_rapidos[0].quantidade==1,"Persistência")
	for i in range(1,4):
		var outra = lab.expedicao.equipe.get_child(i).jogador.feira
		conferir(outra.seiva==i and outra.estoque[4]==0 and outra.pets.estoque.size()==1,"Persistência individual")
	conferir(not f.renovar(prazo-1) and f.renovar(prazo) and f.estoque[0]==4,"Virada das 24h")
	await process_frame
	lab.get_parent().queue_free()
	await create_timer(.25).timeout
	print("Feira: ",erros," falhas")
	quit(erros)
