extends CharacterBody2D

const Reacao := preload("res://mundo/reacao_combate.gd")

signal derrotado

enum { ESCAVAR, AVISO, EMERGIR, PRENDER, EXPOSTA, ENTERRAR, MORTA }
const ATLAS := preload("res://arte/minhoca.png")
const MOVIMENTO := preload("res://arte/minhoca_movimento.png")
# O espaçamento da folha não é uniforme. Alinhar pelo centro do monte.
const COLUNA := [147,385,625,865,1106]
const CHAO := [245,482,719,955,1189]
const REPOUSO := [10,11,12,13,14,15,16,15,14,13,12,11,10,9,8,9]
var pose := -1
var inicio_queda := 10
const CAPTURA := preload("res://arte/minhoca_aperto.png")
const ESCALA_VOLTA := .27
const FATOR_ESCALA_MOVIMENTO := 1.5
const FATOR_ESCALA_MORTE := 1.5
# Centro da volta no atlas e contorno da mandíbula relativo a esse centro.
const CENTRO_X := [160,475,791,1107]
const CENTRO_Y := [182,478,775,1072]
const MANDIBULA := [
	Vector2(13,-46),Vector2(8,-42),Vector2(3,-39),Vector2(-3,-33),
	Vector2(-3,-33),Vector2(-8,-31),Vector2(-16,-26),Vector2(-26,-17),
	Vector2(-31,-10),Vector2(-42,-2),Vector2(-54,6),Vector2(-68,14),
	Vector2(-73,17),Vector2(-75,17),Vector2(-74,17),Vector2(-72,17)
]
var quadro_aperto := 0
const VIDA := 60
const DURACAO := 2.
const INTERVALO := .5
const DANO := 2
const RAIO := 55.
var vida := VIDA
var jogador: Besouro
var presa: Besouro
var terreno
var recalculo := 0.
var desvio := Vector2.ZERO
var estado := ESCAVAR
var emergir_sem_alvo := false
var t := 0.
var pulsos := 0
var brilho := 0.
var sprite := Sprite2D.new()
const DURACAO_RASTRO := 1.35
var rastro: Array[Vector2] = []
var instantes: Array[float] = []
var tempo_rastro := 0.
var solo := Node2D.new()
var terra_base := Vector2.ZERO
var terra_opacidade := 0.
var volta := Node2D.new()
var costas := Node2D.new()
var escavacao := AudioStreamPlayer.new()
@onready var som = get_parent().exp.som

func _ready() -> void:
	add_child(escavacao)
	escavacao.stream = som.sons["minhoca_tunel"]
	_atualizar_tunel()
	collision_layer = 4
	collision_mask = 1
	z_as_relative = false
	var col := CollisionShape2D.new()
	var disco := CircleShape2D.new()
	disco.radius = 14.
	col.shape = disco
	add_child(col)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	solo.z_as_relative = false
	solo.z_index = 1
	solo.draw.connect(_desenhar_rastro)
	add_child(solo)
	sprite.texture = ATLAS
	sprite.hframes = 4
	sprite.vframes = 4
	add_child(sprite)
	for parte in [costas,volta]:
		parte.z_as_relative = false
		parte.draw.connect(_desenhar_volta.bind(parte))
		parte.hide()
		add_child(parte)
	_terra(0)

func _desenhar_volta(parte: Node2D) -> void:
	var boca: Vector2 = MANDIBULA[quadro_aperto]
	var pontos := PackedVector2Array([Vector2(-154,0),Vector2(boca.x-3,0)])
	if boca.y<0:
		pontos.append(Vector2(boca.x+49,0))
		pontos.append(Vector2(boca.x+49,boca.y))
		pontos.append(Vector2(boca.x-3,boca.y-12))
	pontos.append(Vector2(boca.x-3,-142))
	if parte==costas:
		pontos.append(Vector2(-154,-142))
	else:
		pontos.append_array(PackedVector2Array([Vector2(154,-142),Vector2(154,95),Vector2(-154,95)]))
	var uv := PackedVector2Array()
	var origem := Vector2(CENTRO_X[quadro_aperto%4],CENTRO_Y[quadro_aperto>>2])
	for p in pontos:
		uv.append((origem+p)/CAPTURA.get_size())
	parte.draw_polygon(pontos,PackedColorArray([Color.WHITE]),uv,CAPTURA)

func _envolver() -> void:
	# Primeiro avanço mais longo, depois uma mordida a cada pulso.
	var fase := fmod(t,INTERVALO)/INTERVALO
	var aperto := fase if t<INTERVALO else absf(fase*2.-1.)
	quadro_aperto = roundi(aperto*15.)
	var escala := Vector2(1 if sprite.flip_h else -1,1)*ESCALA_VOLTA
	var base := to_local(presa.global_position)-Vector2(0,presa.elevacao+12)
	costas.z_index = presa.z_index-1
	volta.z_index = presa.z_index+1
	for parte in [costas,volta]:
		parte.scale = escala
		parte.position = base
		parte.self_modulate = Color.WHITE*(1.+brilho*4.)
		parte.show()
		parte.queue_redraw()

func _terra(i: int, fator_escala: float = 1.) -> void:
	pose = -1
	sprite.region_enabled = false
	sprite.texture = ATLAS
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.frame = i
	sprite.scale = Vector2.ONE*.31*fator_escala
	sprite.position.y = -28.-terreno.altura(position)

func _pose(i: int, fator_escala: float = 1.) -> void:
	pose = i
	sprite.texture = MOVIMENTO
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.region_enabled = true
	var pe := Vector2(COLUNA[i%5],CHAO[i/5])
	sprite.region_rect = Rect2(pe-Vector2(115,211),Vector2(230,232))
	sprite.scale = Vector2.ONE*.28*fator_escala
	sprite.position.y = -95.*.28*fator_escala-terreno.altura(position)

func _soltar() -> void:
	costas.hide()
	volta.hide()
	sprite.show()
	if is_instance_valid(presa) and presa.captor==self:
		presa.captor = null
	presa = null

func _atualizar_tunel() -> void:
	var intensidade: float = som.proximidade(global_position)*som.nivel_efeitos.value/100.
	if estado==AVISO:
		intensidade *= 1.-smoothstep(.06,.25,t)
	if intensidade<.001:
		escavacao.stop()
		return
	escavacao.volume_db = som.NIVEIS["minhoca_tunel"]+linear_to_db(intensidade)
	if not escavacao.playing:
		escavacao.play()

func _som(efeito: String) -> void:
	som._ambiente("minhoca_"+efeito,global_position)

func _exit_tree() -> void:
	escavacao.stop()
	_soltar()

func alvo_travado() -> bool:
	return estado in [AVISO,EMERGIR,PRENDER]

func _mudar(novo: int) -> void:
	estado = novo
	t = 0.
	if estado not in [ESCAVAR,AVISO]:
		escavacao.stop()
	match estado:
		AVISO:
			sprite.flip_h = jogador.global_position.x<global_position.x
		EMERGIR:
			preload("res://mundo/consulta_alvos.gd").registrar(self)
			_som("romper")
			_pose(4)
		PRENDER:
			_som("enrolar")
			presa = jogador
			presa.captor = self
			presa.velocity = Vector2.ZERO
			pulsos = 0
			terra_base = get_parent().to_local(presa.global_position)-Vector2(0,presa.elevacao)
			terra_opacidade = 1.
			sprite.hide()
			_envolver()
		EXPOSTA:
			_soltar()
			_pose(10)
		ENTERRAR:
			_som("enterrar")
			remove_from_group("alvos")
		ESCAVAR:
			recalculo = 0.
		MORTA:
			_som("queda")
			inicio_queda = clampi(15 if presa else pose,0,19)
			_soltar()
			_pose(inicio_queda,FATOR_ESCALA_MORTE)
			remove_from_group("alvos")
			derrotado.emit()

func receber_dano(valor: int) -> bool:
	if not is_in_group("alvos"):
		return false
	vida = maxi(0,vida-valor)
	brilho = .12
	if vida==0:
		_mudar(MORTA)
		return true
	return false

func _alcanca(distancia: float) -> bool:
	return Reacao.dentro_do_raio(jogador,global_position,distancia) and Reacao.caminho_livre(jogador,global_position)

func _pode_prender() -> bool:
	return is_instance_valid(jogador) and jogador.vida>0 and not jogador.captor and not jogador.combate.protegido() and _alcanca(RAIO)

func _escavar(delta: float) -> void:
	if _alcanca(18.) or t>=4.5:
		_mudar(AVISO)
		return
	get_parent().perseguir(self,217.,delta)
	if rastro.is_empty() or position.distance_to(rastro.back())>=16:
		rastro.append(position)
		instantes.append(tempo_rastro)
	_terra([1,2,3,2][int(t*16)%4],FATOR_ESCALA_MOVIMENTO)

func _prender() -> void:
	if not is_instance_valid(presa) or presa.vida<=0 or presa.captor!=self:
		_mudar(EXPOSTA)
		return
	_envolver()
	while (pulsos+1)*INTERVALO<=minf(t+.00001,DURACAO):
		pulsos += 1
		_som("aperto")
		presa.receber_dano(DANO,false,self)
		if presa.vida<=0:
			break
	if t+.00001>=DURACAO or presa.vida<=0:
		_mudar(EXPOSTA)

func _physics_process(delta: float) -> void:
	if Reacao.avancar(self,delta):
		solo.position = -position
		solo.queue_redraw()
		z_index = roundi(position.y/10)
		queue_redraw()
		return
	t += delta
	brilho = maxf(0.,brilho-delta)
	tempo_rastro += delta
	if estado!=PRENDER:
		terra_opacidade = maxf(0.,terra_opacidade-delta*2.)
	while not instantes.is_empty() and tempo_rastro-instantes.front()>=DURACAO_RASTRO:
		instantes.pop_front()
		rastro.pop_front()
	match estado:
		ESCAVAR:
			_escavar(delta)
		AVISO:
			if t<.13:
				_terra(mini(3,1+int(t*20)))
			else:
				_pose(mini(3,int((t-.13)*4./.13)))
			if t>=.26:
				_mudar(EMERGIR)
		EMERGIR:
			emergir_sem_alvo = not _pode_prender()
			_pose(mini(9,4+int(t*6./.16)),FATOR_ESCALA_MOVIMENTO if emergir_sem_alvo else 1.)
			if t>=.16:
				if not emergir_sem_alvo:
					_mudar(PRENDER)
				else:
					_mudar(EXPOSTA)
		PRENDER:
			_prender()
		EXPOSTA:
			_pose(REPOUSO[int(t*REPOUSO.size()/1.65)%REPOUSO.size()],FATOR_ESCALA_MOVIMENTO if emergir_sem_alvo else 1.)
			if t>=1.65:
				_mudar(ENTERRAR)
		ENTERRAR:
			if t<.4:
				_pose(maxi(0,9-int(t*25.)))
			else:
				_terra(maxi(0,2-int((t-.4)*30.)))
			if t>=.5:
				_mudar(ESCAVAR)
		MORTA:
			_pose(roundi(lerpf(inicio_queda,24,smoothstep(0.,.59,t))),FATOR_ESCALA_MORTE)
			modulate.a = 1.-smoothstep(1.,1.6,t)
			if t>=1.6:
				queue_free()
	if estado in [ESCAVAR,AVISO]:
		_atualizar_tunel()
	z_index = roundi(position.y/10.)
	if estado==PRENDER:
		z_index = maxi(z_index,presa.z_index+1)
	elif estado in [AVISO,EMERGIR,EXPOSTA,ENTERRAR] and is_instance_valid(jogador) and _alcanca(32.):
		# O ataque surge aos pés do besouro, inclusive quando os dois têm o mesmo Y.
		z_index = maxi(z_index,jogador.z_index+1)
	elif estado in [ESCAVAR,AVISO]:
		z_index -= 2
	sprite.self_modulate = Color.WHITE*(1.+brilho*4.)
	solo.position = -position
	solo.queue_redraw()
	queue_redraw()

func _desenhar_rastro() -> void:
	var lado := ATLAS.get_width()/4.
	for i in rastro.size():
		var idade := tempo_rastro-instantes[i]
		var peso := 1.-smoothstep(.43,DURACAO_RASTRO,idade)
		var ponto := rastro[i]-Vector2(0,terreno.altura(rastro[i]))
		var variacao := sin(instantes[i]*47.)
		var escala := (.14+.14*peso+.022*variacao)*FATOR_ESCALA_MOVIMENTO
		var quadro := 3 if idade<.09 else (2 if idade<.22 else (1 if idade<.46 else 0))
		solo.draw_set_transform(ponto,0,Vector2(1,.35))
		solo.draw_circle(Vector2.ZERO,98*escala,Color(.11,.025,.06,.58*peso),true,-1,true)
		solo.draw_set_transform(Vector2.ZERO)
		ponto.y += variacao*3.
		var destino := Rect2(ponto-Vector2(lado*.5,248)*escala,Vector2.ONE*lado*escala)
		solo.draw_texture_rect_region(ATLAS,destino,Rect2(quadro*lado,0,lado,lado),Color(1.18,1.,.91,peso))
		if idade<.34:
			# Cada torrão continua sua trajetória mesmo se o túnel mudar de rumo.
			var voo := idade/.34
			var lateral := Vector2(variacao*33.*voo,-76.*voo*(1.-voo))
			var raio := 3.5+variacao
			var pedra := Rect2(ponto+lateral-Vector2.ONE*raio,Vector2.ONE*raio*2.)
			solo.draw_texture_rect_region(ATLAS,pedra,Rect2(716,167,28,28),Color(1.,.85,.78,1.-smoothstep(.7,1.,voo)))
	if terra_opacidade>0.:
		_desenhar_terra(lado)

func _desenhar_terra(lado: float) -> void:
	# A terra fica no ponto da captura e assenta depois que o besouro sai.
	solo.draw_set_transform(terra_base,0,Vector2(1,.34))
	solo.draw_circle(Vector2.ZERO,43,Color(.12,.035,.06,.72*terra_opacidade),true,-1,true)
	solo.draw_set_transform(Vector2.ZERO)
	var cor := Color(1.,.78,.72,terra_opacidade)
	for monte in [Vector3(-33,-4,.18),Vector3(32,-2,.19),Vector3(-22,8,.18),Vector3(20,9,.17),Vector3(-3,12,.15)]:
		var ponto := terra_base+Vector2(monte.x,monte.y)
		var destino := Rect2(ponto-Vector2(lado*.5,244)*monte.z,Vector2.ONE*lado*monte.z)
		solo.draw_texture_rect_region(ATLAS,destino,Rect2(0,0,lado,lado),cor)
	if estado!=PRENDER:
		return
	# Torrões que saltam com cada aperto e caem de volta ao chão.
	var fase := fmod(t,INTERVALO)/INTERVALO
	for i in 7:
		var salto := clampf((fase-.035*(i%3))/.67,0.,1.)
		if salto>=1.:
			continue
		var ponto := terra_base+Vector2.from_angle(i*2.4+1.)*Vector2(40,13)*(1.+.35*salto)
		ponto.y -= (11.+i%4*5.)*4.*salto*(1.-salto)
		var escala := .21+.045*(i%3)
		var destino := Rect2(ponto-Vector2(14,14)*escala,Vector2(28,28)*escala)
		solo.draw_texture_rect_region(ATLAS,destino,Rect2(716,167,28,28),cor*(1.-smoothstep(.68,1.,salto)))

func _draw() -> void:
	if vida<VIDA and is_in_group("alvos"):
		var y: float = -terreno.altura(position)-85
		draw_rect(Rect2(-28,y,56,7),Color("1d101e"))
		draw_rect(Rect2(-26,y+2,52.*vida/VIDA,3),Color("ff7962"))
