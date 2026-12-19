extends Node2D

const Reacao := preload("res://mundo/reacao_combate.gd")

const ALCANCE := 1050.
const METADE := 58.
const VELOCIDADE := 1120.
const DANO := 28
var exp
var comprimento := ALCANCE
var frente := 0.
var idade := 0.
var atingidos := []
var pontos := PackedVector2Array()
var dano_ataque := DANO

static func medir(origem: Node2D, rumo: Vector2) -> float:
	var p := origem.global_position
	var raio := PhysicsRayQueryParameters2D.create(p,p+rumo*ALCANCE,1)
	var barreira := origem.get_world_2d().direct_space_state.intersect_ray(raio)
	return ALCANCE if barreira.is_empty() else p.distance_to(barreira.position)

func iniciar(arena, origem: Vector2, rumo: Vector2, distancia: float, modo_furioso := false) -> void:
	exp = arena
	global_position = origem
	rotation = rumo.angle()
	z_as_relative = false
	z_index = -2
	dano_ataque = roundi(DANO * (1.5 if modo_furioso else 1.0))
	comprimento = distancia
	pontos.append(Vector2.ZERO)
	while pontos[-1].x<comprimento:
		pontos.append(Vector2(minf(comprimento,pontos[-1].x+randf_range(16.,35.)),randf_range(-13.,13.)))

func _physics_process(delta: float) -> void:
	idade += delta
	if frente<comprimento:
		var antes := frente
		frente = minf(comprimento,frente+delta*VELOCIDADE)
		for painel in exp.equipe.get_children():
			var jogador: Besouro = painel.jogador
			if jogador in atingidos or jogador.vida<=0:
				continue
			var inicio_ataque := to_global(Vector2(antes,0))
			var fim_ataque := to_global(Vector2(frente,0))
			if not Reacao.cruza_segmento(jogador,inicio_ataque,fim_ataque,METADE):
				continue
			atingidos.append(jogador)
			if Reacao.caminho_livre(jogador,global_position):
				jogador.receber_dano(dano_ataque)
		for i in range(floori(antes/130.),floori(frente/130.)):
			exp.jogo._marcar_solo(to_global(Vector2((i+1)*130,0)),.25)
	modulate.a = 1.-smoothstep(1.55,2.4,idade)
	queue_redraw()
	if idade>=2.4:
		queue_free()

func _draw() -> void:
	for i in range(1,pontos.size()):
		var a := pontos[i-1]
		if a.x>=frente:
			break
		var b := pontos[i]
		b = a.lerp(b,minf(1.,(frente-a.x)/(b.x-a.x)))
		var calor := 1.-smoothstep(.1,.85,idade-a.x/VELOCIDADE)
		var lado := 1 if i%2 else -1
		var ramo := a+Vector2(16,lado*(28+i%4*6))
		draw_line(a,ramo,Color("280f21"),5,true)
		draw_line(ramo,ramo+Vector2(18,lado*8),Color("280f21"),2,true)
		var inicio := Vector2.DOWN*(8.+4.*sin(i*3.7))
		var fim := Vector2.DOWN*(8.+4.*sin((i+1)*3.7))
		draw_line(a,b,Color("ff9659",.14*calor),30,true)
		draw_line(a+inicio,b+fim,Color("c4775b"),2,true)
		draw_colored_polygon(PackedVector2Array([a-inicio,b-fim,b+fim,a+inicio]),Color("210d20"))
		var calor_a := Color("ff7232",calor)
		var calor_b := Color("ffe68f",calor*.68)
		draw_polygon(PackedVector2Array([a-inicio*.64,b-fim*.64,b+fim*.55,a+inicio*.55]),
			PackedColorArray([calor_a,calor_a,calor_b,calor_b]))
		draw_line(a,a.lerp(ramo,.68),calor_a,1.8,true)
