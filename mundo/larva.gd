extends CharacterBody2D

const Reacao := preload("res://mundo/reacao_combate.gd")

const Gosma := preload("res://mundo/gosma.gd")
var explosao := preload("res://mundo/respingo.gd").new()
enum { SURGIR, RASTEJAR, CUSPIR, MORDER, REPOUSO, MORTA }
const VIDA := 72
const ESCALA_SPRITE := .34*1.2
const MORDIDA := 126.
const PASSOS := preload("res://arte/larva_rastejo.png")
const ACOES := preload("res://arte/larva_acoes.png")
# As poses intermediárias também suavizam a descida do arco.
const CICLO := [0,1,2,3,4,5,6,7,8,9,10,11,12,8,13,5,14,3,2,1,15]
const PREPARAR_CUSPE := [4,5,6,7,8,9,10]
const PREPARAR_MORDIDA := [4,5,6,12,13,14]
const DESCANSO := [0,1,2,3,2,1,0]
var ultimo_ataque := CUSPIR
var vida := VIDA
var jogador: Besouro
var terreno
var estado := SURGIR
var sprite := Sprite2D.new()
var rumo := Vector2.RIGHT
var t := 0.
var recalculo := 0.
var desvio := Vector2.ZERO
var brilho := 0.
var altura := 0.
var ciclo := 0.

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	z_as_relative = false
	var col := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = 23
	col.shape = forma
	add_child(col)
	sprite.texture = ACOES
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.scale = Vector2.ONE*ESCALA_SPRITE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sprite)
	add_child(explosao)
	preload("res://mundo/consulta_alvos.gd").registrar(self)
	_pose(0)

func _pose(i: int, atlas: Texture2D = ACOES) -> void:
	if sprite.texture!=atlas:
		sprite.texture = atlas
	sprite.frame = i
	if absf(rumo.x)>.06:
		sprite.flip_h = rumo.x<0
	var pe := 197 if atlas==PASSOS else 213
	sprite.position.y = -(pe-128)*ESCALA_SPRITE-altura

func _sequencia(quadros: Array, fracao: float, atlas: Texture2D = ACOES) -> void:
	_pose(quadros[clampi(int(fracao*quadros.size()),0,quadros.size()-1)],atlas)

func mudar(novo: int) -> void:
	estado = novo
	t = 0.
	if novo==SURGIR:
		_pose(0)
	elif novo==RASTEJAR:
		ciclo = 0.
	elif novo in [MORDER,CUSPIR]:
		ultimo_ataque = novo

signal derrotado

func receber_dano(valor: int) -> bool:
	if vida<=0 or (estado==SURGIR and t<.52):
		return false
	vida = maxi(0,vida-valor)
	brilho = .13
	if vida==0:
		derrotado.emit()
		remove_from_group("alvos")
		mudar(MORTA)
		sprite.hide()
		explosao.position.y = -altura
		explosao.iniciar(true)
		jogador.combate.som.emit("mel")
		return true
	return false

func _livre() -> bool:
	return Reacao.caminho_livre(jogador,global_position)

func _cuspir() -> void:
	var gota := Gosma.new()
	gota.jogador = jogador
	gota.destino = jogador.global_position-global_position
	gota.position = position
	gota.boca = Vector2(-21 if sprite.flip_h else 21,-44-altura)
	get_parent().exp.projeteis.add_child(gota)
	jogador.combate.som.emit("bolha")

func _physics_process(delta: float) -> void:
	if Reacao.avancar(self,delta):
		z_index = roundi(position.y/10)
		queue_redraw()
		return
	var antes := t
	t += delta
	brilho = maxf(0.,brilho-delta)
	var alvo := jogador.global_position-global_position
	altura = terreno.altura(position)
	match estado:
		SURGIR:
			rumo = alvo.normalized()
			if t<.62:
				_sequencia([0,1,2,3],t/.62)
			else:
				_sequencia([6,5,4,3,2,1,0],(t-.62)/.28,PASSOS)
			if t>=.9:
				mudar(RASTEJAR)
		RASTEJAR:
			rumo = alvo.normalized() if alvo.length()>1. else Vector2.RIGHT
			var livre := _livre()
			if livre and alvo.length()<MORDIDA and t>.12:
				mudar(MORDER)
			elif livre and alvo.length()<580 and t>.95:
				mudar(CUSPIR)
			else:
				ciclo = fposmod(ciclo+delta/.88,1.)
				_sequencia(CICLO,ciclo,PASSOS)
				if not livre or alvo.length()>82:
					get_parent().perseguir(self,72.-38.*cos(ciclo*TAU*2.),delta)
		CUSPIR:
			if antes<.65:
				rumo = alvo.normalized()
			if t<.65:
				_sequencia(PREPARAR_CUSPE,t/.65)
			else:
				_pose(11)
			if antes<.65 and t>=.65:
				_cuspir()
			if t>=.79:
				mudar(REPOUSO)
		MORDER:
			if t<.4:
				_sequencia(PREPARAR_MORDIDA,t/.4)
			else:
				_pose(15)
			if antes<.4 and t>=.4:
				jogador.combate.som.emit("golpe")
				var ponto_na_forma := Reacao.ponto_na_forma(jogador,global_position)
				var vetor_contato := ponto_na_forma-global_position
				if vetor_contato.length()<=MORDIDA and vetor_contato.dot(rumo)>=0 and Reacao.caminho_livre(jogador,global_position):
					jogador.receber_dano(14,false,self)
			if t>=.65:
				mudar(REPOUSO)
		REPOUSO:
			if t<.32:
				if ultimo_ataque==CUSPIR:
					_sequencia([7,6,5,4],t/.32)
				else:
					_sequencia([5,4,3,2,1],t/.32,PASSOS)
			else:
				_sequencia(DESCANSO,(t-.32)/.73,PASSOS)
			if t>=1.05:
				mudar(RASTEJAR)
		MORTA:
			explosao.animar(t)
			modulate.a = 1.-smoothstep(.86,1.52,t)
			if t>=1.52:
				queue_free()
	z_index = roundi(position.y/10)
	sprite.self_modulate = Color.WHITE*(1.+brilho*5.)
	queue_redraw()

func _draw() -> void:
	if estado==MORTA:
		return
	draw_set_transform(Vector2(0,-altura),0,Vector2(1,.25))
	draw_circle(Vector2.ZERO,42,Color("170d2166"),true,-1,true)
	draw_set_transform(Vector2(0,-altura))
	if vida<VIDA:
		draw_rect(Rect2(-34,-95,68,8),Color("1d101e"))
		draw_rect(Rect2(-32,-93,64.*vida/VIDA,4),Color("ff7962"))
