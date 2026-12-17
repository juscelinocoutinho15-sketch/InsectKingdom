extends Node2D

const ATLAS := preload("res://arte/gosma.png")
const ESCALA := 0.6
var poco: Sprite2D
var jato: Sprite2D
var gotas: Array[Sprite2D] = []
var grande := false

static func configurar(arte: Sprite2D, quadro: int, tamanho: float) -> void:
	arte.texture = ATLAS
	arte.hframes = 3
	arte.vframes = 2
	arte.frame = quadro
	arte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	arte.scale = Vector2.ONE*tamanho

func _peca(quadro: int, tamanho: float, camada: int) -> Sprite2D:
	var arte := Sprite2D.new()
	configurar(arte,quadro,tamanho)
	arte.z_as_relative = false
	arte.z_index = camada
	add_child(arte)
	return arte

func iniciar(morte: bool) -> void:
	scale = Vector2.ONE*ESCALA
	grande = morte
	poco = _peca(2,.46 if grande else .36,-2)
	jato = _peca(3,.55 if grande else .38,-1 if morte else 210)
	jato.offset.y = -86
	for i in (13 if grande else 7):
		gotas.append(_peca(1,.047+.012*(i%4),-1 if morte else 211))
	animar(0.)

func animar(t: float) -> void:
	var fase := t/(.57 if grande else .36)
	poco.modulate.a = smoothstep(0.,.32,fase)*.94
	jato.frame = 3 if fase<.17 else (4 if fase<.58 else 5)
	jato.modulate.a = 1.-smoothstep(.65,1.,fase)
	for i in gotas.size():
		var gota := gotas[i]
		var f := minf(1.,fase/(.81+.14*(i%4)))
		var fim := Vector2.from_angle(i*2.4)*(64.+16.*(i%6))*(1. if grande else .68)
		fim.y *= .43
		var h := (51.+19.*(i%5))*(1. if grande else .62)
		gota.position = fim*f-Vector2(0,4.*h*f*(1.-f))
		gota.rotation = (fim-Vector2(0,4.*h*(1.-2.*f))).angle()+PI*.5
		if f>=1. and gota.frame==1:
			gota.frame = 2
			gota.rotation = 0.
			gota.z_index = -2
