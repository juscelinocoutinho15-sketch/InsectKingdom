extends Node2D
# Mechas de gel em coordenadas locais da cabeça, do topo para as pontas.
# Cada par indica o extremo da mecha e a direção de sua curva.
const MECHAS := [
	[[-57,-32,-26],[35,-53,23]],
	[[-113,-38,-20],[43,-10,21]],
	[[65,-64,8],[-41,-3,-29]],
	[[-55,-59,-5],[106,-18,31]],
	[[108,-42,49],[-57,-6,-32]],
	[[54,-67,4],[-60,-6,-28]],
	[[109,-43,24],[-107,-27,-31]],
	[[-96,-57,-11],[72,-22,33]],
	[[-101,-55,-26],[101,-23,37]],
	[[-57,-67,-9],[70,-28,24]]
]
var tipo: int
var tinta: Color
var tempo := 0.0
var impulso := 0.0

func _process(delta: float) -> void:
	tempo += delta
	queue_redraw()

func _draw() -> void:
	var oscilacao := sin(tempo*3.5+tipo)*8+sin(tempo*5.2)*3
	var borda := tinta.darkened(0.72).lerp(Color("310e32"),0.48)
	for m in MECHAS[tipo]:
		var dir := signf(m[0])
		var a := Vector2(0,48)
		var b := Vector2(m[0]+oscilacao,m[1]+impulso+4*sin(tempo*3+dir))
		var curva := PackedVector2Array()
		for i in 13:
			curva.append(a.bezier_interpolate(Vector2(m[2],-21),b-Vector2(28*dir,2),b,i/12.0))
		for i in range(1,13):
			curva.append(b.bezier_interpolate(b+Vector2(49*dir,0),Vector2(dir*74,7),Vector2(dir*81,58),i/12.0))
		var cores := PackedColorArray()
		for p in curva:
			var c := tinta.darkened(0.22).lerp(tinta.lightened(0.42),smoothstep(57,-48,p.y))
			c.a = 1.0-smoothstep(21,48,p.y)
			cores.append(c)
		draw_polygon(curva,cores)
		draw_polyline(curva.slice(0,23),borda,8,true)
		draw_line(b+Vector2(-14*dir,12),b+Vector2(-28*dir,18),Color("fffde1ce"),6,true)
	if tipo in [2,3,7,9]:
		var lado := 1 if tipo in [2,7] else -1
		var gota := Vector2(lado*78,42+8*sin(tempo*2.8))
		draw_line(gota-Vector2(0,22),gota,tinta.darkened(0.18),13,true)
		draw_circle(gota,12,borda,true,-1,true)
		draw_circle(gota,8,tinta,true,-1,true)
		draw_circle(gota-Vector2(3,3),3,Color.WHITE)
	if tipo in [1,5,6,8]:
		var inicio := Vector2(-9,23)
		var ponta := Vector2(-65+oscilacao,-55+impulso)
		var fio := PackedVector2Array()
		for i in 25:
			fio.append(inicio.bezier_interpolate(Vector2(-37,-79),ponta+Vector2(-64,-30),ponta,i/24.0))
		if tipo==5:
			for i in 24:
				fio.append(ponta+Vector2(0,-16)+Vector2.from_angle(PI*0.5-i*0.23)*16)
		draw_polyline(fio,borda,6,true)
