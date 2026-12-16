extends Node2D

const Alvo := preload("res://mundo/alvo.gd")
const PERIODO := 3.0
const RAIO := 170.0
var tempo := 0.0
@onready var jogador: Besouro = $"../Besouro"


func limpar() -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	tempo = 0
	queue_redraw()


func alternar() -> void:
	if get_child_count() > 0:
		limpar()
		return
	# Procura três direções livres perto do jogador, inclusive junto a paredes.
	var inicio := jogador.angulo_direcao()
	for i in [0, 4, 8, 2, 6, 10, 1, 5, 9, 3, 7, 11]:
		var ponto := jogador.global_position + Vector2.from_angle(inicio+i*TAU/12)*105
		var raio := PhysicsRayQueryParameters2D.create(jogador.global_position, ponto, 1)
		if not get_world_2d().direct_space_state.intersect_ray(raio).is_empty():
			continue
		if get_children().any(func(a): return a.global_position.distance_to(ponto) < 90):
			continue
		var alvo := Alvo.new()
		add_child(alvo)
		alvo.global_position = ponto
		if get_child_count() == 3:
			break


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("treinar"):
		alternar()
	if get_child_count() == 0:
		return
	tempo += delta
	var emissor := get_child(0) as Node2D
	if tempo >= PERIODO:
		tempo -= PERIODO
		if emissor.vida > 0 and jogador.global_position.distance_to(emissor.global_position) <= RAIO:
			var raio := PhysicsRayQueryParameters2D.create(emissor.global_position, jogador.global_position, 1)
			if get_world_2d().direct_space_state.intersect_ray(raio).is_empty():
				jogador.receber_dano(10, true)
	queue_redraw()


func _draw() -> void:
	if get_child_count() == 0:
		return
	var emissor = get_child(0)
	if emissor.vida <= 0 or tempo < PERIODO-1:
		return
	var cor := Color("ff794f")
	var origem: Vector2 = emissor.position
	draw_circle(origem,RAIO,Color(cor,0.1))
	draw_arc(origem,RAIO,0,TAU,80,cor,3,true)
	draw_arc(origem,RAIO*(PERIODO-tempo),0,TAU,80,cor,3,true)
	var tecla := InputMap.action_get_events("defender")[0].as_text()
	draw_string(ThemeDB.fallback_font,origem+Vector2(-140,-156),tecla+"   •   BLOQUEAR",HORIZONTAL_ALIGNMENT_CENTER,280,20,Color("ffe29c"))
