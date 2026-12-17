extends Node2D

const ESCRITA := [0,1,2,3,2,3,2,3,2,1,0]
const DURACOES := [2.5,0.10,0.16,0.24,0.13,0.19,0.3,0.22,0.16,0.12,1.65]
var tempo := 0.0
var passo := 0
var restante := 1.4
@onready var corpo: Sprite2D = $Corpo

func _process(delta: float) -> void:
	tempo += delta
	restante -= delta
	while restante <= 0:
		passo = (passo+1)%ESCRITA.size()
		restante += DURACOES[passo]
		corpo.frame = ESCRITA[passo]
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0,-3),0,Vector2(1,0.21))
	draw_circle(Vector2.ZERO,38,Color("200c2390"),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	for lado in [-1,1]:
		var fase: float = tempo*2.15 + lado*0.65
		var raiz := Vector2(-5+lado*9,-122)
		var pontos := PackedVector2Array([raiz])
		for i in 16:
			var u := i/15.0
			var angulo := 1.18-1.6*u+sin(fase-u*0.6)*0.17+0.075*sin(tempo*4.2+lado)
			pontos.append(pontos[-1]+Vector2(lado*cos(angulo),-sin(angulo))*3.7)
		draw_polyline(pontos,Color("311222"),3.6,true)
		draw_polyline(pontos,Color("cd7742"),1.7,true)
		for j in range(1,15,2):
			draw_line(pontos[j],pontos[j+1],Color("ffcb85"),1.1,true)
