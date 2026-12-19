extends Control
## Aviso local entregue uma vez ao entrar na Sala especial.

const FONTE := preload("res://interface/fontes/OpenSans-ExtraBold.tres")
const TINTA := Color("1b1028")
const OURO := Color("ffd078")
const Pets := preload("res://mundo/pets.gd")
const DURACAO := 8.0
var tempo := 0.0
var cor_ovo := Color("76d66a")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 500
	hide()

func mostrar(id_cor: int) -> void:
	tempo = 0.0
	cor_ovo = Color(Pets.CORES[clampi(id_cor,0,Pets.CORES.size()-1)])
	show()
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	tempo += delta
	if tempo >= DURACAO:
		hide()
		return
	queue_redraw()

func _texto(texto: String, pos: Vector2, tamanho: int, cor: Color, largura: float) -> void:
	draw_string_outline(FONTE,pos,texto,HORIZONTAL_ALIGNMENT_CENTER,largura,tamanho,7,TINTA)
	draw_string(FONTE,pos,texto,HORIZONTAL_ALIGNMENT_CENTER,largura,tamanho,cor)

func _elipse(centro: Vector2, raios: Vector2, cor: Color) -> void:
	var pontos := PackedVector2Array()
	for i in 32:
		var a := TAU*float(i)/32.0
		pontos.append(centro+Vector2(cos(a)*raios.x,sin(a)*raios.y))
	draw_colored_polygon(pontos,cor)

func _ovo(centro: Vector2, escala: float, brilho: float) -> void:
	_elipse(centro+Vector2(0,57)*escala,Vector2(72,16)*escala,Color("10091c88"))
	var forma := PackedVector2Array()
	for i in 40:
		var a := TAU*float(i)/40.0
		var y := -72.0*cos(a)
		var x := 47.0*sin(a)*(0.84+0.16*cos(a))
		forma.append(centro+Vector2(x,y)*escala)
	draw_colored_polygon(forma,Color("392044"))
	var interna := PackedVector2Array()
	for p in forma:
		interna.append(centro+(p-centro)*0.91+Vector2(0,1)*escala)
	draw_colored_polygon(interna,cor_ovo.darkened(0.13).lerp(Color.WHITE,brilho*0.12))
	draw_arc(centro,52*escala,PI*1.08,PI*1.83,32,Color(1,0.92,0.72,0.88),5*escala,true)
	_elipse(centro+Vector2(-15,-31)*escala,Vector2(9,17)*escala,Color(1,0.98,0.85,0.7))
	for i in 5:
		var a := float(i)*2.4+0.4
		var p := centro+Vector2(25*sin(a),35*cos(a))*escala
		draw_circle(p,3.3*escala,cor_ovo.lightened(0.55))

func _draw() -> void:
	if size.x<=0 or size.y<=0:
		return
	var entrada := smoothstep(0.0,0.38,tempo)
	var saida := 1.0-smoothstep(DURACAO-0.8,DURACAO,tempo)
	var alfa := entrada*saida
	var escala := lerpf(0.88,1.0,entrada)
	draw_rect(Rect2(Vector2.ZERO,size),Color("10091b",0.38*alfa),true)
	var centro := size*0.5
	draw_set_transform(centro,0.0,Vector2.ONE*escala)
	var card := Rect2(-490,-174,980,348)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color("291936",0.98*alfa)
	caixa.border_color = Color(OURO,alfa)
	caixa.set_border_width_all(3)
	caixa.set_corner_radius_all(26)
	caixa.shadow_color = Color("090510",0.65*alfa)
	caixa.shadow_size = 22
	caixa.draw(get_canvas_item(),card)
	draw_rect(Rect2(-465,-149,930,298),Color("52345c",0.55*alfa),false,1.5,true)
	draw_set_transform(Vector2.ZERO)
	_ovo(centro+Vector2(-342,7)*escala,0.92*escala,0.5+0.5*sin(tempo*2.5))
	draw_set_transform(centro,0.0,Vector2.ONE*escala)
	draw_circle(Vector2(-342,7),84,Color(OURO,0.22*alfa),false,2.0,true)
	_texto("Muito obrigado por testar o jogo!!",Vector2(-160,-89),33,OURO,620)
	_texto("Você recebeu um presente",Vector2(-160,-26),27,Color("f8eefa"),620)
	var fita := Rect2(-160,15,620,2)
	draw_rect(fita,Color(OURO,0.45*alfa),true)
	_texto("Fale com a veterinária no Laboratório!!",Vector2(-160,91),27,Color("89ead1"),620)
	draw_set_transform(Vector2.ZERO)
