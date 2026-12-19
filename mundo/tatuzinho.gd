extends CharacterBody2D

const Reacao := preload("res://mundo/reacao_combate.gd")

enum { SURGIR, ANDAR, ENROLAR, GIRAR, TONTO, RECUPERAR, CAIDO }
const VIDA := 120
const ESCALA_SPRITE := .34*1.1
const VELOCIDADE_GIRO := 780.
const DURACAO_GIRO := .725
const ALCANCE_GIRO := VELOCIDADE_GIRO*DURACAO_GIRO
const QUEDA := .32
const NO_CHAO := 2.
const SUMIR := .55
const RAIO := 26.
const PE := [293,293,293,288,268,268,265,265,283,269,254,254]
var estado := SURGIR
var vida := VIDA
var t := 0.0
var rumo := Vector2.RIGHT
var jogador: Besouro
var terreno
var sprite := Sprite2D.new()
var brilho := 0.0
var giro := 0.0
var altura := 0.0
var recalculo := 0.
var desvio := Vector2.ZERO

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	z_as_relative = false
	var col := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = RAIO
	col.shape = forma
	add_child(col)
	sprite.texture = preload("res://arte/tatuzinho.png")
	sprite.hframes = 4
	sprite.vframes = 3
	sprite.scale = Vector2.ONE*ESCALA_SPRITE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sprite)
	preload("res://mundo/consulta_alvos.gd").registrar(self)
	_pose(0)

func _pose(i: int) -> void:
	sprite.frame = i
	sprite.flip_h = rumo.x<0
	sprite.rotation = giro if i==8 else 0.
	sprite.position.y = -(PE[i]-170.67)*ESCALA_SPRITE-altura

func mudar(novo: int) -> void:
	estado = novo
	t = 0.
	giro = 0.
	if novo==GIRAR:
		jogador.combate.som.emit("investida")
	elif novo==TONTO:
		jogador.combate.som.emit("acerto")
		_pose(9)

signal derrotado

func receber_dano(valor: int) -> bool:
	if vida<=0 or (estado==SURGIR and t<.52):
		return false
	vida = maxi(0,vida-valor)
	brilho = .14
	if vida==0:
		derrotado.emit()
		remove_from_group("alvos")
		var deitado := sprite.frame==10
		mudar(CAIDO)
		t = .13 if deitado else 0.
		_pose(10 if deitado else 9)
		velocity = Vector2.ZERO
		return true
	return false

func _physics_process(delta: float) -> void:
	if Reacao.avancar(self,delta):
		z_index = roundi(position.y/10)
		queue_redraw()
		return
	t += delta
	brilho = maxf(0.,brilho-delta)
	var alvo := jogador.global_position-global_position
	match estado:
		SURGIR:
			rumo = alvo.normalized()
			_pose(0 if t<.32 else (1 if t<.56 else 2))
			if t>=.9:
				mudar(ANDAR)
		ANDAR:
			rumo = alvo.normalized()
			_pose([3,4,3,5][int(t*7)%4])
			var raio := PhysicsRayQueryParameters2D.create(global_position,jogador.global_position,1)
			var livre := get_world_2d().direct_space_state.intersect_ray(raio).is_empty()
			if not livre or alvo.length()>145:
				get_parent().perseguir(self,126.,delta)
			if t>.58 and livre and alvo.length()<=ALCANCE_GIRO:
				if rumo==Vector2.ZERO:
					rumo = Vector2.RIGHT
				mudar(ENROLAR)
		ENROLAR:
			_pose(6 if t<.36 else 7)
			if t>=.76:
				mudar(GIRAR)
		GIRAR:
			var inicio := global_position
			# O último passo termina no alcance exato mesmo entre dois quadros.
			var passo := minf(delta,DURACAO_GIRO-(t-delta))
			var contato := move_and_collide(rumo*VELOCIDADE_GIRO*passo)
			giro += passo*20.*(-1 if rumo.x<0 else 1)
			_pose(8)
			# Testar só o trecho realmente percorrido até a parede contra os pés.
			var col := jogador.get_node("Colisao") as CollisionShape2D
			var capsula := col.shape as CapsuleShape2D
			var pes := col.global_position
			var extremos := col.global_transform.y*(capsula.height*.5-capsula.radius)
			var pontos := Geometry2D.get_closest_points_between_segments(inicio,global_position,pes-extremos,pes+extremos)
			if not jogador.combate.esquivando() and pontos[0].distance_to(pontos[1])<=RAIO+capsula.radius:
				mudar(TONTO if jogador.receber_dano(12,false,self)==0 else RECUPERAR)
			elif contato:
				mudar(TONTO)
			elif t>=DURACAO_GIRO:
				mudar(RECUPERAR)
		TONTO:
			_pose(9 if t<.21 else 10)
			if t>=2.2:
				mudar(RECUPERAR)
		RECUPERAR:
			_pose(6 if t<.34 else 3)
			if t>=.72:
				mudar(ANDAR)
		CAIDO:
			_pose(9 if t<.13 else (10 if t<QUEDA else 11))
			modulate.a = 1.-smoothstep(QUEDA+NO_CHAO,QUEDA+NO_CHAO+SUMIR,t)
			if t>=QUEDA+NO_CHAO+SUMIR:
				queue_free()
	altura = terreno.altura(position)
	z_index = roundi(position.y/10)
	sprite.modulate = Color.WHITE*(1.+brilho*6.)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0,-altura),0,Vector2(1,.32))
	draw_circle(Vector2.ZERO,39,Color("190c2088"),true,-1,true)
	draw_set_transform(Vector2(0,-altura))
	if estado in [SURGIR,GIRAR,TONTO,CAIDO] and (estado!=CAIDO or t<.65):
		var intensidade := 1. if estado==GIRAR else 1.-smoothstep(.12,.65,t)
		for i in 12:
			var f := fmod(t*3.+i*.31,1.)
			var p := Vector2(cos(i*4.)*(24+36*f),-sin(f*PI)*24)
			if estado==GIRAR:
				p -= rumo*90*f
			draw_circle(p,3+i%5,Color("e7b077",intensidade*(1.-f)*.74),true,-1,true)
	if estado==TONTO:
		for i in 3:
			var a := t*4+i*TAU/3
			var p := Vector2(cos(a)*30,-69+sin(a)*9)
			var estrela := PackedVector2Array()
			for j in 10:
				estrela.append(p+Vector2.from_angle(a+j*PI/5)*(8 if j%2==0 else 4))
			draw_colored_polygon(estrela,Color("ffda62"))
	if estado==ENROLAR:
		draw_string(ThemeDB.fallback_font,Vector2(-20,-76),"!",HORIZONTAL_ALIGNMENT_CENTER,40,34,Color("ffb84c"))
	if vida<VIDA and vida>0:
		draw_rect(Rect2(-34,-109,68,8),Color("1d101e"))
		draw_rect(Rect2(-32,-107,64.*vida/VIDA,4),Color("ff7962"))
