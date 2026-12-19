extends SceneTree

const Rota := preload("res://interface/rota.gd")
var erros := 0
var cena
var lab
var exp
var b

func _initialize() -> void:
	executar.call_deferred()

func conferir(ok: bool, descricao: String) -> void:
	if not ok:
		erros += 1
		push_error(descricao)

func foto(nome: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://ferramentas/animacao/exp-"+nome+".png")

func caminhar(ponto: Vector2) -> void:
	var alvo: Vector2 = exp.to_global(ponto)
	for passo in 520:
		if b.position.distance_to(alvo)<4:
			return
		b.avancar(b.position.direction_to(alvo),1.0/60)
		exp._process(1.0/60)
	conferir(false,"Caminho bloqueado na sala %d em %s rumo a %s"%[exp.sala,b.position,alvo])

func conferir_pedras() -> void:
	# Pontos no interior das pedras laterais e no chão livre à frente, no atlas.
	for arte in exp.terreno.ilhas:
		var origem: Vector2 = arte.region_rect.position
		if origem.y!=341 or origem.x==512:
			continue
		var fonte := origem.x==0
		var rochas := [Vector2(102,535),Vector2(339,591)] if fonte else [Vector2(1130,519),Vector2(1386,544)]
		var consulta := PhysicsPointQueryParameters2D.new()
		consulta.exclude = [b.get_rid()]
		var mundo: PhysicsDirectSpaceState2D = b.get_world_2d().direct_space_state
		for ponto in rochas:
			consulta.position = arte.to_global(ponto-origem+arte.get_rect().position)
			conferir(not mundo.intersect_point(consulta).is_empty(),"Pedra lateral sem colisão na sala %d"%exp.sala)
		consulta.position = arte.to_global(Vector2(0,60))
		conferir(mundo.intersect_point(consulta).is_empty(),"Chão bloqueado na sala %d"%exp.sala)

func testar_giro() -> void:
	var h = exp.hordas
	h.set_physics_process(false)
	h._physics_process(1.)
	var tatu = h.get_child(0)
	tatu.set_physics_process(false)
	tatu.position = Vector2(760,1090)
	await physics_frame
	tatu._physics_process(.65)
	await foto("surgir")
	tatu._physics_process(.3)
	tatu._physics_process(.59)
	conferir(tatu.estado==tatu.ENROLAR,"Preparar giro")
	tatu._physics_process(.8)
	for i in 9:
		tatu._physics_process(1./60)
	await foto("giro")
	Input.action_press("defender")
	b._physics_process(.13)
	Input.action_release("defender")
	for i in 18:
		tatu._physics_process(1./60)
	conferir(tatu.estado==tatu.TONTO and b.vida==100,"Bloqueio atordoa %s %s %d %d"%[tatu.global_position,b.position,tatu.estado,b.vida])
	tatu._physics_process(.25)
	await foto("tonto")
	b.combate.limpar()
	for caso in ["esquiva","dano","parede","tronco"]:
		tatu.position = Vector2(620,1090)
		tatu.rumo = Vector2.LEFT
		if caso=="parede":
			tatu.position.x = 315
		if caso=="tronco":
			tatu.position.x = 1060
			tatu.rumo = Vector2.RIGHT
		if caso=="esquiva":
			b.combate.animacao = "esquiva"
			b.combate.tempo = .12
		tatu.mudar(tatu.GIRAR)
		for i in 19:
			tatu._physics_process(1./60)
		if caso=="esquiva":
			conferir(tatu.estado==tatu.GIRAR and b.vida==100,"Esquiva atravessa")
		elif caso=="dano":
			conferir(tatu.estado==tatu.RECUPERAR and b.vida==88,"Dano único")
		else:
			conferir(tatu.estado==tatu.TONTO,"Colisão "+caso)
		b.combate.limpar()
	for fps in [30,60,120]:
		tatu.position = Vector2(500,1200)
		tatu.rumo = Vector2.RIGHT
		tatu.mudar(tatu.GIRAR)
		for i in fps:
			tatu._physics_process(1./fps)
			if tatu.estado!=tatu.GIRAR:
				break
		conferir(tatu.estado==tatu.RECUPERAR and absf(tatu.position.x-1065.5)<.1,"Alcance a %d FPS"%fps)
	tatu.position = exp.to_local(b.position)+Vector2.RIGHT*70
	conferir(not b.combate.atualizar(.01,"impacto",false,true),"Impacto aguarda carga")
	b.combate.energia = b.combate.ACERTOS_ULT
	b.combate.atualizar(1.2,"impacto",false,true)
	b.combate.atualizar(.01,"",false,false)
	b.combate.atualizar(.2,"",false,false)
	conferir(tatu.vida==40,"Sobrevive ao impacto carregado")
	conferir(b.combate.energia==0,"Impacto consome a carga")
	b.combate.limpar()
	b.combate.animacao = "golpe"
	b.combate.direcao = Vector2.RIGHT
	b.combate._atingir(b.combate.kit.golpe,117,20,63)
	b.combate._atingir(b.combate.kit.golpe,117,20,63)
	conferir(b.combate.energia==1 and tatu.vida==20,"Um acerto por alvo no golpe")
	conferir(tatu.receber_dano(40) and tatu.sprite.frame==9,"Início da queda")
	tatu._physics_process(.2)
	conferir(tatu.sprite.frame==10,"Queda")
	tatu._physics_process(2.)
	conferir(tatu.sprite.frame==11 and tatu.modulate.a==1. and not tatu.is_in_group("alvos"),"Repouso após derrota")
	tatu._physics_process(.4)
	conferir(tatu.modulate.a>0 and tatu.modulate.a<1,"Desaparecimento gradual")
	tatu._physics_process(.4)
	conferir(tatu.is_queued_for_deletion(),"Fim da animação")
	b.combate.limpar()
	b.vida = 100
	b.avancar(Vector2.ZERO,1./60)
	h.iniciar(0)
	h.set_physics_process(true)

func testar_larva() -> void:
	var h = exp.hordas
	h.set_physics_process(false)
	h._physics_process(1.)
	h.get_child(0).set_physics_process(false)
	h.get_child(0).hide()
	h._physics_process(1.)
	var larva = h.get_child(1)
	larva.set_physics_process(false)
	larva.position = Vector2(805,1090)
	larva._physics_process(.6)
	await foto("larva-terra")
	larva._physics_process(.35)
	var quadros := {}
	for i in 29:
		larva._physics_process(1./60)
		quadros[larva.sprite.frame] = true
	conferir(larva.sprite.texture==larva.PASSOS and larva.sprite.frame==11,"Arco da larva")
	await foto("larva-arco")
	for i in 31:
		larva._physics_process(1./60)
		if larva.estado==larva.CUSPIR:
			break
		quadros[larva.sprite.frame] = true
	conferir(quadros.size()==16,"Todos os quadros do rastejo")
	conferir(larva.estado==larva.CUSPIR,"Ataque distante")
	quadros.clear()
	for i in 38:
		larva._physics_process(1./60)
		quadros[larva.sprite.frame] = true
	conferir(quadros.size()==7 and exp.projeteis.get_child_count()==0,"Preparação do cuspe")
	larva._physics_process(.03)
	var gota = exp.projeteis.get_child(0)
	gota.set_physics_process(false)
	gota._physics_process(gota.duracao*.5)
	conferir(not gota.atingiu and gota.sprite.position.y< -130 and b.vida==100,"Voo em arco")
	await foto("larva-cuspe")
	gota._physics_process(.75)
	conferir(gota.atingiu and b.vida==91,"Gosma acerta uma vez")
	gota._physics_process(.12)
	await foto("larva-impacto")
	conferir(gota.impacto.jato.frame==4 and b.vida==91,"Respingo sem dano repetido")
	gota.queue_free()
	await process_frame
	larva.position = Vector2(1070,1090)
	var inicio: Vector2 = b.position
	b.position = exp.to_global(Vector2(1950,1090))
	larva._cuspir()
	gota = exp.projeteis.get_child(-1)
	gota._physics_process(1.2)
	conferir(gota.atingiu and gota.destino.x<400 and b.vida==91,"Tronco interrompe gosma")
	b.position = inicio
	larva.position = Vector2(805,1090)
	larva._cuspir()
	gota = exp.projeteis.get_child(-1)
	b.position += Vector2(0,140)
	gota._physics_process(1.2)
	conferir(gota.atingiu and b.vida==91,"Sair da área antes da queda")
	b.position = inicio
	larva.position = Vector2(442,1300)
	larva.rumo = Vector2.UP
	larva.mudar(larva.CUSPIR)
	larva._physics_process(.66)
	gota = exp.projeteis.get_child(-1)
	conferir(larva.sprite.frame==11 and gota.destino.normalized()==Vector2.UP,"Disparo vertical")
	b.combate.atualizar(.13,"defender",true,false)
	gota._physics_process(1.2)
	conferir(gota.atingiu and b.vida==91,"Bloquear gosma")
	for anterior in exp.projeteis.get_children():
		anterior._physics_process(.6)
	await process_frame
	b.combate.limpar()
	for defesa in [true,false]:
		# O bloqueio perfeito empurra e atordoa a larva.
		for passo in 30:
			if not larva.has_meta("reacao_combate"):
				break
			larva._physics_process(1./60)
		larva.position = Vector2(535,1090)
		larva.mudar(larva.RASTEJAR)
		larva._physics_process(.15)
		conferir(larva.estado==larva.MORDER,"Mordida de perto")
		if defesa:
			b.combate.atualizar(.13,"defender",true,false)
		quadros.clear()
		for i in 26:
			larva._physics_process(1./60)
			quadros[larva.sprite.frame] = true
		conferir(quadros.size()==7,"Sequência da mordida")
		conferir(b.vida==(91 if defesa else 77),"Dano da mordida")
		b.combate.limpar()
	await foto("larva-mordida")
	conferir(not larva.receber_dano(60) and larva.vida==12,"Larva com 72 de vida")
	conferir(larva.receber_dano(12),"Derrotar larva")
	conferir(is_equal_approx(larva.explosao.scale.x,.6),"Escala da explosão")
	larva._physics_process(.2)
	await foto("larva-gosma")
	conferir(larva.explosao.jato.z_index<0 and larva.explosao.gotas.all(func(p): return p.z_index<0),"Gosma de morte atrás dos personagens")
	larva._physics_process(.58)
	await foto("larva-poca")
	larva._physics_process(.82)
	conferir(larva.is_queued_for_deletion() and b.vida==77,"Explosão apenas visual")
	h.iniciar(0)
	conferir(exp.projeteis.get_child_count()==0,"Limpar gosma")
	b.vida = 100
	h.set_physics_process(true)

func testar_minhoca() -> void:
	var h = exp.hordas
	h.set_physics_process(false)
	var m = h.Minhoca.new()
	m.jogador = b
	m.terreno = exp.terreno
	m.position = h.to_local(b.global_position)+Vector2(390,0)
	h.add_child(m)
	m.set_physics_process(false)
	await physics_frame
	var volume: float = exp.som.nivel_efeitos.value
	exp.som.nivel_efeitos.set_value_no_signal(0)
	m._atualizar_tunel()
	conferir(not m.escavacao.playing,"Escavação silenciada")
	exp.som.nivel_efeitos.set_value_no_signal(75)
	m._atualizar_tunel()
	var longe: float = m.escavacao.volume_db
	conferir(m.escavacao.playing and m.escavacao.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Escavação contínua")
	var origem: Vector2 = b.position
	for i in 78:
		m._physics_process(1./60)
	conferir(m.escavacao.volume_db>longe+3.,"Escavação aumenta com a aproximação")
	conferir(m.rastro.size()>=13,"Trilha de terra longa")
	conferir(m.rastro.size()>2 and not m.receber_dano(100) and m.vida==m.VIDA,"Rastro subterrâneo")
	await foto("minhoca-rastro")
	await physics_frame
	var subida := {}
	for i in 90:
		m._physics_process(1./60)
		if m.pose>=0:
			subida[m.pose] = true
		if m.pose==8:
			conferir(m.z_index>b.z_index,"Saída visível aos pés do besouro")
			await foto("minhoca-saida")
		if m.estado==m.PRENDER:
			break
	conferir(subida.size()==10,"Dez poses na saída da terra")
	conferir(b.captor==m,"Emboscada")
	conferir(not m.escavacao.playing,"Som subterrâneo para ao emergir")
	for nome in ["romper","enrolar"]:
		conferir(exp.som.vozes.any(func(v): return v.stream==exp.som.sons["minhoca_"+nome]),"Som de "+nome)
	var poses := {}
	for passo in 21:
		m._physics_process(.01)
		poses[m.quadro_aperto] = true
	conferir(m.costas.z_index<b.z_index and m.volta.z_index>b.z_index and not m.sprite.visible,"Volta em torno do besouro")
	await foto("minhoca-captura")
	for passo in 30:
		m._physics_process(.01)
		poses[m.quadro_aperto] = true
	conferir(poses.size()==16 and m.terra_opacidade==1.,"Aperto com 16 poses e terra na base")
	await foto("minhoca-aperto")
	b.avancar(Vector2.RIGHT,.1)
	b.combate.atualizar(.2,"investir",false,false)
	b.combate.atualizar(.1,"esquivar",false,false)
	m._physics_process(1.48)
	conferir(b.captor==m and b.position==origem and b.vida==94,"Imobilização até 1,99 s")
	m._physics_process(.01)
	conferir(not b.captor and b.vida==92,"Liberação e quatro pulsos em 2 s")
	conferir(exp.som.vozes.filter(func(v): return v.stream==exp.som.sons["minhoca_aperto"]).size()==4,"Quatro apertos audíveis")
	conferir(m.rastro.is_empty() and not m.volta.visible and not m.costas.visible and m.sprite.visible,"Limpar volta e rastro")
	b.avancar(Vector2.LEFT,.3)
	var repouso := {}
	for passo in 90:
		m._physics_process(1./60)
		repouso[m.pose] = true
		if passo==22:
			await foto("minhoca-repouso")
	conferir(repouso.size()>=8,"Variação de poses fora da terra")
	conferir(m.terra_opacidade==0.,"Terra assenta após a soltura")
	conferir(b.position!=origem,"Movimento recuperado")
	b.position = origem
	m._mudar(m.ENTERRAR)
	conferir(exp.som.vozes[exp.som.proxima-1].stream==exp.som.sons["minhoca_enterrar"],"Som ao voltar ao túnel")
	var descida := {}
	for passo in 31:
		m._physics_process(1./60)
		if m.pose>=0:
			descida[m.pose] = true
	conferir(descida.size()==10 and m.estado==m.ESCAVAR,"Retorno ao túnel")
	m._mudar(m.AVISO)
	m._physics_process(.27)
	b.combate.atualizar(.1,"esquivar",false,false)
	m._physics_process(.17)
	conferir(not b.captor and m.estado==m.EXPOSTA,"Evitar a captura com esquiva")
	b.combate.limpar()
	b.position = origem
	m._mudar(m.PRENDER)
	var energia: int = b.combate.energia
	b.combate.proximo_golpe = 2
	b.combate.atualizar(.2,"golpear",false,false)
	conferir(m.vida<m.VIDA and b.position==origem,"Revidar sem avançar")
	b.combate.limpar()
	b.combate.energia = energia
	conferir(m.receber_dano(m.VIDA) and not b.captor,"Morte solta o besouro")
	conferir(exp.som.vozes.any(func(v): return v.stream==exp.som.sons["minhoca_queda"]),"Som de queda")
	b.avancar(Vector2.LEFT,.3)
	var queda := {}
	for passo in 37:
		m._physics_process(1./60)
		queda[m.pose] = true
	conferir(queda.size()>=9 and m.pose==24,"Queda progressiva")
	await foto("minhoca-queda")
	b.position = origem
	var outra = h.Minhoca.new()
	outra.jogador = b
	outra.terreno = exp.terreno
	outra.position = m.position
	h.add_child(outra)
	outra._mudar(outra.PRENDER)
	h.iniciar(0)
	conferir(not b.captor,"Trocar de sala solta o besouro")
	exp.som.nivel_efeitos.set_value_no_signal(volume)
	b.vida = 100
	h.set_physics_process(true)

func testar_chefe() -> void:
	var h = exp.hordas
	var g = h.chefe
	conferir(h.ativa and g!=null,"Chefe bloqueia a saída")
	g.set_physics_process(false)
	h.set_physics_process(false)
	b.vida = 100
	b.combate.limpar()
	g._physics_process(1.75)
	exp._process(1.)
	conferir(g.silhueta.visible and not g.sprite.visible and not exp.vida_chefe.visible,"Apenas sombra na chegada")
	conferir(not exp.som.musica.playing,"Asas sem trilha")
	await foto("goliat-sombra")
	g._physics_process(1.4)
	g._physics_process(.86)
	exp._process(1.)
	conferir(g.urrou and g.position==exp.Clareira.CENTRO and not exp.vida_chefe.visible,"Berro no centro")
	conferir(exp.som.musica.playing and exp.som.musica.stream==exp.som.GOLIAT,"Trilha do chefe no berro")
	await foto("goliat-berro")
	g._physics_process(1.12)
	exp._process(1.)
	conferir(g.vida==1728 and exp.vida_chefe.visible and g.is_in_group("alvos"),"Início do combate")
	var outro := b.duplicate() as Besouro
	cena.add_child(outro)
	outro.process_mode = Node.PROCESS_MODE_DISABLED
	outro.hide()
	outro.vida = 15
	outro.position = b.position+Vector2(3000,0)
	exp.adicionar_jogador(outro,lab.pets)
	for esperado in [outro,outro,b,outro]:
		g._escolher_alvo()
		conferir(g.alvo==esperado,"Prioridade de vida e rotação de alvo")
	outro.vida = 0
	g._escolher_alvo()
	conferir(g.alvo==b,"Ignorar jogador derrotado")
	exp.equipe.get_child(-1).free()
	outro.queue_free()
	exp._posicionar(exp.to_global(Vector2(980,1090)))
	exp._acompanhar(1.)
	await physics_frame
	g._physics_process(.55)
	conferir(g.estado==g.SUBIR and not g.is_in_group("alvos"),"Decolagem")
	g._physics_process(1.)
	g._physics_process(.79)
	await foto("goliat-voo")
	g._physics_process(.42)
	conferir(g.estado==g.MERGULHAR and not g.receber_dano(40) and g.vida==g.VIDA,"Proteção no ar")
	var mira: Vector2 = g.destino
	b.position.x -= 280
	exp._acompanhar(1.)
	g._physics_process(.45)
	await foto("goliat-mira")
	g._physics_process(.45)
	conferir(g.position==mira and b.vida==100 and g.is_in_group("alvos"),"Escapar do mergulho")
	await foto("goliat-impacto")
	g._physics_process(2.2)
	b.position.x = g.global_position.x-110
	g._physics_process(.1)
	g._physics_process(.55)
	await foto("goliat-golpe")
	g._physics_process(.35)
	conferir(b.vida==77,"Martelada")
	g._physics_process(1.2)
	b.combate.atualizar(.13,"defender",true,false)
	g._physics_process(.1)
	g._physics_process(.9)
	conferir(b.vida==77,"Bloqueio")
	b.combate.limpar()
	for dt in [1.2,.1,1.,1.25,.9,.1]:
		g._physics_process(dt)
	conferir(b.vida==41,"Esmagamento único")
	conferir(not g.receber_dano(990) and g.vida==g.VIDA/2 and not g.receber_dano(50),"Interromper em 50%")
	g._physics_process(.85)
	conferir(g.estado==g.RUGIR and g.urrou and g.altura==0,"Rugir antes da fuga")
	g._physics_process(.7)
	conferir(g.estado==g.FUGA,"Decolar depois do rugido")
	g._physics_process(.65)
	await foto("goliat-fuga")
	g._physics_process(1.)
	conferir(g.estado==g.AUSENTE and not g.visible and h.total==2,"Fuga antes das duas hordas")
	conferir(exp.gotas_seiva.get_child_count()==0,"Fuga sem prêmio")
	conferir(exp.som.musica.stream==exp.som.GOLIAT,"Trilha durante reforços")
	var mortos := [0,0]
	for passo in 16:
		h._physics_process(2.)
		if g.estado!=g.AUSENTE:
			break
		for inimigo in h.get_children():
			if inimigo==g or inimigo.vida<=0:
				continue
			inimigo.set_physics_process(false)
			inimigo._physics_process(.7)
			mortos[h.atual-1] += 1
			inimigo.receber_dano(inimigo.VIDA)
			inimigo._physics_process(.65)
		await physics_frame
	conferir(mortos==[4,5] and g.estado==g.CHEGADA and h.ativa,"Duas hordas e retorno")
	g._physics_process(1.5)
	g._physics_process(1.2)
	exp._process(1.)
	conferir(g.vida==g.VIDA/2 and exp.vida_chefe.visible and g.estado==g.PASSOS,"Retorno com meia vida")
	await foto("goliat-retorno")
	conferir(g.furioso and g.sprite.material!=null,"Forma furiosa")
	g._physics_process(.1)
	g._physics_process(.53)
	conferir(g.estado==g.CHIFRADA,"Ataque em linha")
	await foto("goliat-aviso")
	g._physics_process(.43)
	var fenda = exp.projeteis.get_child(-1)
	fenda.set_physics_process(false)
	fenda._physics_process(.6)
	conferir(b.vida==13,"Fissura acerta o jogador")
	fenda._physics_process(.12)
	conferir(b.vida==13,"Fissura não repete dano")
	await foto("goliat-fissura")
	g._physics_process(.94)
	conferir(g.estado==g.PASSOS,"Recuperação acelerada")
	var anteriores: int = exp.gotas_seiva.get_child_count()
	conferir(g.receber_dano(g.VIDA),"Derrota de Goliat")
	conferir(exp.som.musica.playing and exp.som.musica.stream==exp.som.TERRARIO,"Trilha de expedição ao zerar a vida")
	var quadros := []
	for i in 8:
		g._physics_process(.135)
		if not g.sprite.region_rect in quadros:
			quadros.append(g.sprite.region_rect)
	conferir(quadros.size()>=7,"Sequência de queda")
	var premio: Array = exp.gotas_seiva.get_children().slice(anteriores)
	for placa in exp.equipe.get_children():
		var unidades := 0
		for gota in premio:
			if gota.dono==placa.jogador:
				unidades += 1
		conferir(unidades>=20 and unidades<=30,"Prêmio individual do Goliat")
	for gota in premio:
		for passo in 27:
			gota._physics_process(1./60.)
	await foto("goliat-queda")
	h._physics_process(.1)
	conferir(h.ativa,"Aguardar queda")
	g._physics_process(1.)
	h._physics_process(.1)
	conferir(not h.ativa and exp.sala in h.concluidas,"Retorno liberado")
	h.set_physics_process(true)
	b.vida = 100

func vencer_hordas() -> void:
	var h = exp.hordas
	if exp.sala==10:
		await testar_chefe()
		return
	if exp.sala==6 or exp.sala in h.concluidas:
		conferir(not h.ativa,"Sala livre")
		return
	conferir(h.ativa and h.total>=1 and h.total<=3,"Hordas da sala")
	var mortos := 0
	for i in 24:
		h._physics_process(2.)
		if not h.ativa:
			break
		for tatu in h.get_children():
			if tatu.vida<=0:
				continue
			if tatu.get_script()==h.Minhoca:
				tatu._physics_process(4.6)
				tatu._physics_process(.3)
			tatu._physics_process(.68)
			conferir(tatu.receber_dano(tatu.VIDA),"Derrotar inimigo")
			mortos += 1
			tatu._physics_process(.6)
		await physics_frame
	conferir(not h.ativa and mortos>=3*h.total and mortos<=5*h.total,"Concluir ondas")

func testar_cinematica() -> void:
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_B
	tecla.pressed = true
	root.push_input(tecla)
	conferir(exp.sala==-1,"B não inicia expedição no laboratório")
	tecla.keycode = KEY_N
	root.push_input(tecla)
	conferir(exp.sala==-1,"N não inicia expedição no laboratório")
	await exp._carregar()
	b.set_physics_process(true)
	var origem: Vector2 = b.position
	root.push_input(tecla)
	conferir(exp.sala==6 and exp.destinos()==[0] and exp.som.musica.stream==exp.som.ESPECIAL,"N leva à sala especial")
	await physics_frame
	var mercado = exp.terreno.mercado
	conferir(exp.terreno.ilhas.is_empty() and mercado.has_node("Calçamento"),"Piso da feira sem fontes nem cristais")
	b.position = mercado.global_position+Vector2(0,570)
	for i in 70:
		b.avancar(Vector2.UP,1./60)
	conferir(b.position.y<mercado.global_position.y+160,"Entrada livre na feira")
	conferir(mercado.figuras.size()==5 and mercado.luzes.size()==4,"Quatro bancadas com lanternas")
	for item in mercado.figuras:
		conferir(is_equal_approx(item.scale.x,.91 if item==mercado.npc else .444),"Escala da feira")
		var pe: Vector2 = item.global_position
		b.position = pe+Vector2(0,120)
		for i in 30:
			b.avancar(Vector2.UP,1./60)
		conferir(b.position.y>pe.y-18 and b.position.y<pe.y+42,"Base sólida de "+str(item.get_parent().name))
	for lado in [-1,1]:
		b.position = mercado.global_position+Vector2(lado*113,100)
		for i in 55:
			b.avancar(Vector2.UP,1./60)
		conferir(b.position.y<mercado.global_position.y-155,"Circular ao lado do mercador")
	b.position = mercado.global_position+Vector2(-113,-80)
	for i in 37:
		b.avancar(Vector2.RIGHT,1./60)
	conferir(b.position.x>mercado.global_position.x+95,"Passar atrás do mercador")
	exp._posicionar(mercado.global_position+Vector2(0,140))
	exp._acompanhar(1.)
	cena.camera.force_update_scroll()
	mercado._animar(1.35)
	conferir(mercado.quadro==18,"Abriu o casaco")
	for passo in 75:
		mercado._animar(.1)
		conferir(mercado.quadro>=18 and mercado.quadro<=22,"Mão segura o casaco")
	await foto("gorgulho")
	if "--mercador" in OS.get_cmdline_user_args():
		b.feira.estoque = b.feira.LIMITE.duplicate()
		b.feira.prazo = int(Time.get_unix_time_from_system())+86400
		b.feira.cor = 6
		lab.seiva = 42
	var falar := InputEventAction.new()
	falar.action = "interagir"
	falar.pressed = true
	root.push_input(falar)
	conferir(mercado.loja.visible and paused,"Abrir loja do Gorgulho")
	var seiva_anterior: int = lab.seiva
	lab.seiva = 12345
	mercado.loja._process(0.)
	conferir(mercado.loja.saldo.text=="12345","Atualizar saldo de seiva")
	lab.seiva = seiva_anterior
	mercado.loja._process(0.)
	conferir(mercado.loja.saldo.text==str(seiva_anterior),"Restaurar saldo de seiva")
	var anterior: Rect2 = mercado.loja.retrato.region_rect
	await foto("gorgulho-loja-inicio")
	mercado.loja._process(2.)
	await foto("gorgulho-loja")
	if "--mercador" in OS.get_cmdline_user_args():
		mercado.loja.comprar.pressed.emit()
		conferir(lab.seiva==39 and b.feira.estoque[0]==3,"Comprar poção")
		mercado.loja.produtos.get_child(4).pressed.emit()
		var ovos: int = lab.pets.estoque.size()
		mercado.loja.comprar.pressed.emit()
		conferir(lab.pets.estoque.size()==ovos+1 and lab.pets.estoque.back()==6 and lab.seiva==17,"Ovo na clínica")
		conferir(not b.feira.comprar(4) and lab.seiva==17,"Ovo esgotado")
		mercado.loja.proxima.pressed.emit()
		await foto("raridades")
		mercado.loja.proxima.pressed.emit()
		conferir(mercado.loja.selecionado==10,"Última página")
		var reset := InputEventKey.new()
		reset.keycode = KEY_L
		reset.pressed = true
		root.push_input(reset)
		conferir(b.feira.estoque[0]==4 and lab.seiva==17 and mercado.loja.pagina==0,"Renovar sem alterar carteira")
	conferir(mercado.loja.retrato.region_rect!=anterior,"Retrato animado na loja")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	conferir(not paused and not mercado.loja.visible,"Fechar loja com Esc")
	if "--mercador" in OS.get_cmdline_user_args():
		b.vida = 54
		var usar := InputEventKey.new()
		usar.keycode = KEY_1
		usar.pressed = true
		root.push_input(usar)
		conferir(b.vida==74 and b.itens_rapidos[0].is_empty(),"Usar poção com tecla 1")
		var saldo_antes: int = lab.seiva
		exp.hordas.espalhar(b.global_position+Vector2(0,550),exp.equipe.get_child(0),3)
		for i in 56:
			await physics_frame
		conferir(lab.seiva==saldo_antes and exp.gotas_seiva.get_child_count()==3,"Seiva aguardando coleta")
		await foto("seiva")
		var inicio_coleta: Vector2 = b.global_position
		for gota in exp.gotas_seiva.get_children():
			if is_instance_valid(gota):
				b.global_position = gota.global_position
				await physics_frame
				await physics_frame
		conferir(lab.seiva==saldo_antes+3 and exp.gotas_seiva.get_child_count()==0,"Coleta por contato")
		b.global_position = inicio_coleta
		exp._acompanhar(1.)
	b.position.y += 50
	exp._acompanhar(1.)
	conferir(mercado.perto,"Não fechar no limite da interação")
	b.position.y += 65
	exp._acompanhar(1.)
	mercado._animar(1.35)
	conferir(mercado.quadro<=5,"Fechar ao afastar")
	cena.camera.force_update_scroll()
	await process_frame
	await process_frame
	conferir(not mercado.placa.visible,"Nome fora da barra superior")
	await foto("gorgulho-fechado")
	root.push_input(tecla)
	b.position = exp.to_global(exp._portal(Vector2.DOWN))
	exp._physics_process(1./60)
	conferir(exp.sala==0 and b.position==origem and exp.som.musica.stream==exp.som.TERRARIO,"Voltar ao ponto de origem")
	conferir(exp.terreno.mercado==null,"Remover bancadas ao sair")
	if "--mercador" in OS.get_cmdline_user_args():
		exp.voltar()
		return
	tecla.keycode = KEY_B
	exp.hordas._physics_process(1.)
	exp.projeteis.add_child(Node2D.new())
	root.push_input(tecla)
	conferir(exp.sala==10 and exp.hordas.get_child_count()==1 and exp.projeteis.get_child_count()==0,"B limpa a sala e inicia Goliat")
	var g = exp.hordas.chefe
	root.push_input(tecla)
	conferir(g==exp.hordas.chefe,"B não reinicia o chefe")
	conferir(not b.is_physics_processing(),"Entrada pausa os controles")
	for i in 340:
		await physics_frame
		if g.estado==g.PASSOS:
			break
	conferir(g.estado==g.PASSOS and b.is_physics_processing(),"Controles após o berro")
	g.receber_dano(g.METADE)
	for i in 1000:
		await physics_frame
		for inimigo in exp.hordas.get_children():
			if inimigo!=g and inimigo.vida>0 and inimigo.t>.7:
				inimigo.receber_dano(inimigo.VIDA)
		if g.estado==g.PASSOS:
			break
	conferir(g.estado==g.PASSOS and g.vida==g.VIDA/2 and b.is_physics_processing(),"Controles após reforços")
	exp.voltar()
	conferir(b.is_physics_processing() and not exp.vida_chefe.visible,"Limpeza da arena")

func executar() -> void:
	if DisplayServer.get_name()=="headless":
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1280,720)
		for i in 3:
			await process_frame
	cena = preload("res://principal.tscn").instantiate()
	lab = cena.get_node("Bancadas")
	exp = cena.get_node("Expedicao")
	lab.arquivo = OS.get_environment("TEMP").path_join("ik-exp-%d.cfg"%Time.get_ticks_usec())
	root.add_child(cena)
	b = lab.b
	b.set_physics_process(false)
	lab.pets.cores = [0,2]
	lab.pets.humores = [0,1]
	lab.pets.equipe = [0,1]
	lab._atualizar_pets()
	await physics_frame
	if "--mercador" in OS.get_cmdline_user_args():
		await testar_cinematica()
		cena.queue_free()
		await create_timer(.25).timeout
		print("Mercador: ",erros," falhas")
		quit(erros)
		return
	if "--minhoca" in OS.get_cmdline_user_args():
		await exp._carregar()
		b.set_physics_process(false)
		await testar_minhoca()
		cena.queue_free()
		await create_timer(.25).timeout
		print("Minhoca: ",erros," falhas")
		quit(erros)
		return
	if "--goliat" in OS.get_cmdline_user_args():
		await exp._carregar()
		b.set_physics_process(false)
		exp._entrar(10,Vector2.RIGHT)
		await testar_chefe()
		exp.voltar()
		await testar_cinematica()
		cena.queue_free()
		await create_timer(.25).timeout
		print("Goliat: ",erros," falhas")
		quit(erros)
		return
	b.position = Vector2(1408,780)
	for i in 40:
		b.avancar(Vector2.DOWN,1.0/60)
		if i%3==0:
			await physics_frame
	conferir(b.position.y>910 and b.position.y<925,"Chegar atrás da porta fechada")
	await foto("fechada")
	b.position = Vector2(1641,416)
	for marcar in [true,false]:
		lab._abrir()
		lab.lista.get_child(-1).get_child(-1).pressed.emit()
		exp._process(1.0)
		conferir(exp.marcada==marcar and exp.porta.disabled==marcar,"Marcação e cancelamento")
	for caminho in [[1,2,4,5,6,5,7,8,10,11],[1,3,4,5,7,9,10,11]]:
		b.position = Vector2(1641,416)
		lab._abrir()
		conferir(paused and lab.aberta==0,"Mural")
		await foto("mural")
		lab.lista.get_child(-1).get_child(-1).pressed.emit()
		conferir(exp.marcada and not paused,"Marcar")
		exp._process(1.0)
		await physics_frame
		for x in [1320,1496]:
			b.position = Vector2(x,785)
			for passo in 30:
				b.avancar(Vector2.DOWN,1.0/60)
			conferir(b.position.y<897 and not exp.carregando,"Pilar sólido em %d"%x)
		b.position = Vector2(1408,763)
		cena._process(1.0)
		await foto("porta")
		for i in 50:
			b.avancar(Vector2.DOWN,1.0/60)
			await physics_frame
			if i==32:
				await foto("passagem")
			exp._physics_process(1.0/60)
			if exp.carregando:
				break
		conferir(exp.carregando,"Passagem aberta "+str(b.position))
		if not exp.carregando:
			break
		await foto("carga")
		while exp.carregando:
			await process_frame
		b.set_physics_process(false)
		conferir(exp.sala==0 and not lab.painel.treino_disponivel,"Entrada")
		conferir(exp.som.musica.stream==exp.som.TERRARIO,"Música da expedição")
		await testar_giro()
		await testar_larva()
		await testar_minhoca()
		await vencer_hordas()
		await foto("entrada")
		if DisplayServer.get_name()!="headless":
			exp.set_process(false)
			cena.camera.position = exp.to_global(Vector2(1470,990))
			cena.camera.force_update_scroll()
			for i in 3:
				exp.terreno.animar(exp.fundo,0.7*i)
				await foto("vento-"+str(i))
			exp.set_process(true)
			exp._acompanhar(1.0)
		var inicio: Vector2 = cena.camera.position
		caminhar(Vector2(450,570))
		conferir(cena.camera.position.y<inicio.y-270,"Câmera para cima")
		await foto("norte")
		caminhar(Vector2(530,1480))
		conferir(b.elevacao>9 and b.get_node("Animacao").position.y< -9,"Subir na laje")
		await foto("laje")
		conferir(cena.camera.position.y>inicio.y+270,"Câmera para baixo")
		caminhar(Vector2(550,1160))
		conferir(b.elevacao==0,"Descer da laje")
		caminhar(Vector2(1150,1330))
		caminhar(Vector2(1910,1330))
		conferir(cena.camera.position.x>inicio.x+800,"Câmera para a direita")
		await foto("tronco")
		caminhar(Vector2(1150,1330))
		conferir(cena.camera.position.x<inicio.x+460,"Câmera para a esquerda")
		caminhar(Vector2(1910,1330))
		caminhar(Vector2(2600,1090))
		await foto("saida")
		for id in caminho:
			if id not in exp.destinos():
				conferir(false,"Destino inválido %d -> %d"%[exp.sala,id])
				break
			var anterior: int = exp.sala
			var reproducao = exp.som.musica.get_stream_playback() if anterior<10 else null
			if anterior!=0:
				await vencer_hordas()
			for ilha in exp.terreno.ilhas:
				conferir(ilha.material!=null,"Vegetação da sala %d"%anterior)
			await physics_frame
			conferir_pedras()
			if anterior in [1,7] and DisplayServer.get_name()!="headless":
				var visor: Node2D = cena.get_node("MostrarColisoes")
				visor.show()
				exp.set_process(false)
				cena.camera.position = exp.to_global(Vector2(830,760) if anterior==1 else Vector2(2100,790))
				cena.camera.force_update_scroll()
				await foto("pedras-"+str(anterior))
				visor.hide()
				if anterior==1:
					await foto("poco")
					exp.tempo += 1.3
					exp._ambiente()
					await foto("poco-onda")
				exp.set_process(true)
				exp._acompanhar(1.0)
			var estufa := anterior in [1,2,5,6,9]
			conferir(exp.brilhos.sala==anterior and exp.brilhos.quente==estufa,"Iluminação da sala %d"%anterior)
			conferir((exp.fundo.material==exp.terreno.agua)==estufa,"Água da sala %d"%anterior)
			if anterior in [1,2] and DisplayServer.get_name()!="headless":
				var camera: Camera2D = cena.camera
				exp.set_process(false)
				# Registrar a gota ainda no bocal, antes de se soltar.
				exp.terreno.agua.set_shader_parameter("tempo",0.42/1.06)
				for y in [544,1504]:
					camera.position = exp.to_global(Vector2(2236 if exp.fundo.flip_h else 836,y))
					camera.force_update_scroll()
					await foto("agua-%d-%d"%[anterior,y])
				exp.terreno.agua.set_shader_parameter("tempo",(0.42-0.37)/1.28)
				camera.position = exp.to_global(Vector2(836 if exp.fundo.flip_h else 2236,544))
				camera.force_update_scroll()
				await foto("cano-%d"%anterior)
				exp.set_process(true)
				exp._acompanhar(1.0)
			if anterior==4 and exp.to_local(b.position).x<600:
				caminhar(Vector2(610,740))
				caminhar(Vector2(1400,740))
			if anterior==7:
				caminhar(Vector2(620,1300))
				caminhar(Vector2(1440,1300))
			if anterior not in [0,6]:
				caminhar(Vector2(1536,1090))
				await foto("centro-"+str(anterior))
			var dir := Rota.direcao(anterior,id)
			var destino: Vector2 = exp.to_global(exp._portal(dir))
			for i in 520:
				b.avancar(b.position.direction_to(destino),1.0/60)
				exp._physics_process(1.0/60)
				if exp.sala!=anterior:
					break
			conferir(exp.sala==(id if id!=11 else -1),"Chegar a %d, posição %s"%[id,b.position])
			if id==6:
				conferir(exp.som.musica.stream==exp.som.ESPECIAL,"Sob as Raízes na sala especial")
			elif id<10:
				conferir(exp.som.musica.stream==exp.som.TERRARIO,"Pulso da Colônia na sala %d"%id)
				if anterior!=6:
					conferir(reproducao==exp.som.musica.get_stream_playback(),"Música contínua entre salas")
			if id in [1,5,6,10]:
				await foto(str(id))
			if id not in [5,6,11]:
				conferir(anterior not in exp.destinos(),"Mão única")
		await process_frame
		await physics_frame
		conferir(exp.sala==-1 and not exp.marcada and not exp.porta.disabled,"Voltar e fechar")
		conferir(exp.som.musica.stream==exp.som.TRILHA,"Música do laboratório")
		conferir(cena.camera.limit_top==84 and cena.camera.limit_bottom==1025 and b.z_index==0,"Restaurar laboratório")
		for i in 50:
			b.avancar(Vector2.DOWN,1.0/60)
		conferir(b.position.y>910 and b.position.y<925 and lab.painel.treino_disponivel,"Porta bloqueada após retorno")
	cena.queue_free()
	await create_timer(0.25).timeout
	print("Expedição: ",erros," falhas")
	quit(erros)
