extends Control
## Área de referência para janelas ilustradas. O fundo continua cobrindo a tela.

const TAMANHO := Vector2(1672, 1088)

func _ready() -> void:
	_ajustar()
	get_viewport().size_changed.connect(_ajustar)

func _ajustar() -> void:
	var disponivel := get_viewport().get_visible_rect().size
	var fator := minf(disponivel.x / TAMANHO.x, disponivel.y / TAMANHO.y)
	if fator <= 0:
		return
	size = TAMANHO
	scale = Vector2.ONE * fator
	position = (disponivel - TAMANHO * fator) * 0.5
