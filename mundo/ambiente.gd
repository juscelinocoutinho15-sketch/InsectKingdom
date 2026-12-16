extends Node2D
signal som(evento: String, origem: Vector2)
## Coordenadas da ilustração original. Herda posição, escala e profundidade do mapa.

const MEL := Color("ffb133")
const MENTA := Color("75ffbd")
const ROSA := Color("ff72ef")
const GELO := Color("8bdeff")
const LAMPIOES := [Vector2(120,255), Vector2(818,122), Vector2(1640,198), Vector2(1445,485)]
const FUNGOS := [Vector2(283,105), Vector2(350,224), Vector2(102,468),
	Vector2(296,515), Vector2(1833,595), Vector2(2042,235)]
const ROTAS := [Vector2(211,110), Vector2(414,380), Vector2(790,255),
	Vector2(1103,412), Vector2(1496,300), Vector2(1815,442), Vector2(1975,290)]
const CIRCUITO := [Vector2(1599,55), Vector2(1616,77), Vector2(1638,77),
	Vector2(1659,77), Vector2(1675,55), Vector2(1659,77), Vector2(1678,104),
	Vector2(1638,104), Vector2(1597,104), Vector2(1616,77)]

var tempo := 0.0
var _luz: GradientTexture2D
var _desvios: Array[Vector2] = []
var _porta := 0.0


func _ready() -> void:
	_luz = GradientTexture2D.new()
	_luz.width = 128
	_luz.height = 128
	_luz.fill = GradientTexture2D.FILL_RADIAL
	_luz.fill_from = Vector2(0.5,0.5)
	_luz.fill_to = Vector2(1,0.5)
	_luz.gradient = Gradient.new()
	_luz.gradient.offsets = PackedFloat32Array([0.0,0.19,0.48,0.78,1.0])
	_luz.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.76),
		Color(1,1,1,0.32), Color(1,1,1,0.055), Color(1,1,1,0)])
	for origem in ROTAS:
		_desvios.append(Vector2.ZERO)


func _process(delta: float) -> void:
	var anterior := tempo
	tempo += delta
	if floori(anterior*1.2) != floori(tempo*1.2):
		som.emit("mel",to_global(Vector2(273,286)))
	if floori(anterior*0.19) != floori(tempo*0.19):
		som.emit("painel",to_global(Vector2(610,76)))
	for i in 3:
		var periodo := 1.16+i*.27
		if floori(anterior/periodo) != floori(tempo/periodo):
			som.emit("bolha",to_global([Vector2(499,531),Vector2(993,85),Vector2(1654,512)][i]))
	queue_redraw()


func _voo(i: int) -> Vector2:
	var t := tempo * (0.77 + i * 0.062) + i * 3.9
	var amplitude := 45.0 if i == 0 else 120.0
	return ROTAS[i] + Vector2(amplitude * sin(t * 0.68) + 8 * sin(2.2*t),
		amplitude * 0.37 * sin(1.36*t) + 6 * cos(3.7*t))


func observar(pes: Vector2, delta: float) -> void:
	var local := to_local(pes)
	_porta = lerpf(_porta, 1.0 - smoothstep(65.0,195.0,local.distance_to(Vector2(1083,609))), 1.0-exp(-5*delta))
	# O primeiro vaga-lume permanece no terrário fechado.
	for i in range(1, ROTAS.size()):
		var vetor := _voo(i) - local + Vector2(0,48)
		var fuga := 1.0 - smoothstep(22.0,126.0,vetor.length())
		var alvo := Vector2(vetor.x, -absf(vetor.y)-36).normalized() * (fuga * 95)
		_desvios[i] = _desvios[i].lerp(alvo, 1.0-exp(-delta*(6 if fuga>0 else 2)))


func _halo(p: Vector2, raio: float, cor: Color, intensidade: float) -> void:
	draw_texture_rect(_luz,Rect2(p-Vector2.ONE*raio,Vector2.ONE*raio*2),false,Color(cor,intensidade))


func _draw() -> void:
	for i in LAMPIOES.size():
		var p: Vector2 = LAMPIOES[i]
		var t := tempo + i*2.37
		var chama := 0.5 + 0.23*sin(4*t) + 0.17*sin(7.3*t) + 0.1*sin(12.4*t)
		_halo(p, 62+18*chama, MEL, 0.17+0.23*chama)
		_halo(p+Vector2(0,3-4*chama), 16+6*chama, Color("fff394"), 0.45+0.46*chama)
	_tanque(Vector2(953,113), 27, 60, MEL, 0.1)
	_tanque(Vector2(1040,113), 27, 60, MEL, 0.6)
	_tanque(Vector2(478,557), 17, 54, MENTA, 0.3)
	_tanque(Vector2(522,548), 16, 45, MENTA, 0.8)
	_tanque(Vector2(1636,513), 11, 13, MEL, 0.5)
	_tanque(Vector2(1674,530), 7, 21, ROSA, 0.9)
	_mel()
	_instrumentos()
	for i in FUNGOS.size():
		_esporos(FUNGOS[i], i)
	for i in ROTAS.size():
		_vagalume(_voo(i)+_desvios[i],i)
	_vidros()
	_borboleta()


func _borboleta() -> void:
	# Sai da placa com folhas, descreve uma volta e pousa no mesmo ponto.
	var ciclo := fposmod(tempo,8.0)
	var fase := smoothstep(0.8,7.2,ciclo)*TAU
	var voo := smoothstep(0.8,1.6,ciclo)*(1-smoothstep(6.4,7.2,ciclo))
	var pos := Vector2(774,527) + Vector2(97*sin(fase),-57*(1-cos(fase)))
	pos += Vector2(9*sin(3*fase),7*sin(tempo*6.7))*voo
	var abrir := lerpf(0.56+0.24*cos(tempo*3),0.18+0.82*absf(cos(tempo*14)),voo)
	var borda := Color("351435")
	draw_set_transform(pos,0.64*cos(fase)*voo)
	for lado in [-1,1]:
		draw_set_transform(pos,0.64*cos(fase)*voo,Vector2(lado*abrir,1))
		draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(7,-8),Vector2(18,-12),
			Vector2(16,-4),Vector2(10,1),Vector2(12,7),Vector2(8,11),Vector2(3,10),Vector2(0,4)]),borda)
		draw_colored_polygon(PackedVector2Array([Vector2(1,0),Vector2(8,-7),Vector2(15,-9),
			Vector2(13,-4),Vector2(7,0)]),Color("ffad42"))
		draw_circle(Vector2(6,5),3.8,Color("f36546"))
		draw_circle(Vector2(11,-5),1.6,Color("fff4c2"))
		draw_circle(Vector2(7,6),1.4,Color("ffcc56"))
	draw_set_transform(pos,0.64*cos(fase)*voo)
	draw_line(Vector2(0,-4),Vector2(0,6),borda,3.0,true)
	draw_circle(Vector2(0,-4),2,borda)
	for lado in [-1,1]:
		draw_line(Vector2(0,-4),Vector2(4*lado,-9),borda,1,true)
	draw_set_transform(Vector2.ZERO)


func _tanque(base: Vector2, largura: float, altura: float, cor: Color, fase: float) -> void:
	var centro := base - Vector2(0,altura*0.5)
	_halo(centro,altura*0.9,cor,0.15+0.09*sin(tempo*2+fase*9))
	for i in (9 if altura>30 else 4):
		var f := fposmod(tempo*(0.32+0.06*(i%4))+i*0.618+fase,1.0)
		var x := largura*(0.81*sin(i*9.2+fase*21)+0.14*sin(f*8+i))
		var pos := base + Vector2(x,-altura*f)
		var r := (1.1+0.72*(i%4))*(0.7+f*0.4)*minf(1,largura/16)
		var a := smoothstep(0,0.16,f)*(1-smoothstep(0.82,1,f))
		draw_circle(pos,r,Color(cor,0.28*a))
		draw_arc(pos,r,0,TAU,12,Color(Color.WHITE,0.68*a),0.85,true)
		draw_circle(pos-Vector2.ONE*r*0.38,r*0.35,Color(Color.WHITE,a))


func _esporos(origem: Vector2, i: int) -> void:
	var pulso := 0.5+0.5*sin(tempo*1.75+i*4.7)
	_halo(origem,53+pulso*18,ROSA,0.11+0.24*pulso)
	for j in 10:
		var f := fposmod(tempo*(0.18+0.021*(j%4))+j*0.618+i*0.15,1.0)
		var a := sin(PI*f)
		var pos := origem+Vector2(sin(j*13.7+i)*32+f*14*sin(5*f+j),-f*(48+15*(j%4)))
		_halo(pos,7+j%3,ROSA,0.62*a)
		draw_circle(pos,1.0+0.55*(j%3),Color("ffe3fd",0.9*a))


func _mel() -> void:
	for i in 3:
		var f := fposmod(tempo*0.65+i*0.37,1.0)
		var centro := Vector2(233+i*16,244+5*sin(i*4.0))
		draw_set_transform(centro,0,Vector2(1,0.42))
		draw_arc(Vector2.ZERO,2+11*f,0,TAU,20,Color("fff59a",0.83*(1-f)),1.6,true)
	draw_set_transform(Vector2.ZERO)
	var y := fposmod(tempo*1.2,1.0)
	draw_line(Vector2(267,260)+Vector2(3,20)*y,Vector2(269,265)+Vector2(3,20)*y,Color("fff386",sin(PI*y)),2,true)
	_halo(Vector2(246,248),58,MEL,0.22+0.09*sin(tempo*3))


func _instrumentos() -> void:
	var fase := fposmod(tempo*0.19,1.0)
	var x := 542+145*fase
	var brilho := sin(fase*PI)
	draw_rect(Rect2(x-12,40,12,59),Color("ffbe53",0.13*brilho))
	draw_line(Vector2(x,40),Vector2(x,99),Color("fff4bb",0.96*brilho),1.7,true)
	var sinal := fposmod(tempo*2.45,CIRCUITO.size()-1)
	var ponto: Vector2 = CIRCUITO[int(sinal)].lerp(CIRCUITO[int(sinal)+1],fmod(sinal,1.0))
	_halo(ponto,19,MEL,0.92)
	draw_circle(ponto,2.7,Color("fffac7"))
	var alvo := Vector2(1965+21*sin(tempo*1.6),139+6*sin(tempo*3.2))
	draw_colored_polygon(PackedVector2Array([Vector2(1980,115),Vector2(1992,119),
		alvo+Vector2(10,0),alvo-Vector2(10,0)]), Color("ffd671",0.26))
	_halo(alvo,24, MEL,0.85)
	draw_line(alvo-Vector2(9,0),alvo+Vector2(9,0),Color("fff9c5"),2,true)
	for i in 3:
		var ativo := pow(maxf(0.0,cos(tempo*1.6-i*TAU/3)),3)
		_halo(Vector2(1216+48*i,113),30,GELO,0.38*ativo)
		_halo(Vector2(360+22*i,117),15,[ROSA,GELO,ROSA][i],0.54*ativo)
	for p in [Vector2(1009,687),Vector2(1158,687),Vector2(1082,604)]:
		_halo(p,32+26*_porta,MEL,0.2+0.18*sin(tempo*2.5)+0.55*_porta)


func _vagalume(p: Vector2, i: int) -> void:
	var t := tempo+i*1.83
	var pulso := 0.5+0.5*sin(t*3.3+sin(t*1.6))
	var cor := Color("ffe06d") if i%3 else Color("baff91")
	_halo(p,17+pulso*15,cor,0.22+0.46*pulso)
	var lado := 1 if cos((tempo*(0.77+i*0.062)+i*3.9)*0.68)>0 else -1
	var asa := 3+4*absf(sin(tempo*22+i))
	for s in [-1,1]:
		var ponta := p+Vector2(3*lado+s*3.5,-asa)
		draw_line(p+Vector2(lado*2,0),ponta,Color("fffcca99"),2.6,true)
	draw_circle(p+Vector2(lado*4,0),2.5,Color("452344"))
	draw_circle(p,2.6,cor.lerp(Color.WHITE,pulso))


func _vidros() -> void:
	for i in 4:
		var inicio: float = [340,662,1215,1558][i]
		var fim: float = [599,834,1494,1816][i]
		var fase := fposmod(tempo*0.095+i*0.32,1.0)
		var x := lerpf(inicio,fim-35,fase)
		draw_line(Vector2(x,685),Vector2(x+34,645),Color("cefeff",0.29*sin(fase*PI)),4,true)
		for j in 3:
			var t := tempo*0.30+i*2.1-j*0.17
			var pos := Vector2(lerpf(inicio,fim,0.5+0.47*sin(t)),684+2*sin(tempo*3+i+j))
			_formiga(pos,1 if cos(t)>0 else -1,t*36)


func _formiga(p: Vector2, lado: int, fase: float) -> void:
	var tinta := Color("362143cd")
	for i in 3:
		var base := p+Vector2(i*2-2,0)
		draw_line(base,base+Vector2((i-1)*3+sin(fase+i*PI)*2,4),tinta,1.2,true)
	draw_circle(p-Vector2(4*lado,1),3.4,tinta)
	draw_circle(p,2.3,tinta)
	draw_circle(p+Vector2(4*lado,-1),2.6,tinta)
	draw_line(p+Vector2(5*lado,-2),p+Vector2(8*lado,-5),tinta,1,true)
