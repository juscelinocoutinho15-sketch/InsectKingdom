extends CharacterBody2D

signal derrotado(origem: Vector2)

enum { CHEGADA, DESAFIO, PASSOS, ERGUER, SUBIR, VOAR, MERGULHAR, REPOUSO, RUGIR, FUGA, AUSENTE, CAIDO, CHIFRADA }
const Fissura := preload("res://mundo/fissura.gd")
const Reacao := preload("res://mundo/reacao_combate.gd")
const ELMOS := [
	Vector2(183,84),Vector2(498,84),Vector2(810,86),Vector2(1127,90),
	Vector2(179,409),Vector2(482,402),Vector2(784,394),Vector2(1141,474),
	Vector2(204,750),Vector2(492,746),Vector2(811,780),Vector2(1152,826),
	Vector2(176,1128),Vector2(488,1120),Vector2(800,1138),Vector2(1144,1158),
	Vector2(185,188),Vector2(494,127),Vector2(786,92),Vector2(1101,82),
	Vector2(188,446),Vector2(502,446),Vector2(807,463),Vector2(1123,470),
	Vector2(118,700),Vector2(417,715),Vector2(700,737),Vector2(1000,770),
	Vector2(62,1070),Vector2(366,1090),Vector2(665,1124),Vector2(1130,1191)]
var tempo_asas := 0.
const PREPARO := .94
var furioso := false
var pose_rede := 0
var ate_fissura := 0
var rumo := Vector2.RIGHT
var alcance := 0.
const VIDA := 1728
const METADE := 864
const BASE := preload("res://arte/goliat.png")
const FASES := preload("res://arte/goliat_fases.png")
const FAIXAS := [0,306,608,944,1254]
const CORTES := [0,310,616,929,1254]
const APOIOS := [290,292,292,291,594,592,602,613,917,917,919,914,1213,1223,1226,1226]
const ASAS := [21,22,23,22]
var segunda := false
var foco := 0.
var pausados: Array[Besouro] = []
var repeticoes := 0
var urrou := false
var silhueta := Sprite2D.new()
const ESMAGAR := 202.
const MARTELADA := 142.
const AVISO := .88
const QUEDA := .32
const ALTITUDE := 180.
# Limites e apoio dos pés no atlas, com espaço para as pontas das asas.
const LINHAS := [0,306,620,944,1254]
const COLUNAS := [0,311,625,945,1254]
const PES := [293,293,285,286,606,605,605,605,910,843,875,925,1217,1210,1206,1210]
var exp
var vida := VIDA
var estado := DESAFIO
var t := 0.
var altura := 0.
var brilho := 0.
var opacidade := 1.
var tremor := 0.
var golpes := 0
var sprite := Sprite2D.new()
var sombra := Node2D.new()
var alvo: Besouro
var destino: Vector2
var inicio: Vector2
var raio := 0.
var esquerda := false
var corpo := CircleShape2D.new()

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	motion_mode = MOTION_MODE_FLOATING
	z_as_relative = false
	corpo.radius = 72
	var col := CollisionShape2D.new()
	col.shape = corpo
	add_child(col)
	sprite.texture = BASE
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	sprite.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.scale = Vector2.ONE*1.19
	add_child(sprite)
	sombra.z_as_relative = false
	sombra.z_index = -2
	sombra.draw.connect(_solo)
	add_child(sombra)
	silhueta.texture = FASES
	silhueta.region_enabled = true
	silhueta.modulate = Color("10091d99")
	silhueta.scale = Vector2(1.28,.65)
	sombra.add_child(silhueta)
	alvo = exp.b
	chegar()

func chegar() -> void:
	if segunda:
		furioso = true
		var material_furia := ShaderMaterial.new()
		material_furia.shader = preload("res://mundo/furia.gdshader")
		sprite.material = material_furia
	_mudar(CHEGADA)
	altura = 0.
	golpes = 0
	urrou = false
	foco = 0.
	show()
	sprite.hide()
	silhueta.show()
	inicio = exp.to_local(exp.b.global_position)
	position = inicio
	esquerda = inicio.x<exp.Clareira.CENTRO.x
	silhueta.flip_h = not esquerda
	for painel in exp.equipe.get_children():
		var jogador: Besouro = painel.jogador
		if jogador.is_physics_processing():
			pausados.append(jogador)
			jogador.set_physics_process(false)
			jogador.velocity = Vector2.ZERO
			jogador.combate.limpar()
	exp.b.combate.som.emit("asas")
	_aproximar()

func liberar_jogadores() -> void:
	for jogador in pausados:
		if is_instance_valid(jogador):
			jogador.set_physics_process(true)
	pausados.clear()

func mostrar_vida() -> bool:
	return estado not in [CHEGADA,DESAFIO,FUGA,AUSENTE]

func _aproximar() -> void:
	var duracao := 1.48 if segunda else 3.1
	var f := minf(t/duracao,1.)
	foco = smoothstep(.08,.78,f)
	var centro: Vector2 = exp.Clareira.CENTRO
	var lado := 1. if esquerda else -1.
	position = (inicio-Vector2(470*lado,210)).lerp(centro,smoothstep(0,.83,f))
	position.y += 170*sin(TAU*f)*(1.-f)
	var x: int = _asa()-20
	silhueta.region_rect = Rect2(CORTES[x],306,CORTES[x+1]-CORTES[x],302)
	silhueta.modulate.a = .45+.35*f
	if f>.85:
		silhueta.hide()
		sprite.show()
		altura = 1100.*(1.-pow((f-.85)/.15,2))
		_pose(11)
	if f>=1.:
		altura = 0.
		position = centro
		_mudar(DESAFIO)
		_pose(12)
		exp.jogo._marcar_solo(global_position,1.)
		exp.b.combate.som.emit("goliat")
		tremor = .34

func _escolher_alvo() -> void:
	var vivos: Array[Besouro] = []
	for painel in exp.equipe.get_children():
		var outro: Besouro = painel.jogador
		if is_instance_valid(outro) and outro.vida>0:
			vivos.append(outro)
	if vivos.is_empty():
		alvo = null
		return
	if vivos.size()>1 and repeticoes>=2:
		vivos.erase(alvo)
	var escolhido: Besouro
	for outro in vivos:
		if not escolhido or outro.vida<escolhido.vida or (outro.vida==escolhido.vida and global_position.distance_squared_to(outro.global_position)<global_position.distance_squared_to(escolhido.global_position)):
			escolhido = outro
	if escolhido:
		repeticoes = repeticoes+1 if escolhido==alvo else 1
		alvo = escolhido

func _asa() -> int:
	return ASAS[floori(tempo_asas*12.)%ASAS.size()]

func _pose(i: int) -> void:
	pose_rede = i
	sprite.flip_h = esquerda
	sprite.position.x = 0.
	if furioso:
		sprite.material.set_shader_parameter("elmo",ELMOS[i])
	var extra := i>=16
	sprite.texture = FASES if extra else BASE
	i %= 16
	var x := i%4
	var y := floori(i/4.)
	var recorte := Rect2(COLUNAS[x],LINHAS[y],COLUNAS[x+1]-COLUNAS[x],LINHAS[y+1]-LINHAS[y])
	sprite.region_rect = recorte
	var apoio: float = PES[i]
	# O tórax fica na mesma altura enquanto as asas batem.
	if i in [9,10]:
		apoio = 883 if i==9 else 914
	if extra:
		recorte = Rect2(CORTES[x],FAIXAS[y],CORTES[x+1]-CORTES[x],FAIXAS[y+1]-FAIXAS[y])
		sprite.region_rect = recorte
		apoio = APOIOS[i]
		if i==6:
			sprite.position.x = 5. if esquerda else -5.
	sprite.position.y = (recorte.get_center().y-apoio)*sprite.scale.y-altura-exp.terreno.altura(position)

func _mudar(novo: int) -> void:
	estado = novo
	t = 0.
	if novo==SUBIR:
		remove_from_group("alvos")
		inicio = position
		exp.b.combate.som.emit("asas")
	elif novo==PASSOS:
		_escolher_alvo()
	elif novo in [CHEGADA,FUGA]:
		tempo_asas = 0.
	elif novo==REPOUSO and furioso:
		ate_fissura = maxi(0,ate_fissura-1)

func receber_dano(valor: int) -> bool:
	if vida<=0 or not is_in_group("alvos"):
		return false
	vida = maxi(0 if segunda else METADE,vida-valor)
	brilho = .12
	if not segunda and vida==METADE:
		segunda = true
		remove_from_group("alvos")
		urrou = false
		_mudar(RUGIR)
		return false
	if vida>0:
		return false
	remove_from_group("alvos")
	_mudar(CAIDO)
	exp.som.trocar_trilha(exp.som.TERRARIO)
	_pose(24)
	exp.b.combate.som.emit("urro")
	return true

func _pouso(p: Vector2) -> Vector2:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = corpo
	consulta.collision_mask = 1
	var mundo := get_world_2d().direct_space_state
	for i in 49:
		var ponto := p+Vector2.from_angle(i*2.4)*sqrt(float(i))*25.
		if not Geometry2D.is_point_in_polygon(ponto,exp.terreno.borda.polygon):
			continue
		consulta.transform = Transform2D(0.,get_parent().to_global(ponto))
		if mundo.intersect_shape(consulta,1).is_empty():
			return ponto
	return inicio

func _bater(aereo: bool) -> void:
	if aereo:
		position = destino
		altura = 0.
		preload("res://mundo/consulta_alvos.gd").registrar(self)
		golpes = 0
	else:
		golpes += 1
	_mudar(REPOUSO)
	_pose(12)
	var centro: Vector2 = get_parent().to_global(destino)
	exp.jogo._marcar_solo(centro,1. if aereo else .68)
	exp.b.combate.som.emit("goliat")
	tremor = .34 if aereo else .21
	for painel in exp.equipe.get_children():
		var jogador: Besouro = painel.jogador
		if jogador.vida<=0 or not Reacao.dentro_do_raio(jogador,centro,raio):
			continue
		if Reacao.caminho_livre(jogador,centro):
			var dano_base := 36 if aereo else 23
			var dano_final := roundi(dano_base * (1.5 if furioso else 1.0))
			jogador.receber_dano(dano_final,false,self)

func _physics_process(delta: float) -> void:
	if exp.jogo.get_node("Cooperativo").aguardando():
		return
	var passo := delta
	if furioso and estado in [PASSOS,ERGUER,SUBIR,VOAR,MERGULHAR,REPOUSO]:
		passo *= 1.25
	t += passo
	if estado in [CHEGADA,SUBIR,VOAR,MERGULHAR,FUGA]:
		tempo_asas += passo
	brilho = maxf(0.,brilho-delta)
	tremor = maxf(0.,tremor-delta)
	if estado==AUSENTE:
		return
	if not is_instance_valid(alvo) or alvo.vida<=0:
		_escolher_alvo()
		if not is_instance_valid(alvo):
			return
	var vetor := alvo.global_position-global_position
	if estado in [CHEGADA,SUBIR,VOAR,FUGA] and floori(t*3)>floori((t-passo)*3):
		exp.b.combate.som.emit("asas")
	match estado:
		CHEGADA:
			_aproximar()
		DESAFIO:
			var fase := t*(1.65 if segunda else 1.)
			var poses := [12,12,13,16,17,18,6,19]
			_pose(poses[mini(7,floori(fase*10))] if fase<1.55 else 18 if fase<1.7 else 17)
			if fase>=.68 and not urrou:
				urrou = true
				if not segunda:
					exp.som.trocar_trilha(exp.som.GOLIAT)
				exp.b.combate.som.emit("urro")
				tremor = .18
			foco = 1.-smoothstep(1.35,1.95,fase)
			if fase>=1.95:
				preload("res://mundo/consulta_alvos.gd").registrar(self)
				liberar_jogadores()
				_mudar(PASSOS)
		RUGIR:
			_pose([16,17,18,6,19][mini(4,floori(t*11))] if t<1.32 else 18)
			if t>=.34 and not urrou:
				urrou = true
				exp.b.combate.som.emit("urro")
				tremor = .24
			if t>=1.52:
				_mudar(FUGA)
		FUGA:
			altura = 1470.*pow(clampf((t-.32)/1.22,0.,1.),2)
			_pose(16 if t<.12 else 17 if t<.25 else 8 if t<.38 else 20 if t<.46 else _asa())
			sombra.modulate.a = 1.-smoothstep(.65,1.5,t)
			if t>=1.55:
				hide()
				sombra.modulate.a = 1.
				altura = 0.
				_mudar(AUSENTE)
				get_parent().reforcos()
		PASSOS:
			if absf(vetor.x)>20:
				esquerda = vetor.x<0
			_pose(floori(t*6)%4)
			if furioso and ate_fissura==0 and vetor.length()<=Fissura.ALCANCE:
				rumo = vetor.normalized() if vetor.length()>1 else Vector2.LEFT if esquerda else Vector2.RIGHT
				alcance = Fissura.medir(self,rumo)
				_mudar(CHIFRADA)
			elif golpes>=2 or t>2.8 or (t>.5 and vetor.length()>540):
				_mudar(SUBIR)
			elif vetor.length()<166:
				destino = position+vetor.limit_length(105)
				raio = MARTELADA
				_mudar(ERGUER)
			else:
				velocity = vetor.normalized()*(195. if furioso else 156.)
				move_and_slide()
		CHIFRADA:
			_pose([17,18,6,19,19,19,6,18,7,16][mini(9,floori(t*10/PREPARO))])
			if t>=PREPARO:
				var fenda := Fissura.new()
				exp.projeteis.add_child(fenda)
				fenda.iniciar(exp,global_position,rumo,alcance,furioso)
				exp.jogo._marcar_solo(global_position,.85)
				exp.b.combate.som.emit("goliat")
				tremor = .3
				raio = MARTELADA
				_mudar(REPOUSO)
				ate_fissura = 2
				_pose(12)
		ERGUER:
			_pose([4,17,5,18,6,6,6,18,7,16][mini(9,floori(t*10/AVISO))])
			if t>=AVISO:
				_bater(false)
		SUBIR:
			altura = ALTITUDE*smoothstep(.18,.94,t)
			_pose(7 if t<.12 else 16 if t<.22 else 8 if t<.36 else 20 if t<.44 else _asa())
			if t>=.94:
				_mudar(VOAR)
		VOAR:
			if absf(vetor.x)>20.:
				esquerda = vetor.x<0
			var sobrevoo: Vector2 = get_parent().to_local(alvo.global_position)
			# Aproximação pelo sul junto à borda superior da estufa.
			sobrevoo.y = maxf(740.,sobrevoo.y)
			position = inicio.lerp(sobrevoo,smoothstep(0,1.2,t)*.82)
			altura = ALTITUDE+10*sin(t*8.)
			_pose(_asa())
			if t>=1.2:
				destino = _pouso(get_parent().to_local(alvo.global_position))
				raio = ESMAGAR
				inicio = position
				_mudar(MERGULHAR)
		MERGULHAR:
			var f := clampf((t-AVISO+QUEDA)/QUEDA,0.,1.)
			position = inicio.lerp(destino,f)
			altura = ALTITUDE*(1.-f*f)
			_pose(11 if f>.4 else 10 if f>0 else _asa())
			if t>=AVISO:
				_bater(true)
		REPOUSO:
			var pausa := 2.15 if raio==ESMAGAR else 1.15
			_pose(12 if t<.34 else 13 if t<pausa-.42 else 16 if t<pausa-.3 else 7 if t<pausa-.15 else 17)
			if t>=pausa:
				_mudar(PASSOS)
		CAIDO:
			_pose(24+mini(7,floori(t*7.5)))
			if t>=.62 and t-delta<.62:
				derrotado.emit(global_position)
				exp.b.combate.som.emit("goliat")
				exp.jogo._marcar_solo(global_position,.75)
				tremor = .25
			modulate.a = 1.-smoothstep(3.,3.85,t)
			if t>=3.85:
				set_physics_process(false)
				hide()
	z_index = 210 if altura>0 else roundi(position.y/10.)
	var encobre := altura==0 and vetor.y<0 and vetor.y> -265 and absf(vetor.x)<120
	opacidade = move_toward(opacidade,.62 if encobre else 1.,delta*2.5)
	sprite.modulate = Color(Color.WHITE*(1.+brilho*4.),opacidade)
	sombra.queue_redraw()

func _solo() -> void:
	if estado==CHEGADA and silhueta.visible:
		return
	sombra.draw_set_transform(Vector2(0,-exp.terreno.altura(position)),0.,Vector2(1,.35))
	for i in 5:
		sombra.draw_circle(Vector2.ZERO,128-i*12-altura*.15,Color("160b22",.14),true,-1,true)
	if estado==CHIFRADA:
		sombra.draw_set_transform(Vector2.ZERO,rumo.angle())
		sombra.draw_rect(Rect2(0,-Fissura.METADE,alcance,2*Fissura.METADE),Color("ff421c",.12+.2*t/PREPARO))
		for lado in [-1,1]:
			var p := Vector2(0,lado*Fissura.METADE)
			sombra.draw_line(p,p+Vector2(alcance,0),Color("ff7856"),3,true)
			sombra.draw_line(p,p+Vector2(alcance*t/PREPARO,0),Color("fff1a5"),4,true)
		return
	if estado not in [ERGUER,MERGULHAR]:
		return
	var f := clampf(t/AVISO,0.,1.)
	sombra.draw_set_transform(destino-position)
	sombra.draw_circle(Vector2.ZERO,raio,Color("ff3824",.12+.22*f),true,-1,true)
	sombra.draw_arc(Vector2.ZERO,raio,0,TAU,96,Color("ff7349"),4,true)
	sombra.draw_arc(Vector2.ZERO,raio*f,0,TAU,96,Color("ffdf91"),3,true)
	for i in 8:
		var dir := Vector2.from_angle(TAU*i/8)
		sombra.draw_line(dir*(raio-17),dir*raio,Color("ffdd85"),5,true)
