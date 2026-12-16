extends Polygon2D
## A arte já está no mapa. Este recorte só cobre o jogador atrás da base.
@export var base: CollisionPolygon2D

var _contorno: PackedVector2Array
var _limites: Rect2


func _ready() -> void:
	visible = false
	if not is_instance_valid(base):
		push_error("Recorte sem base de colisão: " + str(get_path()))
		return
	_contorno = base.polygon
	_limites = Rect2(_contorno[0], Vector2.ZERO)
	for ponto in _contorno:
		_limites = _limites.expand(ponto)
	# Independente da origem do recorte e da ordenação dos irmãos.
	z_index = 1
	self_modulate.a = 0.55


func profundidade_local(x: float) -> float:
	# Nas laterais do objeto, prolonga a profundidade da borda mais próxima.
	x = clampf(x, _limites.position.x + 0.01, _limites.end.x - 0.01)
	var fundo := INF
	var frente := -INF
	var a := _contorno[-1]
	for b in _contorno:
		if (a.x <= x and x < b.x) or (b.x <= x and x < a.x):
			var y := lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
			fundo = minf(fundo, y)
			frente = maxf(frente, y)
		a = b
	return (fundo + frente) * 0.5


func atualizar_profundidade(pes: Vector2) -> void:
	if not is_instance_valid(base) or base.disabled:
		visible = false
		return
	var local := base.to_local(pes)
	visible = local.y < profundidade_local(local.x)
