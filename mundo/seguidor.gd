extends Node2D
# Percorre a trilha real dos pés, inclusive nas curvas em volta dos móveis.
var trilha: Array[Vector2] = []
var desvio := Vector2.INF
const CORPO := Rect2(-58,-103,116,175)
const CANTOS := [Vector2(-65,-110),Vector2(65,-110),Vector2(65,79),Vector2(-65,79)]
var distancia := 0.0
var fase := 0.0
var acao := 0.0
var tempo := 0.0
var corpo := Sprite2D.new()
var elevacao := 0.0:
	set(valor):
		corpo.position.y += elevacao-valor
		elevacao = valor
var repouso: Texture2D
var salto: Texture2D
var cor: Color
var pouso: Texture2D
var piscada: Texture2D
var ordem_pet: int
var humor: int

var rastro: Array = []
var estado := "repouso"

func iniciar(pets, id: int, ordem: int, jogador: CharacterBody2D) -> void:
	add_child(corpo)
	pets.pintar(corpo,pets.cores[id],pets.humores[id])
	humor = pets.humores[id]
	pets.Acessorios.aplicar(corpo,pets.visual(id),humor)
	ordem_pet = ordem
	pouso = pets.gesto(pets.humores[id],false)
	piscada = pets.gesto(pets.humores[id],true)
	corpo.scale = Vector2.ONE*0.113
	repouso = corpo.texture
	salto = pets.textura(pets.humores[id],true)
	cor = Color(pets.CORES[pets.cores[id]])
	distancia = 81.0+ordem*74.0
	tempo = ordem*1.1
	_posicionar(jogador)
	corpo.position.y = -23

func _posicionar(jogador: CharacterBody2D) -> void:
	var inicio := jogador.global_position
	trilha.clear()
	desvio = Vector2.INF
	for direcao in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
		var trecho: Vector2 = direcao*distancia
		if not jogador.test_move(jogador.global_transform,trecho):
			trilha.append(inicio+trecho)
			break
	trilha.append(inicio)
	global_position = trilha[0]

func habilidade() -> void:
	acao = 0.72

func _livre(p: Vector2, pes: Vector2, outros: Array) -> bool:
	var d := p-pes
	if absf(d.x)<58 and d.y>-103 and d.y<72:
		return false
	for outro in outros:
		if p.distance_to(outro)<59:
			return false
	return true

# Quando o destino cai dentro do jogador ou do outro slime, procurar
# uma vaga próxima do destino, em vez de parar no lugar atual.
func _vaga(jogador: CharacterBody2D, alvo: Vector2, outros: Array) -> Vector2:
	var pes := jogador.global_position
	if _livre(alvo,pes,outros):
		return alvo
	if global_position.distance_to(alvo)<95 and _livre(global_position,pes,outros):
		return global_position
	var melhor := INF
	var vaga := alvo
	for i in 16:
		var dir := Vector2.from_angle(i*TAU/16)
		for raio in [78,124,164]:
			var p: Vector2 = pes+dir*raio
			var custo := p.distance_to(alvo)+0.65*p.distance_to(global_position)
			if custo<melhor and _livre(p,pes,outros) and not jogador.test_move(jogador.global_transform,p-pes):
				melhor = custo
				vaga = p
	return vaga

func _contornar(jogador: CharacterBody2D, destino: Vector2) -> Vector2:
	var inicio := jogador.global_transform.translated(global_position-jogador.global_position)
	var trecho := destino-global_position
	if trecho.is_zero_approx() or not jogador.test_move(inicio,trecho):
		desvio = Vector2.INF
		return destino
	if desvio.is_finite() and global_position.distance_to(desvio)>4:
		return desvio
	# Testa os dois segmentos do desvio para sair de trás de um móvel.
	desvio = Vector2.INF
	var melhor := INF
	for raio in [54,100,165,250,370]:
		for i in 24:
			var passo: Vector2 = Vector2.from_angle(TAU*i/24)*raio
			var resto := trecho-passo
			var custo: float = raio+resto.length()
			if custo>=melhor or jogador.test_move(inicio,passo):
				continue
			if not jogador.test_move(inicio.translated(passo),resto):
				desvio = global_position+passo
				melhor = custo
		if desvio.is_finite():
			return desvio
	return destino

func _invasao(p: Vector2, pes: Vector2, outros: Array) -> float:
	var d := p-pes
	var valor := maxf(0,minf(58-absf(d.x),minf(d.y+103,72-d.y)))
	for outro in outros:
		valor += maxf(0,59-p.distance_to(outro))
	return valor

# Calcula a volta em coordenadas do besouro. Os cantos acompanham o jogador
# mesmo quando o caminho mais curto para a trilha atravessa o corpo dele.
func _cruza(a: Vector2, b: Vector2) -> Variant:
	return AABB(Vector3(-58,-103,-1),Vector3(116,175,2)).intersects_segment(Vector3(a.x,a.y,0),Vector3(b.x,b.y,0))

func _volta(pes: Vector2, alvo: Vector2) -> Vector2:
	var origem := global_position-pes
	var fim := alvo-pes
	if _cruza(origem,fim)==null or CORPO.has_point(fim):
		return alvo
	var fora := origem.clamp(CORPO.position,CORPO.end)
	if fora==origem:
		var menor := minf(minf(origem.x+58,58-origem.x),minf(origem.y+103,72-origem.y))
		if menor==origem.x+58:
			origem.x = -59
		elif menor==58-origem.x:
			origem.x = 59
		elif menor==origem.y+103:
			origem.y = -104
		else:
			origem.y = 73
	var melhor := INF
	var ponto := alvo
	for a in CANTOS:
		if _cruza(origem,a)!=null:
			continue
		for b in CANTOS:
			if _cruza(b,fim)!=null or _cruza(a,b)!=null:
				continue
			var custo: float = origem.distance_to(a)+a.distance_to(b)+fim.distance_to(b)
			if custo<melhor:
				melhor = custo
				ponto = pes+a
	return ponto

func _separar(jogador: CharacterBody2D, alvo: Vector2, outros: Array, delta: float) -> Vector2:
	var pes := jogador.global_position
	var limite := 610.0*delta
	var inicio := jogador.global_transform.translated(global_position-pes)
	var passo := global_position.move_toward(alvo,limite)-global_position
	if _livre(global_position+passo,pes,outros) and not jogador.test_move(inicio,passo):
		return global_position+passo
	# Contorna os pés em passos curtos. Os dois companheiros preferem lados opostos.
	var ponto := global_position
	var melhor := INF
	var lado := -1 if ordem_pet==0 else 1
	var invasao := _invasao(global_position,pes,outros)
	var tangente := (global_position-pes).orthogonal().normalized()*lado
	for i in 24:
		var direcao := Vector2.from_angle(TAU*i/24)
		var vetor := direcao*limite
		var p := global_position+vetor
		var nova := _invasao(p,pes,outros)
		if nova>0 and nova>=invasao:
			continue
		var custo := nova*10+p.distance_to(alvo)-direcao.dot(tangente)*limite*0.65
		if custo<melhor and not jogador.test_move(inicio,vetor):
			melhor = custo
			ponto = p
	if _livre(global_position,pes,outros) and global_position.distance_to(alvo)<melhor:
		return global_position
	return ponto

func seguir(jogador: CharacterBody2D, delta: float, outros: Array) -> void:
	var pes := jogador.global_position
	tempo += delta
	if pes.distance_to(trilha.back())>130:
		_posicionar(jogador)

		rastro.clear()
	if pes.distance_to(trilha.back())>=1:
		trilha.append(pes)
	var restante := distancia
	var destino: Vector2 = trilha[0]
	for i in range(trilha.size()-1,0,-1):
		var trecho := trilha[i].distance_to(trilha[i-1])
		if restante<=trecho:
			destino = trilha[i].move_toward(trilha[i-1],restante)
			for j in i-1:
				trilha.pop_front()
			break
		restante -= trecho
	if not _livre(destino,pes,[]) and destino.distance_to(pes)>70:
		var dir := pes.direction_to(destino)
		var afastado := pes+dir*minf(110.0,62.0/maxf(absf(dir.x),0.01))
		if not jogador.test_move(jogador.global_transform,afastado-pes):
			destino = afastado
	if not outros.is_empty() and destino.distance_to(pes)>145 and not _livre(destino,pes,outros):
		var atras := pes+pes.direction_to(destino)*182
		if not jogador.test_move(jogador.global_transform,atras-pes):
			destino = atras
	destino = _vaga(jogador,destino,outros)
	destino = _contornar(jogador,destino)
	destino = _volta(pes,destino)
	destino = _separar(jogador,destino,outros,delta)
	var deslocamento := global_position.distance_to(destino)
	var partida := global_position
	global_position = destino
	
	acao = maxf(0,acao-delta)
	var altura := 0.0
	var pose := repouso
	if deslocamento>0.1 or fase>0:
		estado = "movimento"
		var antes := fase
		var duracao := 0.49 + 0.055*ordem_pet + 0.014*sin(tempo*1.6)
		fase = minf(1.0,fase+delta/duracao)
		if antes<0.14 and fase>=0.14:
			rastro.append([partida-Vector2(0,elevacao),tempo])
		var voo := clampf((fase-0.14)/0.72,0,1)
		altura = (19+2*ordem_pet)*4*voo*(1-voo)
		if fase<0.12 or (fase>0.87 and fase<0.98):
			pose = pouso
		elif fase>0.22 and fase<0.77:
			pose = salto
		if fase>=1:
			fase = 0
	else:
		estado = "repouso"
		var ciclo := fposmod(tempo,5.8)
		if (ciclo>1.85 and ciclo<2.0) or (ciclo>5.02 and ciclo<5.15):
			pose = piscada
	if acao>0:
		estado = "habilidade"
		var u := acao/0.72
		altura = maxf(altura,34*4*u*(1-u))
		pose = salto if altura>6 else pouso
	while not rastro.is_empty() and tempo-rastro[0][1]>1.25:
		rastro.pop_front()
	corpo.texture = pose
	corpo.material.set_shader_parameter("passo_quadro",516.0 if pose==salto else 512.0)
	corpo.material.set_shader_parameter("margem_quadro",2.0 if pose==salto else 0.0)
	var extra := pose==pouso or pose==piscada
	var fator := 0.166 if extra else 0.113
	corpo.scale = Vector2.ONE*fator
	corpo.position.y = -(24.5 if extra else 23.0)-altura-elevacao
	var visual: int = corpo.get_meta("visual",0)
	if visual:
		var quadro := 2 if pose==pouso else (3 if pose==piscada else (1 if pose==salto else 0))
		preload("res://mundo/acessorios.gd").posicionar(corpo,visual,humor,512.0*0.113/fator,quadro)
	corpo.material.set_shader_parameter("parado",pose==repouso)
	corpo.material.set_shader_parameter("olhar",Vector2(14*tanh(4*sin(tempo*1.65)),4*sin(tempo*2.43)))
	corpo.material.set_shader_parameter("sorriso",10*sin(tempo*3.0)+5*sin(tempo*4.8))
	corpo.material.set_shader_parameter("brilho",0.41*sin(PI*acao/0.72))
	queue_redraw()

func _draw() -> void:
	for marca in rastro:
		var vida: float = 1.0-(tempo-marca[1])/1.25
		var pos: Vector2 = marca[0]-global_position
		draw_set_transform(pos,0,Vector2(1,0.32)*sqrt(vida))
		draw_circle(Vector2.ZERO,18,Color(cor,0.63*vida),true,-1,true)
		draw_circle(Vector2(18,6),6,Color(cor,0.54*vida),true,-1,true)
		draw_circle(Vector2(-22,-7),4,Color(cor,0.54*vida),true,-1,true)
		draw_arc(Vector2.ZERO,13,3.3,4.6,10,Color(Color.WHITE,0.76*vida),2,true)
	draw_set_transform(Vector2(0,-elevacao),0,Vector2(1,0.26))
	draw_circle(Vector2.ZERO,21,Color("180b2299"),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	if acao>0:
		for i in 7:
			var p := corpo.position+Vector2.from_angle(TAU*i/7)*(27+28*(1-acao/0.72))
			var r := 5*sin(PI*acao/0.72)
			draw_line(p-Vector2.UP*r,p+Vector2.UP*r,cor,2,true)
			draw_line(p-Vector2.RIGHT*r,p+Vector2.RIGHT*r,Color.WHITE,1.5,true)
