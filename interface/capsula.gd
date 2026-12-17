extends Control

const ARTE := preload("res://arte/incubadoras.jpeg")
# Contorno da primeira cápsula na pintura do laboratório.
const VIDRO := [
	Vector2(723,36),Vector2(726,27),Vector2(731,21),Vector2(741,16),
	Vector2(752,14),Vector2(768,14),Vector2(780,16),Vector2(789,20),
	Vector2(795,28),Vector2(798,35),Vector2(798,45),Vector2(795,50),
	Vector2(795,113),Vector2(798,121),Vector2(796,126),Vector2(781,133),
	Vector2(760,136),Vector2(741,134),Vector2(724,127),Vector2(723,122),
	Vector2(726,114),Vector2(726,50),Vector2(723,45)
]
var tempo := 0.0
var ovo: TextureRect
var reflexos := Control.new()
var pronta := false

func iniciar(pets, i: int) -> void:
	custom_minimum_size = Vector2(224,270)
	mouse_filter = MOUSE_FILTER_IGNORE
	tempo = i*1.73
	pronta = pets.nascidos[i]>=0
	if pets.slots[i]>=0:
		ovo = TextureRect.new()
		ovo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ovo.size = Vector2.ONE*173
		ovo.pivot_offset = ovo.size/2
		ovo.mouse_filter = MOUSE_FILTER_IGNORE
		pets.pintar(ovo,pets.slots[i],-1)
		ovo.material.set_shader_parameter("imerso",true)
		ovo.material.set_shader_parameter("eclodido",pronta)
		add_child(ovo)
	add_child(reflexos)
	reflexos.mouse_filter = MOUSE_FILTER_IGNORE
	reflexos.draw.connect(_bolhas)

func _process(delta: float) -> void:
	tempo += delta
	if ovo:
		ovo.position = size/2-ovo.pivot_offset+Vector2(-5,21+5*sin(tempo*1.6))
		ovo.rotation = 0.08*sin(tempo*1.2)
	reflexos.queue_redraw()

func _draw() -> void:
	var centro := size/2
	for i in 22:
		draw_circle(centro,116-4*i,Color("ffad3604"))
	draw_set_transform(centro+Vector2(0,112),0,Vector2(1,0.18))
	draw_circle(Vector2.ZERO,85,Color("10091fb5"),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	var pontos := PackedVector2Array()
	var uv := PackedVector2Array()
	for p in VIDRO:
		pontos.append(centro+(p-Vector2(760,75))*1.94)
		uv.append(p/ARTE.get_size())
	draw_polygon(pontos,PackedColorArray([Color.WHITE]),uv,ARTE)
	pontos.append(pontos[0])
	draw_polyline(pontos,Color("250f2da0"),1.8,true)

func _bolhas() -> void:
	var centro := size/2
	for j in 9:
		var f := fposmod(tempo*(0.21+0.035*(j%4))+j*0.618,1.0)
		var p := centro+Vector2(48*sin(j*7.2)+5*cos(f*7+j),86-115*f)
		var r := 1.9+j%4
		var a := smoothstep(0,0.16,f)*(1-smoothstep(0.78,1,f))
		reflexos.draw_arc(p,r,0,TAU,16,Color(1,0.94,0.73,0.68*a),1.3,true)
		reflexos.draw_circle(p-Vector2.ONE*r*0.42,r*0.35,Color(Color.WHITE,a))
	for j in 5:
		var p := centro+Vector2([-89,89,-81,83,94][j],[-55,44,81,-90,-16][j])
		var r := (5+2*(j%2))*(0.62+0.38*sin(tempo*2.4+j*4))
		var brilho := Color("87ffdc") if pronta else Color("ffda8c")
		reflexos.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r*1.5),p+Vector2(r*0.24,-r*0.25),
			p+Vector2(r,0),p+Vector2(r*0.24,r*0.25),p+Vector2(0,r*1.5),p+Vector2(-r*0.24,r*0.25),
			p-Vector2(r,0),p-Vector2(r*0.24,r*0.25)]),brilho)
