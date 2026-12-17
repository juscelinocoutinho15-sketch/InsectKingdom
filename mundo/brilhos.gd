extends Node2D
## Pontos de luz no espaço da sala. O halo e o núcleo usam a mesma textura.
var halo := GradientTexture2D.new()
var tempo := 0.0
var sala := -1
var quente := false
const ESTUFA := [Color("ffca58"),Color("ffe192"),Color("8cffe4")]
const MATA := [Color("6df5f1"),Color("f186ff"),Color("ffc779")]

func _ready() -> void:
	z_as_relative = false
	z_index = 240
	var mistura := CanvasItemMaterial.new()
	mistura.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mistura
	halo.width = 128
	halo.height = 128
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5,0.5)
	halo.fill_to = Vector2(1,0.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0,.055,.095,.19,.45,1])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color.WHITE,Color(Color.WHITE,.65),Color(Color.WHITE,.31),Color(Color.WHITE,.11),Color(Color.WHITE,0.)])

func atualizar(id: int, estufa: bool, t: float) -> void:
	sala = id
	quente = estufa
	tempo = t
	queue_redraw()

func _draw() -> void:
	if sala<0:
		return
	var paleta := ESTUFA if quente else MATA
	for i in 32:
		var fase := i*2.39996+sala*1.31
		var t := tempo*(.31+.028*(i%7))+fase
		var centro := Vector2(345+(i%8)*340,380+floori(i/8.)*421)
		var p := centro+Vector2(235*sin(t)+65*sin(1.83*t+fase),117*cos(.81*t+fase)+39*sin(2.14*t))
		var pulso := .5+.5*sin(tempo*(.93+.13*(i%5))+fase*3.)
		var raio := 34.+(i%4)*6.+pulso*16.
		var cor: Color = paleta[(i+sala)%3]
		cor.a = .22+.77*pulso
		draw_texture_rect(halo,Rect2(p-Vector2.ONE*raio,Vector2.ONE*raio*2.),false,cor)
		draw_circle(p,1.5+pulso,Color(Color.WHITE,cor.a),true,-1,true)
