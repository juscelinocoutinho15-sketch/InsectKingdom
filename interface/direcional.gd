extends Control
## Direcional de oito posições. O dedo pode sair do círculo durante o arrasto.

signal movido(direcao: Vector2)

const RAIO := 115.0
var _dedo := -1
var _alavanca := Vector2.ZERO


func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if evento is InputEventScreenTouch:
		var local: Vector2 = evento.position - global_position - size * 0.5
		if evento.pressed and _dedo < 0 and local.length() < size.x * 0.5:
			_dedo = evento.index
			_mover(local)
		elif evento.index == _dedo and (not evento.pressed or evento.canceled):
			soltar()
	elif evento is InputEventScreenDrag and evento.index == _dedo:
		_mover(evento.position - global_position - size * 0.5)


func soltar() -> void:
	_dedo = -1
	_mover(Vector2.ZERO)


func _mover(local: Vector2) -> void:
	_alavanca = local.limit_length(RAIO * 0.68)
	var direcao := Vector2.ZERO
	if local.length() > 20.0:
		var setor := roundi(local.angle() / (PI / 4.0))
		direcao = Vector2.RIGHT.rotated(setor * PI / 4.0).round().normalized()
	movido.emit(direcao)
	queue_redraw()


func _draw() -> void:
	var centro := size * 0.5
	draw_circle(centro, RAIO, Color("211431bc"), true, -1.0, true)
	draw_arc(centro, RAIO, 0.0, TAU, 80, Color("dec2f4aa"), 4.0, true)
	for i in 4:
		var sentido := Vector2.RIGHT.rotated(i * PI / 2.0)
		var ponta := centro + sentido * 98.0
		var base := ponta - sentido * 17.0
		var lado := sentido.orthogonal() * 16.0
		draw_polyline(PackedVector2Array([base - lado, ponta, base + lado]), Color("ffedcc"), 6.0, true)
	draw_circle(centro + _alavanca, 45.0, Color("ffcc6fe8"), true, -1.0, true)
