extends Node2D

const Tatu := preload("res://mundo/tatuzinho.gd")
const Larva := preload("res://mundo/larva.gd")
const Minhoca := preload("res://mundo/minhoca.gd")
const Goliat := preload("res://mundo/goliat.gd")
var chefe: Goliat
var total := 0
var atual := 0
var espera := 0.
var pendentes := []
var tamanho_anterior := 0
var concluidas := []
var ativa := false
var grade: AStarGrid2D
const DISTANCIA_VAGAS := 146.0
var ocupacao := {}
var quadro_ocupacao := -1
@onready var exp := get_parent()

func limpar() -> void:
	grade = null
	ocupacao.clear()
	quadro_ocupacao = -1
	if chefe:
		chefe.liberar_jogadores()
	chefe = null
	exp.camera.offset = Vector2.ZERO
	for seiva in exp.gotas_seiva.get_children():
		exp.gotas_seiva.remove_child(seiva)
		seiva.queue_free()
	for gota in exp.projeteis.get_children():
		exp.projeteis.remove_child(gota)
		gota.queue_free()
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	ativa = false
	pendentes.clear()
	tamanho_anterior = 0

func iniciar(id: int) -> void:
	limpar()
	if id in concluidas or id==exp.Rota.ESPECIAL:
		return
	ativa = true
	if id==exp.Rota.CHEFE:
		chefe = Goliat.new()
		chefe.derrotado.connect(_premio_goliat,CONNECT_ONE_SHOT)
		chefe.exp = exp
		chefe.position = exp.Clareira.CENTRO
		add_child(chefe)
		return
	total = randi_range(1,3)
	atual = 0
	espera = .65

func _celula_vaga(ponto: Vector2) -> Vector2i:
	return Vector2i((ponto / DISTANCIA_VAGAS).floor())

func _registrar_vaga(ponto: Vector2) -> void:
	var celula := _celula_vaga(ponto)
	if not ocupacao.has(celula):
		ocupacao[celula] = []
	ocupacao[celula].append(ponto)

func _atualizar_ocupacao() -> void:
	var quadro := Engine.get_physics_frames()
	if quadro_ocupacao == quadro:
		return
	quadro_ocupacao = quadro
	ocupacao.clear()
	for inimigo in get_children():
		if inimigo != chefe:
			_registrar_vaga(inimigo.position)

func _vaga_ocupada(ponto: Vector2) -> bool:
	var centro := _celula_vaga(ponto)
	for y in range(-1,2):
		for x in range(-1,2):
			for outro: Vector2 in ocupacao.get(centro+Vector2i(x,y),[]):
				if outro.distance_squared_to(ponto) < DISTANCIA_VAGAS*DISTANCIA_VAGAS:
					return true
	return false

func vaga() -> Vector2:
	var mundo := get_world_2d().direct_space_state
	var origem: Vector2 = exp.lider().global_position
	var teste := PhysicsShapeQueryParameters2D.new()
	var disco := CircleShape2D.new()
	disco.radius = 39
	teste.shape = disco
	teste.collision_mask = 1
	var angulo := randf()*TAU
	# A grade é atualizada uma vez por quadro. Cada candidato consulta só as
	# nove células próximas, inclusive quando há muitos inimigos.
	_atualizar_ocupacao()
	for i in 64:
		var p: Vector2 = origem+Vector2.from_angle(angulo+i*2.4)*[385.,310.,445.,225.][i%4]
		var local := to_local(p)
		if not Geometry2D.is_point_in_polygon(local,exp.terreno.borda.polygon) or exp.terreno.altura(local)>0:
			continue
		if _vaga_ocupada(local):
			continue
		teste.transform = Transform2D(0.,p)
		if not mundo.intersect_shape(teste,1).is_empty():
			continue
		if mundo.intersect_ray(PhysicsRayQueryParameters2D.create(origem,p,1)).is_empty():
			return local
	return Vector2.INF

# A malha compartilhada mantém margem para o raio do tatu.
const CELULA := 32

func _mapear() -> void:
	grade = AStarGrid2D.new()
	grade.region = Rect2i(0,0,96,64)
	grade.cell_size = Vector2.ONE*CELULA
	grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grade.update()
	var limites := Geometry2D.offset_polygon(exp.terreno.borda.polygon,-32.)
	var barreiras := []
	for forma in exp.terreno.get_children():
		if forma is CollisionPolygon2D and forma!=exp.terreno.borda:
			barreiras.append_array(Geometry2D.offset_polygon(forma.polygon,33.))
	for y in grade.region.size.y:
		for x in grade.region.size.x:
			var ponto := Vector2(x,y)*CELULA
			if not Geometry2D.is_point_in_polygon(ponto,limites[0]):
				grade.set_point_solid(Vector2i(x,y))
				continue
			for poligono in barreiras:
				if Geometry2D.is_point_in_polygon(ponto,poligono):
					grade.set_point_solid(Vector2i(x,y))
					break

func _proxima_celula(p: Vector2) -> Vector2i:
	var centro := Vector2i((p/CELULA).round())
	var melhor := centro
	var distancia := INF
	for y in range(-2,3):
		for x in range(-2,3):
			var id := centro+Vector2i(x,y)
			if not grade.is_in_boundsv(id) or grade.is_point_solid(id):
				continue
			var d := p.distance_squared_to(Vector2(id)*CELULA)
			if d<distancia:
				melhor = id
				distancia = d
	return melhor

func perseguir(inimigo: CharacterBody2D, velocidade: float, delta: float) -> void:
	var destino := to_local(inimigo.jogador.global_position)
	var vetor := destino-inimigo.position
	if inimigo.test_move(inimigo.global_transform,vetor):
		if grade==null:
			_mapear()
		inimigo.recalculo -= delta
		if inimigo.recalculo<=0 or inimigo.position.distance_to(inimigo.desvio)<5:
			inimigo.recalculo = .32
			var rota := grade.get_point_path(_proxima_celula(inimigo.position),_proxima_celula(destino))
			inimigo.desvio = destino
			for i in range(mini(6,rota.size()-1),-1,-1):
				if not inimigo.test_move(inimigo.global_transform,rota[i]-inimigo.position):
					inimigo.desvio = rota[i]
					break
		vetor = inimigo.desvio-inimigo.position
	else:
		inimigo.recalculo = 0.
	inimigo.velocity = vetor.normalized()*velocidade
	inimigo.move_and_slide()

func reforcos() -> void:
	total = 2
	atual = 0
	pendentes.clear()
	espera = .45

func _formar_horda() -> void:
	var tamanho := 3+atual if chefe else randi_range(3,5)
	if tamanho==tamanho_anterior:
		tamanho = 3 if tamanho==5 else tamanho+1
	tamanho_anterior = tamanho
	# Alternar a dupla inicial e variar os reforços, mantendo as duas espécies.
	pendentes = [Tatu,Larva] if atual%2 else [Larva,Tatu]
	var tatus := randi_range(1,tamanho-1)
	for i in range(1,tamanho-1):
		pendentes.append(Tatu if i<tatus else Larva)
	if not chefe and (atual==1 or randf()<.5):
		pendentes[2] = Minhoca

func _physics_process(delta: float) -> void:
	if not ativa:
		return
	if exp.jogo.get_node("Cooperativo").aguardando():
		return
	# Atualiza as posições em tempo linear junto da simulação.
	_atualizar_ocupacao()
	if chefe and chefe.estado!=Goliat.AUSENTE:
		if chefe.vida==0 and chefe.t>=1.7:
			concluidas.append(exp.sala)
			ativa = false
		return
	espera -= delta
	if espera>0:
		return
	if pendentes.is_empty():
		# A animação final continua no chão sem segurar a próxima horda ou a saída.
		if get_children().any(func(inimigo): return inimigo!=chefe and (inimigo.vida>0 or inimigo.t<.55)):
			return
		if atual==total:
			if chefe:
				for gota in exp.projeteis.get_children():
					exp.projeteis.remove_child(gota)
					gota.queue_free()
				chefe.chegar()
				return
			concluidas.append(exp.sala)
			ativa = false
			return
		atual += 1
		_formar_horda()
		if atual>1:
			espera = 1.1
			return
	var pos := vaga()
	if pos.is_finite():
		var inimigo = pendentes.pop_front().new()
		inimigo.terreno = exp.terreno
		inimigo.position = pos
		inimigo.derrotado.connect(_sortear_seiva.bind(inimigo),CONNECT_ONE_SHOT)
		add_child(inimigo)
		_registrar_vaga(pos)
		inimigo.jogador = exp.jogador_mais_proximo(inimigo.global_position)
	espera = .48

static func quantidade_seiva(sorteio: int) -> int:
	# Em cada 100 mortes, 24 rendem uma gota, 12 rendem duas e 4 rendem três.
	if sorteio>40:
		return 0
	return 1 if sorteio<=24 else (2 if sorteio<=36 else 3)

func _sortear_seiva(inimigo: Node2D) -> void:
	espalhar(inimigo.global_position,exp.b,quantidade_seiva(randi_range(1,100)))

func _premio_goliat(origem: Vector2) -> void:
	var quantidade := randi_range(20,30)
	espalhar(origem,exp.b,quantidade,true)

func espalhar(origem: Vector2, placa, quantidade: int, do_chefe := false) -> void:
	var angulo := randf()*TAU
	for i in quantidade:
		var gota := preload("res://mundo/gota_seiva.gd").new()
		gota.dono = placa if placa is Besouro else exp.b
		gota.equipe = exp.equipe
		gota.terreno = exp.terreno
		gota.recolhida.connect(_coletar_seiva)
		if do_chefe:
			gota.altura = 68.
			gota.subida = randf_range(245.,418.)
			var direcao := angulo+TAU*(i+randf_range(-.22,.22))/quantidade
			gota.velocity = Vector2.from_angle(direcao)*randf_range(205.,365.)
		else:
			gota.velocity = Vector2.from_angle(angulo+TAU*i/quantidade)*randf_range(96.,154.)
		gota.position = exp.gotas_seiva.to_local(origem)
		exp.gotas_seiva.add_child(gota)

func _coletar_seiva(jogador: Besouro) -> void:
	exp.jogo.get_node("Cooperativo").creditar_seiva(jogador)
