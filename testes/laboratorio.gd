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
	[Vector2(-1, -1), "Noroeste", false, "costas"],
	[Vector2.UP, "Norte", false, "costas"],
	[Vector2(1, -1), "Nordeste", true, "costas"],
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
		_verificar(sprite.animation == "caminhada_" + caso[3], "Vista incorreta em " + nome)
		# Em 0,2 s a 210 px/s, o percurso deve ser de 42 px até nas diagonais.
		var destino: Vector2 = ORIGEM + caso[0].normalized() * 42.0
		_verificar(besouro.position.distance_to(destino) < 0.01, "Deslocamento em " + nome)

	besouro.reiniciar()
	_simular(Vector2.RIGHT, 12)
	_verificar(besouro.estado() == "Caminhada" and besouro.quadro_atual() == 2, "Passada normal")
	_simular(Vector2.ZERO, 1)
	_verificar(besouro.estado() == "Ajustando apoio", "Faltou fechar a passada lateral")
	_simular(Vector2.ZERO, 15)
	_verificar(sprite.animation == "repouso_lateral" and sprite.frame == 0 and besouro.estado() == "Repouso", "Retorno ao repouso")

	besouro.reiniciar()
	_simular(Vector2.ZERO, 380)
	_verificar(sprite.animation == "chifre_diagonal", "Gesto do chifre")
	_simular(Vector2.RIGHT, 1)
	_verificar(sprite.animation == "caminhada_lateral" and sprite.rotation == 0, "Interromper gesto")
	besouro.reiniciar()
	_simular(Vector2.ZERO, 96)
	_verificar(sprite.animation == "repouso_diagonal" and sprite.frame == 1, "Descanso de olhos fechados")
	_simular(Vector2.ZERO, 300)
	_verificar(sprite.animation == "chifre_diagonal" and sprite.frame == 3, "Contato com o chifre")
	_simular(Vector2.ZERO, 54)
	_verificar(sprite.animation == "repouso_diagonal" and sprite.frame == 0, "Fim do gesto")
	besouro.reiniciar()
	besouro.ritmo = 1.5
	_simular(Vector2.RIGHT, 12)
	_verificar(besouro.quadro_atual() == 3, "O ritmo deve acelerar a animação")
	_verificar(besouro.position == ORIGEM + Vector2(42, 0), "O ritmo alterou a velocidade")

	besouro.ritmo = 1.0
	besouro.reiniciar()
	_verificar(besouro.position == ORIGEM and besouro.velocity.is_zero_approx(), "Reinício")
	_verificar(sprite.animation == "repouso_diagonal" and sprite.frame == 0, "Pose inicial")
	# O obstáculo ao sul começa em Y = 864 e os pés têm raio de 16 px.
	_simular(Vector2.DOWN, 110)
	_verificar(besouro.position.y > 844.5 and besouro.position.y <= 848.0, "Colisão ao sul")
	_verificar(besouro.estado() == "Repouso", "Ainda caminha contra o obstáculo")

	for lado in [-1, 1]:
		besouro.reiniciar()
		_simular(Vector2(lado, 0), 500)
		cena._process(1.0)
		var borda := 836.0 if lado < 0 else 1987.0
		_verificar(abs(cena.camera.position.x - borda) < 1, "Limite da câmera")
		_verificar(abs(besouro.position.x - (114.5 if lado < 0 else 2709.1)) < 4, "Limite lateral")
		cena._reiniciar()
		_verificar(cena.camera.position.x == ORIGEM.x, "Recentrar câmera")
	# Coordenadas da arte, independentes dos polígonos da cena.
	var mapa: Sprite2D = cena.get_node("Laboratorio/Mapa")
	for caso in [
		[495, 526, "Base das cápsulas"],
		[540, 521, "Base da cápsula"],
		[446, 532, "Cápsula esquerda"],
		[1445, 513, "Lampião sul"],
		[1650, 520, "Carrinho"],
		[832, 531, "Mesa de amostras"],
		[1230, 524, "Caixas de carga"],
		[655, 448, "Pedras ao sul"],
		[300, 447, "Fenda oeste"],
		[1880, 503, "Fenda leste"],
		[2020, 517, "Expositor"],
		[101, 430, "Cogumelos a oeste"],
		[465, 317, "Caixas empilhadas"],
		[1640, 247, "Lampião leste"],
		[120, 306, "Lampião oeste"],
		[1260, 194, "Vitrine"],
		[1425, 250, "Pedras ao norte"],
		[245, 289, "Poço"],
		[2054, 290, "Cogumelos a leste"],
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
	# Travessias atrás dos objetos, em coordenadas da textura original.
	for rota in [
		[1550, 1730, 175, "LuzLeste"],
		[790, 868, 144, "LuzNorte"],
		[1370, 1520, 470, "LuzSul"],
		[430, 590, 484, "MelhoriasBase"],
		[1550, 1710, 480, "Carrinho"],
		[715, 925, 500, "Amostras"],
		[1125, 1430, 141, "Vitrine"],
		[1140, 1360, 502, "Carga"],
	]:
		var frente: Polygon2D = mapa.get_parent().get_node("Frente" + rota[3])
		_verificar(frente.global_position.y > mapa.to_global(Vector2(0, rota[2])).y, "Profundidade " + rota[3])
		for lado in [-1, 1]:
			besouro.reiniciar()
			besouro.position = mapa.to_global(Vector2(rota[0] if lado > 0 else rota[1], rota[2]))
			var inicio: Vector2 = besouro.position
			var passos := floori((rota[1] - rota[0]) * mapa.scale.x / (besouro.velocidade * DELTA))
			_simular(Vector2(lado, 0), passos)
			_verificar(abs(besouro.position.distance_to(inicio) - passos * besouro.velocidade * DELTA) < 0.1, "Passagem " + rota[3])
	cena.get_node("MostrarColisoes").visible = true
	await process_frame
	await process_frame
	print("Teste do laboratório concluído com %d falha(s)." % falhas)
	quit(0 if falhas == 0 else 1)



