extends Control

const PONTOS := [Vector2(0,3),Vector2(1,2),Vector2(1,1),Vector2(2,2),
	Vector2(2,1),Vector2(3,1),Vector2(3,0),Vector2(4,1),Vector2(5,1),
	Vector2(4,2),Vector2(5,2)]
const SAIDAS := [[1],[2,3],[4],[4],[5],[6,7],[5],[8,9],[10],[10],[]]
const ESPECIAL := 6
const CHEFE := 10
const FIM := 11
const OURO := Color("ffcf66")
const AZUL := Color("65a3ff")
const VERDE := Color("79f9ca")
var atual := -1
var visitadas := []
var compacto := false

static func cor(id: int) -> Color:
	match id:
		ESPECIAL: return OURO
		CHEFE: return AZUL
		0,FIM: return VERDE
		_: return Color("ddccf5")

static func direcao(de: int, para: int) -> Vector2:
	if para==FIM or de==ESPECIAL:
		return Vector2.DOWN
	if de==0:
		return Vector2.RIGHT
	return (PONTOS[para]-PONTOS[de]).normalized()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var raio := 8.0 if compacto else 22.0
	var margem := Vector2(raio*2.1,raio*1.7)
	var passo := (size-margem*2)/Vector2(5,3)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color("140f24e9")
	caixa.set_corner_radius_all(18)
	draw_style_box(caixa,Rect2(Vector2.ZERO,size))
	for i in PONTOS.size():
		for j in SAIDAS[i]:
			if i==ESPECIAL:
				continue
			var a: Vector2 = margem+PONTOS[i]*passo
			var b: Vector2 = margem+PONTOS[j]*passo
			var tinta := VERDE if i in visitadas and j in visitadas else Color("826499")
			var curva := Vector2(b.x,a.y) if i==0 else a
			draw_polyline(PackedVector2Array([a,curva,b]),tinta,raio*0.25,true)
			if not compacto:
				var dir := direcao(i,j)
				var meio := a.lerp(curva if i==0 else b,0.5)
				for sinal in ([1,-1] if j==ESPECIAL else [1]):
					var ponta: Vector2 = meio+dir*sinal*(14 if j==ESPECIAL else 6)
					draw_polyline(PackedVector2Array([ponta-dir*sinal*9+dir.orthogonal()*7,ponta,ponta-dir*sinal*9-dir.orthogonal()*7]),cor(j),3,true)
	for i in PONTOS.size():
		var p: Vector2 = margem+PONTOS[i]*passo
		var tom := cor(i)
		var ativo := i==atual
		caixa.bg_color = tom if ativo or i in [0,ESPECIAL,CHEFE] else Color("392949")
		caixa.set_border_width_all(2 if compacto else 3)
		caixa.border_color = VERDE if i in visitadas else tom
		caixa.set_corner_radius_all(raio*0.35)
		draw_style_box(caixa,Rect2(p-Vector2.ONE*raio,Vector2.ONE*raio*2))
		if ativo:
			draw_circle(p,raio*0.48,Color("271533"))
			draw_arc(p,raio*1.5,0,TAU,32,Color.WHITE,2,true)
			if compacto:
				for destino in ([FIM] if i==CHEFE else SAIDAS[i]):
					var dir := direcao(i,destino)
					var base := p+dir*14
					var lateral := dir.orthogonal()*6
					draw_colored_polygon(PackedVector2Array([base+lateral,base+dir*9,base-lateral]),cor(destino))
		elif not compacto and i in [0,ESPECIAL,CHEFE]:
			var simbolo := {0:"►",ESPECIAL:"★",CHEFE:"◆"}
			draw_string(ThemeDB.fallback_font,p+Vector2(-20,8),simbolo[i],HORIZONTAL_ALIGNMENT_CENTER,40,24,Color("281530"))
