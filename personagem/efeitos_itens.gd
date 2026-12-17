extends Node2D

const TIPOS := ["veneno","agilidade","lentidao","vigor","forca","furioso","po"]
const NOMES := ["Veneno","Agilidade ×2","Lentidão","Vida +100","Dano ×2","Dano +30%","Ataque ×1,5"]
const DURACAO := [10.,20.,20.,50.,30.,30.,20.]
const APRESENTACAO := {"furioso":"forca","po":"agilidade"}
var escudo := 0
var ultimates := 0
const CORES := {"veneno":"baef65","agilidade":"6ceaf8","lentidao":"b998ff","vigor":"ff91c2","forca":"ff744b","cura":"65ffb0","ultimate":"ffe269","seiva":"ffc54f"}
var ativos := {}
var pulsos := []
@onready var b = get_parent()

func _ready() -> void:
	z_index = 280

func consumir(id: int) -> bool:
	match id:
		0,1:
			var cura := mini(20 if id==0 else 50,b.vida_maxima()-b.vida)
			if cura<=0:
				return false
			b.vida += cura
			mostrar("cura","+%d HP"%cura)
		2:
			if b.combate.energia>=b.combate.ACERTOS_ULT:
				return false
			b.combate.energia = b.combate.ACERTOS_ULT
			mostrar("ultimate","Ultimate pronta")
		3:
			aplicar(randi_range(0,4))
		5:
			if ultimates>0:
				return false
			ultimates = 3
			b.combate.energia = b.combate.ACERTOS_ULT
			mostrar("ultimate","3 ultimates")
		6:
			if not ativos.has("veneno") and not ativos.has("lentidao"):
				return false
			ativos.erase("veneno")
			ativos.erase("lentidao")
			mostrar("cura","Purificado")
		8:
			if b.vida<=20:
				return false
			b.vida -= 20
			aplicar(5)
		9:
			if escudo>0:
				return false
			escudo = 2
			mostrar("vigor","Casca ×2")
		10:
			aplicar(6)
		_:
			return false
	return true

func aplicar(i: int) -> void:
	var tipo: String = TIPOS[i]
	if i==1 or i==2:
		ativos.erase(TIPOS[3-i])
	if i==3 and not ativos.has(tipo):
		b.vida += 100
	ativos[tipo] = DURACAO[i]
	mostrar(APRESENTACAO.get(tipo,tipo),NOMES[i])

func cor_efeito(tipo: String) -> Color:
	return Color(CORES.get(APRESENTACAO.get(tipo,tipo),"fff0ba"))

func mostrar(tipo: String, texto: String) -> void:
	b.som.emit("item_"+tipo)
	if tipo=="seiva":
		for p in pulsos:
			if p.tipo==tipo and p.t<.45:
				p.qtd += 1
				p.texto = "+%d seiva"%p.qtd
				p.t = 0.
				return
	pulsos.append({"tipo":tipo,"texto":texto,"t":0.,"qtd":1})
	queue_redraw()

func limpar() -> void:
	ultimates = 0
	escudo = 0
	ativos.clear()
	pulsos.clear()
	queue_redraw()

func _physics_process(delta: float) -> void:
	if ativos.is_empty() and pulsos.is_empty():
		return
	for tipo in ativos.keys():
		var antes: float = ativos[tipo]
		var resto := maxf(0.,antes-delta)
		if resto<.00001:
			resto = 0.
		if tipo=="veneno":
			b.vida = maxi(0,b.vida-ceili(antes)+ceili(resto))
		if resto==0:
			ativos.erase(tipo)
			if tipo=="vigor":
				b.vida = mini(b.vida,b.VIDA_MAX)
		else:
			ativos[tipo] = resto
	for p in pulsos.duplicate():
		p.t += delta
		if p.t>=1.35:
			pulsos.erase(p)
	queue_redraw()

func _draw() -> void:
	var linha := 0
	for p in pulsos:
		var f: float = p.t/1.35
		var tinta := Color(CORES[p.tipo],1.-smoothstep(.6,1.,f))
		for i in (0 if p.tipo=="seiva" else 12):
			var a := TAU*i/12.+f*2.
			var v := Vector2(cos(a)*(27.+30.*f),sin(a)*15.-95.*f)
			if p.tipo=="lentidao" or p.tipo=="veneno":
				v.y = -98.-v.y
			elif p.tipo=="agilidade" or p.tipo=="forca":
				v.x *= 1.45
			if p.tipo=="cura" or p.tipo=="vigor":
				draw_line(v-Vector2(4,0),v+Vector2(4,0),tinta,3.)
				draw_line(v-Vector2(0,4),v+Vector2(0,4),tinta,3.)
			elif p.tipo=="ultimate":
				draw_texture_rect(preload("res://interface/icones/seiva.svg"),Rect2(v,Vector2(13,13)),false,Color(Color.WHITE,tinta.a))
			else:
				draw_circle(v,3.+sin(a*3.),tinta,true,-1,true)
		var pos := Vector2(-154,-125-43*f-28*linha)
		draw_string_outline(ThemeDB.fallback_font,pos,p.texto,HORIZONTAL_ALIGNMENT_CENTER,308,23,7,Color("210f29",tinta.a))
		draw_string(ThemeDB.fallback_font,pos,p.texto,HORIZONTAL_ALIGNMENT_CENTER,308,23,tinta)
		linha += 1
