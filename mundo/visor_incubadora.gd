extends Node2D

const FONTE := preload("res://interface/fontes/OpenSans-ExtraBold.tres")
var segundos := -1

func atualizar(restante: int) -> void:
	if restante != segundos:
		segundos = restante
		queue_redraw()

# Aro chanfrado, com luz no topo e sombra na parte inferior.
func _aro(x: float, y: float, h: float, corte: float, luz: Color, sombra: Color) -> void:
	var a := y-h
	var b := y+h
	var pontos := PackedVector2Array([
		Vector2(-x+corte,a),Vector2(x-corte,a),Vector2(x,a+corte),Vector2(x,b-corte),
		Vector2(x-corte,b),Vector2(-x+corte,b),Vector2(-x,b-corte),Vector2(-x,a+corte)])
	var cores := PackedColorArray()
	for p in pontos:
		cores.append(luz.lerp(sombra,(p.y-a)/(2*h)))
	draw_polygon(pontos,cores)
	pontos.append(pontos[0])
	draw_polyline(pontos,Color(sombra,0.52),0.8,true)

func _draw() -> void:
	var livre := segundos < 0
	_aro(35,2,12,6,Color("210e29a0"),Color("18092570"))
	_aro(34,0,12,5,Color("30142b"),Color("170d23"))
	_aro(32.6,0,11,5,Color("ab6578"),Color("391631"))
	_aro(32,0.6,10,5,Color("66324c"),Color("30132e"))
	_aro(27,0,10,4,Color("301129"),Color("af5b42"))
	_aro(26,-0.4,9.3,3.5,Color("39152b"),Color("572130"))
	_aro(24.5,0,8.4,3,Color("a05632") if livre else Color("ff9635"),
		Color("e3984b") if livre else Color("ffe583"))
	draw_line(Vector2(-21,-7.6),Vector2(21,-7.6),Color("fff1a69a"),1.1,true)
	for lado in [-1,1]:
		var p := Vector2(lado*29.5,0)
		draw_circle(p,2,Color("2c122b"),true,-1,true)
		draw_circle(p,1.3,Color("c7784d"),true,-1,true)
		draw_circle(p-Vector2(0.4,0.5),0.7,Color("ffe395"),true,-1,true)
	var texto := "--:--" if livre else "%02d:%02d" % [mini(99,segundos/60),segundos%60]
	draw_string(FONTE,Vector2(-24,5),texto,HORIZONTAL_ALIGNMENT_CENTER,48,15,Color("682d27") if livre else Color("47172a"))
