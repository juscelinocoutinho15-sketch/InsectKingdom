extends Node2D
## A posição do nó coincide com os pés em todas as poses.
const CENTROS := [220, 566, 913, 1259]
const PES := [310, 672, 1034]
# As poses 7 e 8 têm a mão quase na mesma altura, com a palma em ângulos
# diferentes. Uma serve para a subida e a outra para a volta.
const SUBIDA := [0,1,2,3,4,5,6,7,9,10,11]
const DESCIDA := [0,1,2,3,4,5,6,8,9,10,11]
const TEMPOS := [0.080,0.063,0.057,0.055,0.046,0.047,0.051,0.057,0.065,0.082]
var quadro := 0
var passo := 0
var alvo := 0
var espera := 0.0
var perto := false
var saudando := false
var tempo := 0.0
var atencao := 0.0
@onready var corpo: Sprite2D = $Corpo
@onready var lentes := corpo.material as ShaderMaterial


func _draw() -> void:
	draw_set_transform(Vector2(0,-3),0,Vector2(1,0.21))
	draw_circle(Vector2.ZERO,39,Color("1e0c2290"),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	_asa(-1,Vector2(-12,-98),0.0)
	_asa(1,Vector2(6,-96),0.23)
	_antena(-1,Vector2(-5,-125),0.0)
	_antena(1,Vector2(14,-125),1.6)


func _abertura(t: float) -> float:
	# Oscilação curta entre aberturas um pouco mais marcadas.
	var pulso := pow(0.5 + 0.5*cos(t*1.63),4.0)
	return 0.035*sin(t*3.1) + 0.017*sin(t*5.2) + 0.104*pulso


func _asa(lado: int, raiz: Vector2, atraso: float) -> void:
	# A membrana fica atrás do casco e do jaleco. A ponta acompanha
	# o movimento da articulação com um pequeno atraso.
	var t := tempo-atraso
	var longa := lado < 0
	var comprimento := 78.0 if longa else 71.0
	var angulo := (0.425 if longa else 0.32) + _abertura(t)
	var flexao := (_abertura(t-0.14)-_abertura(t))*comprimento
	draw_set_transform(raiz,-lado*angulo,Vector2(lado,1))
	var fora := PackedVector2Array()
	var dentro := PackedVector2Array()
	var cores := PackedColorArray()
	for i in 21:
		var u := i/20.0
		var eixo := Vector2(flexao*u*u,u*comprimento)
		var largura := sqrt(maxf(0.0,4*u*(1-u)))
		fora.append(eixo+Vector2(11.0*largura,0))
		dentro.append(eixo-Vector2(14.0*largura,0))
		cores.append(Color("71351f").lerp(Color("e8a35b"),u))
	var contorno := fora.duplicate()
	for i in range(19,0,-1):
		contorno.append(dentro[i])
		cores.append(Color("512337").lerp(Color("b96539"),i/20.0))
	draw_polygon(contorno,cores)
	contorno.append(fora[0])
	draw_polyline(contorno,Color("311327"),2.1,true)
	draw_polyline(fora.slice(4,19),Color("ffcb8085"),0.95,true)
	for i in [11,15,18]:
		draw_line(dentro[3],fora[i],Color("542029b5"),1.15,true)
	draw_line(dentro[3],fora[20],Color("5c2731"),1.25,true)
	draw_set_transform(Vector2.ZERO)


func _antena(lado: int, raiz: Vector2, fase: float) -> void:
	# Segmentos de comprimento constante. A oscilação chega às pontas
	# com atraso e cada antena reage no seu próprio ritmo.
	var pontos := PackedVector2Array([raiz])
	for i in 16:
		var u := float(i)/15
		var t := tempo - u*0.22
		var balanco := 0.14*sin(t*2.55+fase) + 0.08*sin(t*4.1+fase*2)
		var curva := 1.09 + 0.44*atencao + balanco - u*(1.74+0.12*sin(t*3.3+fase))
		pontos.append(pontos[-1] + Vector2(lado*cos(curva),-sin(curva))*4.1)
	draw_polyline(pontos,Color("301420"),3.8,true)
	draw_polyline(pontos,Color("a75b32"),2.0,true)
	for i in range(1,15,2):
		draw_line(pontos[i]+Vector2.UP*0.55,pontos[i+1]+Vector2.UP*0.55,Color("edac68"),0.85,true)


func mostrar(indice: int) -> void:
	quadro = indice
	var linha := indice / 4
	# A arte do corpo vai do topo da cabeça até a margem sob os pés.
	corpo.region_rect = Rect2(CENTROS[indice % 4]-150,PES[linha]-257,300,267)
	if lentes:
		lentes.set_shader_parameter("origem",corpo.region_rect.position)
	corpo.position.y = -123.5*corpo.scale.y


func observar(posicao: Vector2, delta: float) -> void:
	var distancia := to_local(posicao).length()
	if not perto and distancia < 230:
		perto = true
		if not saudando:
			saudando = true
			alvo = 10
			espera = 0.0
	elif distancia > 310:
		perto = false
	tempo += delta
	if lentes:
		lentes.set_shader_parameter("angulo",fmod(tempo * TAU / 6.0,TAU))
	atencao = lerpf(atencao,1.0 if saudando and alvo > 0 else 0.0,1.0-exp(-4.5*delta))
	queue_redraw()
	if not saudando:
		return
	espera -= delta
	while espera <= 0:
		if passo == alvo:
			alvo = 0
		var subindo := passo < alvo
		passo += 1 if subindo else -1
		mostrar(SUBIDA[passo] if subindo else DESCIDA[passo])
		var intervalo: float = TEMPOS[passo-1 if subindo else passo]
		espera += intervalo * (1.0 if subindo else 1.12)
		if passo == alvo:
			if alvo == 0:
				saudando = false
				return
			else:
				espera += 0.34
