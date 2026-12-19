extends Node2D
## Alvo holográfico do laboratório. Não ocupa a camada física do cenário.
var vida := 100
var dano := 0
var efeito := 0.0
var espera := 0.0


func _ready() -> void:
	preload("res://mundo/consulta_alvos.gd").registrar(self)


func receber_dano(valor: int) -> bool:
	if vida <= 0:
		return false
	vida = maxi(0, vida - valor)
	efeito = 0.45
	dano = valor
	if vida == 0:
		espera = 2.0
	queue_redraw()
	return vida == 0


func _process(delta: float) -> void:
	if efeito > 0 or espera > 0:
		efeito = maxf(0, efeito - delta)
		espera = maxf(0, espera - delta)
		if espera == 0:
			vida = 100 if vida == 0 else vida
		queue_redraw()


func _draw() -> void:
	var luz := Color("65f6ed") if efeito < 0.32 else Color("ffe293")
	draw_set_transform(Vector2.ZERO, 0, Vector2(1,0.32))
	draw_circle(Vector2.ZERO, 35, Color("201733"))
	draw_arc(Vector2.ZERO, 31, 0, TAU, 48, luz, 3, true)
	draw_set_transform(Vector2.ZERO)
	if vida > 0:
		var alvo := Vector2(0,-54-efeito*16)
		draw_colored_polygon(PackedVector2Array([Vector2(-15,0),alvo+Vector2(-30,0),alvo+Vector2(30,0),Vector2(15,0)]),Color(luz,0.19))
		draw_circle(alvo,31,Color("24213c"))
		for raio in [29,19,8]:
			draw_arc(alvo,raio,0,TAU,48,luz,3,true)
		draw_circle(alvo,5,Color("ffd278"))
		draw_rect(Rect2(-35,-102,70,9),Color("211628"))
		draw_rect(Rect2(-33,-100,66*vida/100.0,5),luz)
	if efeito > 0:
		draw_string(ThemeDB.fallback_font, Vector2(-50,-145+efeito*60), "-%d" % dano,HORIZONTAL_ALIGNMENT_CENTER,100,24,Color("ffe6a9"))
