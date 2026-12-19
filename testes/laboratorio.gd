extends SceneTree
## Na pasta do projeto, depois de importar os recursos, execute
## godot --headless --script res://testes/laboratorio.gd

const ORIGEM := Vector2(1412, 555)
const DELTA := 1.0 / 60.0
# Entrada, nome em tela, espelhamento horizontal e vista da animação.
const DIRECOES := [
	[Vector2.RIGHT, "Leste", false, "lateral"],
	[Vector2(1, 1), "Sudeste", false, "diagonal"],
	[Vector2.DOWN, "Sul", false, "frente"],
	[Vector2(-1, 1), "Sudoeste", true, "diagonal"],
	[Vector2.LEFT, "Oeste", true, "lateral"],
	[Vector2(-1, -1), "Noroeste", true, "costas_diagonal"],
	[Vector2.UP, "Norte", false, "costas"],
	[Vector2(1, -1), "Nordeste", false, "costas_diagonal"],
]

var besouro
var falhas := 0


func _initialize() -> void:
	_executar.call_deferred()


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		push_error(mensagem)


func _simular(entrada: Vector2, passos: int) -> void:
	for i in range(passos):
		besouro.avancar(entrada, DELTA)


func _executar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	root.add_child(cena)
	besouro = cena.get_node("Besouro")
	besouro.set_physics_process(false)  # O teste controla os passos e a entrada.
	await physics_frame
	var sprite: AnimatedSprite2D = besouro.get_node("Animacao")
	_verificar(besouro.position == ORIGEM, "Posição inicial incorreta")
	_verificar(besouro.nome_direcao() == "Sudeste", "Direção inicial incorreta")

	for caso in DIRECOES:
		besouro.reiniciar()
		_simular(caso[0], 12)
		var nome: String = caso[1]
		_verificar(besouro.nome_direcao() == nome, "Direção incorreta em " + nome)
		_verificar(sprite.flip_h == caso[2], "Espelhamento incorreto em " + nome)
		_verificar(sprite.animation == "corrida_" + caso[3], "Vista incorreta em " + nome)
		# Em 0,2 s a 367,5 px/s, o percurso deve ser de 73,5 px até nas diagonais.
		var destino: Vector2 = ORIGEM + caso[0].normalized() * 73.5
		_verificar(besouro.position.distance_to(destino) < 0.01, "Deslocamento em " + nome)

	besouro.reiniciar()
	_simular(Vector2.RIGHT, 12)
	_verificar(besouro.estado() == "Corrida" and besouro.quadro_atual() == 5, "Passada normal")
	_simular(Vector2.ZERO, 1)
	_verificar(besouro.estado() == "Ajustando apoio", "Faltou fechar a passada lateral")
	_simular(Vector2.ZERO, 15)
	_verificar(sprite.animation == "repouso_lateral" and sprite.frame == 2 and besouro.estado() == "Repouso", "Retorno ao repouso")

	# Soltar o movimento em cada uma das 16 poses, inclusive no ar.
	for pose in 16:
		besouro.reiniciar()
		for passo in (pose * 3 + 1):
			besouro.avancar(Vector2.RIGHT, DELTA)
		_verificar(sprite.frame == pose, "Fase da corrida %d" % pose)
		var antes: Vector2 = besouro.position
		var anterior := pose
		for passo in 8:
			besouro.avancar(Vector2.ZERO, DELTA)
			_verificar(posmod(sprite.frame - anterior, 16) <= 1, "Passada invertida na parada")
			anterior = sprite.frame
		_verificar(sprite.frame % 8 in [0,1,6,7], "Parada no ar")
		_verificar(antes == besouro.position, "Parada alterou posição")
		besouro.avancar(Vector2.ZERO, DELTA)
		_verificar(sprite.animation == "repouso_lateral", "Transição ao repouso")

	besouro.reiniciar()
	_simular(Vector2.ZERO, 380)
	_verificar(sprite.animation == "chifre_diagonal", "Gesto do chifre")
	_simular(Vector2.RIGHT, 1)
	_verificar(sprite.animation == "corrida_lateral" and sprite.rotation == 0, "Interromper gesto")
	besouro.reiniciar()
	_simular(Vector2.ZERO, 96)
	_verificar(sprite.animation == "repouso_diagonal" and sprite.frame == 25, "Descanso de olhos fechados")
	_simular(Vector2.ZERO, 300)
	_verificar(sprite.animation == "chifre_diagonal" and sprite.frame == 10, "Contato com o chifre")
	_simular(Vector2.ZERO, 54)
	_verificar(sprite.animation == "repouso_diagonal" and sprite.frame == 1, "Fim do gesto")
	besouro.reiniciar()
	besouro.ritmo = 1.5
	_simular(Vector2.RIGHT, 12)
	_verificar(besouro.quadro_atual() == 7, "O ritmo deve acelerar a animação")
	_verificar(besouro.position == ORIGEM + Vector2(73.5, 0), "O ritmo alterou a velocidade")

	besouro.ritmo = 1.0
	besouro.reiniciar()
	_verificar(besouro.position == ORIGEM and besouro.velocity.is_zero_approx(), "Reinício")
	_verificar(sprite.animation == "repouso_diagonal" and sprite.frame == 0, "Pose inicial")
	# A porta começa em Y = 934 e os pés têm raio de 16 px.
	_simular(Vector2.DOWN, 110)
	_verificar(besouro.position.y > 914.5 and besouro.position.y <= 918.0, "Colisão ao sul")
	_verificar(besouro.estado() == "Repouso", "Ainda caminha contra o obstáculo")

	for lado in [-1, 1]:
		besouro.reiniciar()
		_simular(Vector2(lado, 0), 500)
		cena._process(1.0)
		var metade: float = cena.get_viewport_rect().size.x / (2.0 * cena.camera.zoom.x)
		var borda: float = metade if lado < 0 else 2823.0 - metade
		_verificar(abs(cena.camera.position.x - borda) < 1, "Limite da câmera")
		_verificar(abs(besouro.position.x - (114.5 if lado < 0 else 2709.1)) < 4, "Limite lateral")
		cena._reiniciar()
		_verificar(cena.camera.position.x == ORIGEM.x, "Recentrar câmera")
	# Coordenadas da arte, independentes dos polígonos da cena.
	var mapa: Sprite2D = cena.get_node("Laboratorio/Mapa")
	var cientista := mapa.get_node("Cientista") as Node2D
	# Aproximação lateral junto à janela, atrás da cientista.
	besouro.reiniciar()
	besouro.position = mapa.to_global(Vector2(1805, 151))
	_simular(Vector2.RIGHT, 10)
	cena._atualizar_profundidade()
	_verificar(mapa.to_local(besouro.position).x > 1850, "Passagem atrás da cientista")
	_verificar(mapa.z_index + cientista.z_index > besouro.z_index, "Cientista na frente do besouro")
	_simular(Vector2.DOWN, 25)
	_verificar(mapa.to_local(besouro.position).y < 205, "Colisão traseira da cientista")
	besouro.position = mapa.to_global(Vector2(1874, 270))
	_simular(Vector2.UP, 20)
	cena._atualizar_profundidade()
	_verificar(mapa.z_index + cientista.z_index < besouro.z_index, "Besouro na frente da cientista")
	for caso in [
		[495, 526, "Base das cápsulas"],
		[540, 521, "Base da cápsula"],
		[446, 532, "Cápsula esquerda"],
		[1445, 513, "Lampião sul"],
		[1650, 520, "Carrinho"],
		[832, 531, "Mesa de amostras"],
		[1230, 524, "Caixas de carga"],
		[190, 312, "Pedras do terrário"],
		[300, 447, "Fenda oeste"],
		[1880, 503, "Fenda leste"],
		[2020, 517, "Expositor"],
		[101, 430, "Cogumelos a oeste"],
		[1640, 147, "Painel leste"],
		[120, 302, "Lampião oeste"],
		[1260, 210, "Mural"],
		[1877, 218, "Cientista"],
		[463, 207, "Veterinária"],
		[577, 140, "Pet shop"],
		[245, 254, "Terrário ampliado"],
		[365, 203, "Lateral do terrário"],
		[727, 147, "Incubadora 1"],
		[814, 147, "Incubadora 2"],
		[948, 147, "Incubadora 3"],
		[1035, 147, "Incubadora 4"],
		[2054, 205, "Microscópio"],
	]:
		besouro.reiniciar()
		besouro.position = mapa.to_global(Vector2(caso[0], 362))
		var sentido := 1 if caso[1] > 362 else -1
		_simular(Vector2(0, sentido), 100)
		var borda_y := mapa.to_global(Vector2(0, caso[1])).y
		var distancia: float = (borda_y - besouro.position.y) * sentido
		_verificar(distancia >= 12 and distancia <= 28, "%s: distância %.1f" % [caso[2], distancia])
	for lado in [-1, 1]:
		besouro.reiniciar()
		besouro.position = mapa.to_global(Vector2(370 if lado < 0 else 605, 565))
		_simular(Vector2(-lado, 0), 50)
		var borda_x := mapa.to_global(Vector2(411 if lado < 0 else 558, 565)).x
		var folga: float = (besouro.position.x - borda_x) * lado
		_verificar(folga >= 26 and folga <= 38, "Lateral das cápsulas: %.1f" % folga)
	# O nicho ao lado do terrário está livre até o rodapé.
	besouro.reiniciar()
	besouro.position = mapa.to_global(Vector2(480, 142))
	var inicio_nicho: Vector2 = besouro.position
	besouro.avancar(Vector2.LEFT, 73.0 / besouro.velocidade)
	_verificar(besouro.position.distance_to(inicio_nicho + Vector2.LEFT * 73) < 0.1, "Passagem ao lado do terrário")
	# Travessias atrás dos objetos, em coordenadas da textura original.
	for rota in [
		
		
		[1370, 1520, 470, "LuzSul"],
		[430, 590, 484, "MelhoriasBase"],
		[1550, 1710, 480, "Carrinho"],
		[715, 925, 500, "Amostras"],
		
		[1140, 1360, 502, "Carga"],
	]:
		var frente: Polygon2D = mapa.get_parent().get_node("Frente" + rota[3])
		frente.atualizar_profundidade(mapa.to_global(Vector2((rota[0] + rota[1]) / 2.0, rota[2])))
		_verificar(frente.visible, "Profundidade " + rota[3])
		for lado in [-1, 1]:
			besouro.reiniciar()
			besouro.position = mapa.to_global(Vector2(rota[0] if lado > 0 else rota[1], rota[2]))
			var inicio: Vector2 = besouro.position
			var passos := floori((rota[1] - rota[0]) * mapa.scale.x / (besouro.velocidade * DELTA))
			_simular(Vector2(lado, 0), passos)
			_verificar(abs(besouro.position.distance_to(inicio) - passos * besouro.velocidade * DELTA) < 0.1, "Passagem " + rota[3])
	# O chão entre os tubos precisa deixar o sprite de trás visível.
	for ponto in [
		[1656, 470, false], [1655, 485, false], [1656, 451, true],
		[495, 468, false], [495, 458, true], [446, 502, false], [435, 495, true],
	]:
		var pixel := mapa.to_global(Vector2(ponto[0], ponto[1]))
		var coberto := false
		for parte in mapa.get_parent().get_children():
			if parte is Polygon2D:
				_verificar(not Geometry2D.triangulate_polygon(parte.polygon).is_empty(), parte.name)
				if Geometry2D.is_point_in_polygon(parte.to_local(pixel), parte.polygon):
					coberto = true
		_verificar(coberto == ponto[2], "Recorte de tubo em %s" % pixel)
	# Aproximação por trás até a borda superior das pedras.
	for pedra in [Vector2(188, 287)]:
		besouro.reiniciar()
		besouro.position = mapa.to_global(pedra - Vector2(0, 14))
		_simular(Vector2.DOWN, 30)
		var desvio: float = besouro.position.y - mapa.to_global(pedra).y
		_verificar(abs(desvio) < 13 and besouro.velocity.is_zero_approx(), "Contato com pedra %s: %.1f" % [pedra, desvio])
	# Amostra cada base por colunas sem usar o algoritmo de profundidade do jogo.
	var colunas := 0
	for parte in cena.recortes:
		_verificar(parte.is_in_group("recortes") and parte.base != null, "Base de " + parte.name)
		var forma: CollisionPolygon2D = parte.base
		var pontos := forma.polygon
		var caixa := Rect2(pontos[0], Vector2.ZERO)
		for v in pontos:
			caixa = caixa.expand(v)
		for x in range(ceili(caixa.position.x), floori(caixa.end.x), 3):
			var topo := INF
			var pe := -INF
			for y in range(floori(caixa.position.y), ceili(caixa.end.y)):
				if Geometry2D.is_point_in_polygon(Vector2(x, y), pontos):
					topo = minf(topo, y)
					pe = maxf(pe, y)
			if topo == INF:
				continue
			colunas += 1
			parte.atualizar_profundidade(forma.to_global(Vector2(x, topo - 16)))
			_verificar(parte.visible and parte.self_modulate.a < 1.0, "Atrás de " + parte.name)
			parte.atualizar_profundidade(forma.to_global(Vector2(x, pe + 16)))
			_verificar(not parte.visible, "À frente de " + parte.name)
	print("Profundidade: %d recortes, %d colunas." % [cena.recortes.size(), colunas])
	# O caminho entre o terrário e as incubadoras deve estar livre nos dois sentidos.
	for sentido in [-1, 1]:
		besouro.reiniciar()
		besouro.position = mapa.to_global(Vector2(525, 160 if sentido > 0 else 370))
		var inicio_livre: Vector2 = besouro.position
		var percurso: float = 273.0 / besouro.velocidade
		var completos := floori(percurso / DELTA)
		_simular(Vector2(0, sentido), completos)
		besouro.avancar(Vector2(0, sentido), percurso - completos * DELTA)
		_verificar(abs(besouro.position.distance_to(inicio_livre) - 273.0) < 0.1, "Passagem entre terrário e incubadoras")
	# Uma passada longa não pode pular o lampião.
	for caso in [[1445, 375, 513]]:
		besouro.reiniciar()
		besouro.position = mapa.to_global(Vector2(caso[0], caso[1]))
		besouro.avancar(Vector2.DOWN, 1.0)
		var limite := mapa.to_global(Vector2(caso[0], caso[2])).y
		_verificar(abs(limite - besouro.position.y - 16) < 3, "Varredura até a base %s" % caso[0])
	besouro.position = mapa.to_global(Vector2(1200, 585))
	cena._atualizar_profundidade()
	_verificar(not cena.get_node("Laboratorio/FrenteCarga").visible, "Frente inclinada das caixas")
	cena.get_node("MostrarColisoes").visible = true
	await process_frame
	await process_frame
	print("Teste do laboratório concluído com %d falha(s)." % falhas)
	cena.queue_free()
	await create_timer(0.25).timeout
	quit(0 if falhas == 0 else 1)



