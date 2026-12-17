extends Node2D

const Respingo := preload("res://mundo/respingo.gd")
var impacto := Respingo.new()

const RAIO := 86.
var jogador: Besouro
var boca: Vector2
var destino: Vector2
var duracao: float
var pico: float
var t := 0.
var atingiu := false
var sprite := Sprite2D.new()
var sombra := Node2D.new()

func _ready() -> void:
	# A projeção no chão termina na primeira barreira entre a larva e o alvo.
	var raio := PhysicsRayQueryParameters2D.create(global_position,to_global(destino),1)
	var barreira := get_world_2d().direct_space_state.intersect_ray(raio)
	if not barreira.is_empty():
		destino = to_local(barreira.position)+barreira.normal*2.
	duracao = clampf(.68+destino.length()*.0008,.75,1.15)
	pico = clampf(destino.length()*.43,135.,220.)
	Respingo.configurar(sprite,0,.29*Respingo.ESCALA*1.2)
	sprite.offset.x = -104.
	sprite.z_as_relative = false
	sprite.z_index = 220
	add_child(sprite)
	sombra.z_as_relative = false
	sombra.z_index = -2
	sombra.draw.connect(_marcar)
	add_child(sombra)
	_voar(0.)

func _voar(f: float) -> void:
	sprite.position = boca.lerp(destino,f)-Vector2(0,4.*pico*f*(1.-f))
	sprite.rotation = (destino-boca-Vector2(0,4.*pico*(1.-2.*f))).angle()
	sombra.queue_redraw()

func _marcar() -> void:
	var f := minf(1.,t/duracao)
	sombra.draw_set_transform(destino,0.,Vector2(1,.55))
	for i in 12:
		sombra.draw_circle(Vector2.ZERO,RAIO-i*4,Color("201522",.03+.045*f),true,-1,true)
	for i in 4:
		var a := i*PI*.5
		sombra.draw_arc(Vector2.ZERO,RAIO,a-.48,a+.48,20,Color("eed69c",.52+.42*f),3.,true)
	sombra.draw_set_transform(destino*f,0.,Vector2(1,.45))
	sombra.draw_circle(Vector2.ZERO,22.*Respingo.ESCALA,Color("180e2599"),true,-1,true)

func _physics_process(delta: float) -> void:
	t += delta
	if atingiu:
		impacto.animar(t)
		impacto.modulate.a = 1.-smoothstep(.32,.54,t)
		if t>=.54:
			queue_free()
		return
	if t<duracao:
		_voar(t/duracao)
		return
	atingiu = true
	t = 0.
	sombra.hide()
	sprite.hide()
	add_child(impacto)
	impacto.position = destino
	impacto.iniciar(false)
	var alvo := jogador.global_position
	var centro := to_global(destino)
	if centro.distance_to(alvo)<=RAIO and not jogador.combate.esquivando():
		var raio := PhysicsRayQueryParameters2D.create(centro,alvo,1)
		if get_world_2d().direct_space_state.intersect_ray(raio).is_empty():
			jogador.receber_dano(9)
	jogador.combate.som.emit("bolha")
