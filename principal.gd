extends Node2D

@onready var camera: Camera2D = $Camera2D

## A cena principal liga os comandos da interface ao personagem e ao cenário.
@onready var besouro: Besouro = $Besouro
@onready var painel = $Painel


func _ready() -> void:
	painel.ritmo_alterado.connect(func(valor: float): besouro.ritmo = valor)
	painel.direcional_movido.connect(func(direcao: Vector2): besouro.direcao_toque = direcao)
	painel.reinicio_solicitado.connect(_reiniciar)
	painel.colisoes_alteradas.connect($MostrarColisoes.set_visible)
	painel.atualizar(besouro)


func _reiniciar() -> void:
	besouro.reiniciar()
	camera.position.x = _alvo_camera()


func _alvo_camera() -> float:
	var metade := get_viewport_rect().size.x / (2.0 * camera.zoom.x)
	return clampf(besouro.position.x, camera.limit_left + metade, camera.limit_right - metade)


func _process(delta: float) -> void:
	camera.position.x = lerpf(camera.position.x, _alvo_camera(), 1.0 - exp(-8.0 * delta))
	painel.atualizar(besouro)
