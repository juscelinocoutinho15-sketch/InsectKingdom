extends CharacterBody2D

signal recolhida(jogador: Besouro)
var dono: Besouro
var equipe: Node
var terreno: Node2D
var marca := Color.TRANSPARENT
var altura := 28.
var subida := randf_range(158.,220.)
var tempo := 0.
var impacto := -1.
var saltos := 0
var piso := 0.
const GRAVIDADE := 1060.

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var corpo := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = 12
	corpo.shape = forma
	add_child(corpo)
	texture_filter = TEXTURE_FILTER_LINEAR

func _physics_process(delta: float) -> void:
	if not is_instance_valid(dono):
		queue_free()
		return
	tempo += delta
	if saltos<2:
		var batida := move_and_collide(velocity*delta)
		if batida:
			velocity = velocity.bounce(batida.get_normal())*.55
		piso = terreno.altura(position)
		z_as_relative = false
		z_index = roundi(position.y/10.)+1
		altura += (subida-GRAVIDADE*delta*.5)*delta
		subida -= GRAVIDADE*delta
		if altura<=0:
			altura = 0.
			saltos += 1
			impacto = tempo
			velocity *= .33
			subida = -subida*.25 if saltos==1 else 0.
	if saltos==2:
		var alvo: Besouro
		var distancia := INF
		var jogadores := equipe.get_children() if is_instance_valid(equipe) else [dono]
		for placa in jogadores:
			var j: Besouro = placa.get("jogador") if is_instance_valid(equipe) else placa
			if not is_instance_valid(j) or j.vida<=0:
				continue
			var d := global_position.distance_squared_to(j.global_position)
			if d<distancia:
				distancia=d
				alvo=j
		if is_instance_valid(alvo):
			if distancia<=240.*240.:
				velocity = velocity.move_toward((alvo.global_position-global_position).normalized()*420.,1100.*delta)
				global_position += velocity*delta
				piso = terreno.altura(position)
				z_as_relative = false
				z_index = roundi(position.y/10.)+1
			if distancia<=44.*44.:
				set_physics_process(false)
				recolhida.emit(alvo)
				queue_free()
				return
	queue_redraw()

func _draw() -> void:
	var base := Vector2(0,-piso)
	var tempo_impacto := tempo-impacto
	var pulso := sin(tempo*3.6)
	var pressao := .035*pulso
	if impacto>=0:
		pressao += (.46 if saltos==1 else .28)*exp(-tempo_impacto*9.)*cos(tempo_impacto*29.)
	else:
		pressao -= absf(subida)*.00068
	var largura := 1.+pressao
	var h := 1./largura
	var r := clampf(altura/80.,0.,1.)
	draw_set_transform(base,0.,Vector2(1.-r*.35,.32))
	draw_circle(Vector2.ZERO,17,Color("240e1d",.62-r*.3),true,-1,true)
	if marca.a>0:
		draw_arc(Vector2.ZERO,17,0.,TAU,32,marca,3.,true)
	draw_set_transform(base-Vector2(0,altura),0.,Vector2(largura,h))
	# A borda de baixo fica apoiada no piso durante a oscilação.
	var forma := PackedVector2Array()
	var cores := PackedColorArray()
	for i in 40:
		var a := TAU*i/40.
		var y := sin(a)
		var ponta := maxf(0.,-y)
		forma.append(Vector2(cos(a)*(13.+3.*y)+ponta*2.,-11.+11.*y-pow(ponta,7.)*(3.+7.*r)))
		cores.append(Color("ffdf65").lerp(Color("ce610d"),(1.+y)*.5))
	draw_colored_polygon(forma,Color("51202b"))
	draw_polyline(forma+PackedVector2Array([forma[0]]),Color("411726"),4.,true)
	draw_polygon(forma,cores)
	draw_polyline(forma+PackedVector2Array([forma[0]]),Color("ffbf4e"),1.3,true)
	draw_arc(Vector2(0,-15),11.,.72,2.43,16,Color("ffdf49"),3.,true)
	draw_arc(Vector2(2,-9),10.,3.38,4.32,12,Color("fff5be"),3.2,true)
	draw_circle(Vector2(-9,-9),1.6,Color.WHITE,true,-1,true)
	draw_circle(Vector2(6,-10),2.,Color("ffdd64"),true,-1,true)
	var flash := pow(maxf(0.,sin(tempo*2.7)),8.)
	var p := Vector2(8,-17)
	for dir in [Vector2.RIGHT,Vector2.UP]:
		draw_line(p-dir*6.*flash,p+dir*6.*flash,Color("fffbd7",flash),2.,true)
	if saltos==1:
		var f := minf(1.,tempo_impacto/.17)
		for lado in [-1,1]:
			draw_circle(Vector2(lado*(11.+8.*f),-4.-12.*sin(PI*f)),3.*(1.-f),Color("ffca47"),true,-1,true)
