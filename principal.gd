extends Node2D

const Impacto := preload("res://mundo/impacto.gd")

@onready var camera: Camera2D = $Camera2D

## A cena principal liga os comandos da interface ao personagem e ao cenário.
@onready var besouro: Besouro = $Besouro
@onready var painel = $Painel


@onready var recortes := $Laboratorio.find_children("*", "Polygon2D", true, false).filter(
	func(parte): return parte.is_in_group("recortes")
)


func _ready() -> void:
	var rede := preload("res://mundo/cooperativo.gd").new()
	rede.name = "Cooperativo"
	add_child(rede)
	besouro.combate.batida.connect(_marcar_solo)
	besouro.combate.limpar_solo.connect(_limpar_solo)
	_atualizar_profundidade()
	painel.ritmo_alterado.connect(func(valor: float): besouro.ritmo = valor)
	painel.direcional_movido.connect(func(direcao: Vector2): besouro.direcao_toque = direcao)
	painel.reinicio_solicitado.connect(_reiniciar)
	painel.colisoes_alteradas.connect($MostrarColisoes.set_visible)
	painel.atualizar(besouro)


func _marcar_solo(ponto: Vector2, forca: float) -> void:
	var marca := Impacto.new()
	$Marcas.add_child(marca)
	marca.iniciar(ponto, forca, besouro.collision_mask, besouro.get_rid())


func _limpar_solo() -> void:
	for marca in $Marcas.get_children():
		$Marcas.remove_child(marca)
		marca.queue_free()


func _reiniciar() -> void:
	if $Expedicao.visitante or $Expedicao.equipe.get_child_count()>1:
		return
	if $Expedicao.sala>=0 or $Expedicao.marcada:
		$Expedicao.voltar()
	$Treino.limpar()
	besouro.reiniciar()
	camera.position.x = _alvo_camera()
	_atualizar_profundidade()


func _alvo_camera() -> float:
	var metade := get_viewport_rect().size.x / (2.0 * camera.zoom.x)
	return clampf(besouro.position.x, camera.limit_left + metade, camera.limit_right - metade)


func _process(delta: float) -> void:
	if $Expedicao.sala>=0:
		painel.atualizar(besouro)
		return
	_atualizar_profundidade()
	$Laboratorio/Mapa/Ambiente.observar(besouro.global_position, delta)
	$Laboratorio/Mapa/Cientista.observar(besouro.global_position, delta)
	camera.position.x = lerpf(camera.position.x, _alvo_camera(), 1.0 - exp(-8.0 * delta))
	painel.atualizar(besouro)


func _atualizar_profundidade() -> void:
	var cientista := $Laboratorio/Mapa/Cientista as Node2D
	var veterinaria := $Laboratorio/Mapa/Veterinaria as Node2D
	for npc in [cientista, veterinaria]:
		# Mantém as NPCs em +1 ou -1 no mundo, acima das marcas no chão.
		npc.z_index = (1 if besouro.global_position.y < npc.global_position.y else -1) - $Laboratorio/Mapa.z_index
	for pet in $Bancadas.seguidores.values():
		var pos: Vector2 = pet.global_position
		var npc := veterinaria if pos.distance_squared_to(veterinaria.global_position) < pos.distance_squared_to(cientista.global_position) else cientista
		var camada: int = npc.z_index + $Laboratorio/Mapa.z_index
		pet.z_index = camada - 1 if pet.global_position.y < npc.global_position.y else maxi(camada,0)
	for recorte in recortes:
		recorte.atualizar_profundidade(besouro.global_position)
