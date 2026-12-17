extends Node2D

const Pets := preload("res://mundo/pets.gd")
const VAGAS := 4
const CUPULA := 0
const TOCA := 1
const NINHO := 2
var variantes := Pets.CORES.size()*Pets.HUMORES.size()
# Apoios internos da cúpula, da toca, do ninho e do tronco.
const APOIOS := [
	[Vector2(201,211),Vector2(194,209),Vector2(205,212)],
	[Vector2(341,170),Vector2(337,169),Vector2(344,171)],
	[Vector2(162,145),Vector2(159,144),Vector2(165,145)],
	[Vector2(221,138),Vector2(238,129),Vector2(262,113)]
]
const AREA := Rect2(64,0,345,270)
enum Acao { OBSERVAR, DORMIR, ESPIAR, PASSEAR, BRINCAR }
var arte := Pets.new()
var reserva: Array[int] = []
var ordem: Array[int] = []
var colecao: RefCounted
var renovar := false
var atividades: Array[Dictionary] = []
var grupos := {}
var exibidos: Array = []
var bonecos: Array[Sprite2D] = []
var pes := PackedVector2Array()
var alturas := PackedFloat32Array()
var tempo := 0.0

func _ready() -> void:
	pes.resize(VAGAS)
	alturas.resize(VAGAS)
	multiplayer.connected_to_server.connect(_publicar)
	multiplayer.peer_disconnected.connect(_saiu)
	multiplayer.server_disconnected.connect(_offline)
	for i in VAGAS:
		atividades.append({"acao":Acao.OBSERVAR,"t":0.0,"duracao":0.8+i*0.93,"de":0,"para":0})
		var pet := Sprite2D.new()
		pet.hide()
		pet.modulate = Color("eaf7fff5")
		pet.scale = Vector2.ONE*(0.085 if i<2 else 0.077)
		add_child(pet)
		bonecos.append(pet)
	if get_parent() is Sprite2D:
		_frente_ninho()
		_frente_abrigos()

func _frente_abrigos() -> void:
	# O vidro translúcido cobre o lado esquerdo até o arco da entrada.
	_recorte([Vector2(156,204),Vector2(157,191),Vector2(162,179),Vector2(172,170),
		Vector2(184,166),Vector2(199,167),Vector2(213,175),Vector2(200,176),
		Vector2(190,183),Vector2(185,193),Vector2(184,215)],.38)
	_recorte([Vector2(181,215),Vector2(182,193),Vector2(187,183),Vector2(196,176),
		Vector2(207,174),Vector2(216,177),Vector2(224,185),Vector2(228,204),
		Vector2(225,204),Vector2(221,186),Vector2(214,180),Vector2(206,177),
		Vector2(197,179),Vector2(190,185),Vector2(186,194),Vector2(185,216)],1.)
	_recorte([Vector2(154,204),Vector2(172,209),Vector2(183,215),Vector2(191,214),
		Vector2(196,218),Vector2(212,216),Vector2(222,212),Vector2(231,203),
		Vector2(232,226),Vector2(154,226)],1.)
	# A casca e o musgo escondem as partes que passam do vão da toca.
	_recorte([Vector2(307,120),Vector2(371,120),Vector2(371,175),Vector2(355,173),
		Vector2(354,158),Vector2(349,148),Vector2(342,144),Vector2(336,144),
		Vector2(330,149),Vector2(325,158),Vector2(321,169),Vector2(307,170)],1.)
	_recorte([Vector2(312,168),Vector2(327,169),Vector2(338,175),Vector2(348,174),
		Vector2(361,167),Vector2(365,180),Vector2(312,180)],1.)

func _frente_ninho() -> void:
	# Recoloca o vidro curvo e a beirada de musgo à frente do ocupante.
	var vidro := [Vector2(128,141),Vector2(129,128),Vector2(133,117),Vector2(141,110),
		Vector2(151,106),Vector2(164,106),Vector2(175,111),Vector2(183,120),
		Vector2(173,117),Vector2(163,118),Vector2(155,123),Vector2(150,131),Vector2(148,150)]
	_recorte(vidro,.27)
	_recorte([Vector2(146,150),Vector2(147,133),Vector2(151,124),Vector2(159,119),
		Vector2(169,117),Vector2(179,119),Vector2(187,126),Vector2(190,142),
		Vector2(187,142),Vector2(184,127),Vector2(177,122),Vector2(169,120),
		Vector2(160,122),Vector2(153,127),Vector2(150,134),Vector2(149,150)],.9)
	_recorte([Vector2(124,140),Vector2(134,145),Vector2(147,149),Vector2(155,148),
		Vector2(162,150),Vector2(177,146),Vector2(191,139),Vector2(192,160),Vector2(124,160)],1.)

func _recorte(pontos: Array, opacidade: float) -> void:
	var frente := Polygon2D.new()
	frente.texture = get_parent().texture
	frente.material = get_parent().material
	frente.polygon = PackedVector2Array(pontos)
	frente.uv = frente.polygon
	frente.self_modulate.a = opacidade
	add_child(frente)

func atualizar(pets) -> void:
	colecao = pets
	var novos: Array[int] = []
	# Mantém a preferência da visita mesmo quando o jogador salva ou renomeia.
	if ordem.size()>pets.cores.size():
		ordem.clear()
	var primeira := ordem.is_empty()
	for id in range(ordem.size(),pets.cores.size()):
		ordem.append(id)
	if primeira and ordem.size()>VAGAS:
		ordem.shuffle()
	for id in ordem:
		if id not in pets.equipe:
			# Preserva duplicatas, mesmo se dois pets tiverem a mesma aparência.
			novos.append(pets.cores[id]*Pets.HUMORES.size()+pets.humores[id]+variantes*pets.visual(id))
	if novos!=reserva or grupos.is_empty() and novos.is_empty():
		reserva = novos
		_publicar()

func fim_de_missao() -> void:
	# As missões de treino não descarregam a cena. Em rede só a entrada
	# na cena é comum a todos, pois cada jogador tem uma câmera diferente.
	renovar = reserva.size()>VAGAS and multiplayer.get_peers().is_empty()

func _nova_visita() -> void:
	renovar = false
	var anteriores: Array[int] = []
	for id in ordem:
		if id not in colecao.equipe and anteriores.size()<VAGAS:
			anteriores.append(id)
	for id in anteriores:
		ordem.erase(id)
		ordem.append(id)
	atualizar(colecao)

func _amostra() -> Array:
	return reserva.slice(0,VAGAS)

func _offline() -> void:
	grupos.clear()
	_mostrar(_ordenar(_amostra()))

func _publicar() -> void:
	if not multiplayer.has_multiplayer_peer() or multiplayer.multiplayer_peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:
		_offline()
	elif multiplayer.is_server():
		grupos[1] = _amostra()
		_distribuir()
	else:
		_enviar_reserva.rpc_id(1,_amostra())

@rpc("any_peer","call_remote","reliable")
func _enviar_reserva(lista: Array) -> void:
	if not multiplayer.is_server() or lista.size()>VAGAS:
		return
	var dono := multiplayer.get_remote_sender_id()
	if dono not in grupos and grupos.size()>=4:
		return
	for tipo in lista:
		if typeof(tipo)!=TYPE_INT or tipo<0 or not Pets.Acessorios.valido(tipo/variantes):
			return
	grupos[1] = _amostra()
	grupos[dono] = lista
	_distribuir()

func _saiu(id: int) -> void:
	if grupos.erase(id) and multiplayer.is_server():
		_distribuir()

func _distribuir() -> void:
	# Uma escolha por jogador a cada rodada, até preencher as vagas disponíveis.
	var lista := []
	for i in VAGAS:
		for grupo in grupos.values():
			if i<grupo.size() and lista.size()<VAGAS:
				lista.append(grupo[i])
	var lugares := _ordenar(lista)
	_mostrar(lugares)
	if multiplayer.get_peers().size()>0:
		_mostrar.rpc(lugares)

func _ordenar(lista: Array) -> Array:
	# Conserva o lugar de quem continua em exibição, inclusive com cores repetidas.
	var restantes := lista.duplicate()
	var lugares := []
	for i in lista.size():
		if i<exibidos.size() and exibidos[i] in restantes:
			lugares.append(exibidos[i])
			restantes.erase(exibidos[i])
		else:
			lugares.append(-1)
	for i in lugares.size():
		if lugares[i]==-1:
			lugares[i] = restantes.pop_front()
	return lugares

@rpc("authority","call_remote","reliable")
func _mostrar(lugares: Array) -> void:
	for i in VAGAS:
		var pet := bonecos[i]
		pet.visible = i<lugares.size()
		if not pet.visible or (i<exibidos.size() and exibidos[i]==lugares[i]):
			continue
		var tipo: int = lugares[i]
		pet.modulate = [Color("d4e7f4ed"),Color("c5bed1ed"),Color("eaf7fff5"),Color("eaf7fff5")][i]
		arte.pintar(pet,(tipo%variantes)/Pets.HUMORES.size(),tipo%Pets.HUMORES.size())
		Pets.Acessorios.aplicar(pet,tipo/variantes,tipo%Pets.HUMORES.size())
	exibidos = lugares
	_animar()

func _process(delta: float) -> void:
	tempo += delta
	if renovar and multiplayer.get_peers().is_empty():
		var tela := get_global_transform_with_canvas()*AREA
		if not tela.intersects(get_viewport_rect()):
			_nova_visita()
	if not exibidos.is_empty():
		_animar(delta)

func _proxima(a: Dictionary) -> void:
	a.de = a.para
	a.t = 0.0
	var opcoes := [Acao.OBSERVAR,Acao.ESPIAR,Acao.PASSEAR,Acao.BRINCAR,Acao.DORMIR]
	# Um cochilo por vez. Depois de brincar ou se deslocar, fazer uma pausa.
	if atividades.any(func(outro): return outro.acao==Acao.DORMIR):
		opcoes.erase(Acao.DORMIR)
	if a.acao in [Acao.PASSEAR,Acao.BRINCAR]:
		opcoes.erase(Acao.PASSEAR)
		opcoes.erase(Acao.BRINCAR)
	opcoes.erase(a.acao)
	a.acao = opcoes.pick_random()
	match a.acao:
		Acao.DORMIR:
			a.duracao = randf_range(4.8,8.5)
		Acao.PASSEAR:
			a.para = 1 if a.de!=1 else [0,2].pick_random()
			a.duracao = randf_range(1.25,1.8)
		Acao.BRINCAR:
			a.duracao = 1.4
		Acao.ESPIAR:
			a.duracao = randf_range(2.1,3.3)
		_:
			a.duracao = randf_range(3.4,5.8)

func _animar(delta := 0.0) -> void:
	var ambiente := get_node_or_null("../Ambiente")
	var luz: Vector2 = ambiente._voo(0) if ambiente else Vector2(247,138)
	for i in exibidos.size():
		var pet := bonecos[i]
		var a := atividades[i]
		a.t += delta
		if a.t>=a.duracao:
			_proxima(a)
		var u: float = a.t/a.duracao
		var t := tempo+i*1.43
		var peso := smoothstep(0,0.18,u)*(1.0-smoothstep(0.8,1.0,u))
		var pe: Vector2 = APOIOS[i][a.de].lerp(APOIOS[i][a.para],smoothstep(0,1,u))
		var altura := 0.0
		var esticar := 1.0+0.018*sin(3*t)
		var giro := 0.0
		var piscar := 1.0-smoothstep(0.025,0.13,absf(fposmod(t,4.2)-1.78))
		var olhar := Vector2(10*sin(t*1.6),3*cos(t))
		match a.acao:
			Acao.DORMIR:
				piscar = maxf(piscar,smoothstep(0.0,0.45,peso))
				esticar -= peso*(0.19+0.025*sin(t*2.2))
				giro = 0.1*peso
			Acao.ESPIAR:
				var alvo: Vector2 = [Vector2(249,209),Vector2(317,188),Vector2(177,156),luz][i]
				olhar = olhar.lerp((alvo-pe+Vector2(0,18)).normalized()*14,peso)
				giro = clampf((alvo.x-pe.x)*0.014,-0.22,0.22)*peso
				esticar -= peso*(0.09+0.06*cos(2*TAU*u))
			Acao.PASSEAR:
				var lado := signf(APOIOS[i][a.para].x-APOIOS[i][a.de].x)
				giro = lado*peso*(0.08+0.08*sin(3*TAU*u))
				esticar += 0.07*peso*sin(3*TAU*u)
				olhar.x = lado*12*peso
			Acao.BRINCAR:
				var f := clampf((u-0.25)/0.52,0,1)
				altura = 4*f*(1-f)*(18 if i==3 else 10)
				esticar += altura*0.006-0.15*(1-smoothstep(0,0.15,minf(absf(u-0.22),absf(u-0.8))))
				olhar = olhar.lerp(pe.direction_to(luz)*15,peso)
				giro = olhar.x*0.009*peso
		var escala := .076
		if i in [CUPULA,TOCA,NINHO]:
			escala = [.073,.059,.064][i]
			if int(pet.get_meta("visual",0))&8:
				escala *= .86
			altura *= .15 if i==TOCA else .18
			giro *= .45
		pet.scale = Vector2(1.0/sqrt(esticar),esticar)*escala
		pet.rotation = giro
		pet.position = pe-Vector2(0,206*pet.scale.y).rotated(giro)-Vector2(0,altura)
		pes[i] = pe
		alturas[i] = altura
		pet.material.set_shader_parameter("piscar",piscar)
		pet.material.set_shader_parameter("olhar",olhar)
		pet.material.set_shader_parameter("sorriso",8*sin(t*3))
	queue_redraw()
func _draw() -> void:
	for i in exibidos.size():
		var altura := alturas[i]
		draw_set_transform(pes[i],0,Vector2(1,0.26))
		var raio := 12. if i in [NINHO,TOCA] else 16.
		draw_circle(Vector2.ZERO,raio-altura*0.27,Color(0.11,0.04,0.17,0.55-altura*0.017),true,-1,true)
	draw_set_transform(Vector2.ZERO)
