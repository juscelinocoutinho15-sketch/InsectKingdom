extends Node2D

const Impacto := preload("res://mundo/impacto.gd")

@onready var camera: Camera2D = $Camera2D

## A cena principal liga os comandos da interface ao personagem e ao cenário.
@onready var besouro: Besouro = $Besouro
@onready var painel = $Painel


@onready var recortes := $Laboratorio.find_children("*", "Polygon2D", true, false)


func _ready() -> void:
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
	$Treino.limpar()
	besouro.reiniciar()
	camera.position.x = _alvo_camera()
	_atualizar_profundidade()


func _alvo_camera() -> float:
	var metade := get_viewport_rect().size.x / (2.0 * camera.zoom.x)
	return clampf(besouro.position.x, camera.limit_left + metade, camera.limit_right - metade)


func _process(delta: float) -> void:
	_atualizar_profundidade()
	$Laboratorio/Mapa/Ambiente.observar(besouro.global_position, delta)
	camera.position.x = lerpf(camera.position.x, _alvo_camera(), 1.0 - exp(-8.0 * delta))
	painel.atualizar(besouro)


func _atualizar_profundidade() -> void:
	for recorte in recortes:
		if recorte.is_in_group("recortes"):
			recorte.atualizar_profundidade(besouro.global_position)
