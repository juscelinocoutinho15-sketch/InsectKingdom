extends RefCounted
## Posiciona controles em relação a um ponto da tela.

static func colocar(no: Control, ancora: Vector2, deslocamento: Vector2, tamanho: Vector2) -> void:
	no.anchor_left = ancora.x
	no.anchor_right = ancora.x
	no.anchor_top = ancora.y
	no.anchor_bottom = ancora.y
	no.offset_left = deslocamento.x
	no.offset_top = deslocamento.y
	no.offset_right = deslocamento.x + tamanho.x
	no.offset_bottom = deslocamento.y + tamanho.y
