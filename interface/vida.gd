extends Control

const CORES := [Color("ff4056"),Color("359aff"),Color("33dc82"),Color("ffca37")]
const TINTA := Color("160e25")
const OURO := Color("f6bc69")
const LUZ := Color("fff0ba")
const FONTE := preload("res://interface/fontes/OpenSans-ExtraBold.tres")
const ROSTO := preload("res://arte/sprites/repouso_frente.png")
var jogador: Besouro
var pets
var indice: int
var cor: Color
var retratos: Array[TextureRect] = []
var tempo := 0.0
var reserva := 1.0
var assinatura := []

func iniciar(origem: Besouro, colecao, ordem: int) -> void:
	jogador = origem
	pets = colecao
	indice = ordem
	cor = CORES[indice]
	custom_minimum_size = Vector2(400,138)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sincronizar()

func _centro() -> Vector2:
	return Vector2(66 if retratos.is_empty() else 111,71)

func _pet(i: int) -> Vector2:
	return _centro()+Vector2(-79,0 if retratos.size()==1 else i*64-32)

func _sincronizar() -> void:
	var atual := []
	for id in pets.equipe:
		atual.append([id,pets.visual(id),pets.cores[id],pets.humores[id]])
	if atual==assinatura:
		return
	assinatura = atual
	for mini in retratos:
		mini.queue_free()
	retratos.clear()
	for id in pets.equipe:
		var mini := TextureRect.new()
		mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mini.mouse_filter = MOUSE_FILTER_IGNORE
		mini.size = Vector2(48,48)
		pets.pintar(mini,pets.cores[id],pets.humores[id])
		pets.Acessorios.aplicar(mini,pets.visual(id),pets.humores[id],48)
		add_child(mini)
		retratos.append(mini)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	tempo += delta
	_sincronizar()
	for i in retratos.size():
		var mini := retratos[i]
		var t := tempo+1.73*i+indice*.8
		mini.position = _pet(i)-mini.size*.5+Vector2(0,1.6*sin(t*3.1))
		mini.material.set_shader_parameter("piscar",1.-smoothstep(.025,.13,absf(fposmod(t,3.7)-2.)))
		mini.material.set_shader_parameter("olhar",Vector2(11*tanh(3*sin(t*1.5)),4*cos(t*2.2)))
		mini.material.set_shader_parameter("sorriso",6*sin(t*2.6))
	var vida := float(jogador.vida)/jogador.vida_maxima()
	reserva = maxf(vida,reserva-delta*.32)
	queue_redraw()

func _texto(texto: String, centro: Vector2, tamanho: int, tinta := Color.WHITE) -> void:
	var pos := (centro-Vector2(FONTE.get_string_size(texto,HORIZONTAL_ALIGNMENT_LEFT,-1,tamanho).x*.5,-tamanho*.35)).round()
	draw_string_outline(FONTE,pos,texto,HORIZONTAL_ALIGNMENT_LEFT,-1,tamanho,8,TINTA)
	draw_string(FONTE,pos,texto,HORIZONTAL_ALIGNMENT_LEFT,-1,tamanho,tinta)

func _aro(p: Vector2, r: float) -> void:
	draw_circle(p+Vector2(0,3),r+2,TINTA,true,-1,true)
	draw_circle(p,r+2,TINTA,true,-1,true)
	draw_circle(p,r,Color("975134"),true,-1,true)
	draw_arc(p,r-1,PI*.95,PI*1.97,50,LUZ,3,true)
	draw_circle(p,r-3,TINTA,true,-1,true)
	draw_circle(p,r-5,cor.darkened(.26),true,-1,true)
	draw_circle(p,r-8,TINTA.lerp(cor,.18),true,-1,true)
	draw_arc(p,r-6,3.55,5.12,30,cor.lightened(.6),2,true)

# Barras com a extremidade direita inclinada.
func _faixa(p: Vector2, w: float, h: float, cima: Color, baixo: Color) -> void:
	var pontos := PackedVector2Array([p,p+Vector2(w,0),p+Vector2(w-h*.39,h),p+Vector2(0,h)])
	draw_polygon(pontos,PackedColorArray([cima,cima,baixo,baixo]))

func _joia(p: Vector2, r: float, tom: Color) -> void:
	var pontos := PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.8,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.8])
	draw_colored_polygon(pontos,tom.darkened(.38))
	draw_colored_polygon(PackedVector2Array([pontos[3],pontos[0],pontos[1],p]),tom.lightened(.4))
	draw_polyline(pontos+PackedVector2Array([pontos[0]]),OURO,2,true)

func _encaixe(p: Vector2, lado: float, cima: Color, baixo: Color) -> void:
	var r := lado*.5
	var q := r-6.
	var pontos := PackedVector2Array([Vector2(-q,-r),Vector2(q,-r),Vector2(r,-q),Vector2(r,q),
		Vector2(q,r),Vector2(-q,r),Vector2(-r,q),Vector2(-r,-q)])
	for i in pontos.size():
		pontos[i] += p
	draw_polygon(pontos,PackedColorArray([cima,cima,cima,baixo,baixo,baixo,baixo,cima]))

func _item(p: Vector2, dados: Dictionary) -> void:
	_encaixe(p,50,TINTA,TINTA)
	_encaixe(p,45,LUZ,Color("a55b38"))
	_encaixe(p,41,Color("603651"),TINTA)
	_encaixe(p,36,TINTA,Color("38233f").lerp(cor,.17))
	if dados.is_empty():
		var tom := Color("b698b2").lerp(cor,.26)
		for eixo in [Vector2.RIGHT,Vector2.DOWN]:
			draw_line(p-eixo*8,p+eixo*8,tom,3,true)
		return
	var icone: Texture2D = dados.icone
	var tamanho := icone.get_size()
	tamanho *= 34./maxf(tamanho.x,tamanho.y)
	draw_texture_rect(icone,Rect2(p-tamanho*.5,tamanho),false)
	if dados.quantidade>1:
		_texto(str(dados.quantidade) if dados.quantidade<100 else "99+",p+Vector2(7,10),15,LUZ)

func _draw() -> void:
	if not jogador:
		return
	var c := _centro()
	var p := c+Vector2(30,-13)
	var vida := float(jogador.vida)/jogador.vida_maxima()
	var ult: float = float(jogador.combate.energia)/jogador.combate.ACERTOS_ULT
	# Placa de nível e identificação.
	_faixa(p+Vector2(0,-34),145,39,TINTA,TINTA)
	_faixa(p+Vector2(0,-31),141,35,OURO,Color("864434"))
	_faixa(p+Vector2(0,-29),138,33,Color("4d3051"),TINTA)
	_texto("J%d"%(indice+1),p+Vector2(46,-17),20,cor.lightened(.35))
	_texto("Nv. %d"%jogador.nivel,p+Vector2(99,-17),19,LUZ)
	for i in Besouro.ESPACOS_RAPIDOS:
		_item(p+Vector2(169+i*52,-27),jogador.itens_rapidos[i])
	# Casco metálico e vidro da vida.
	_faixa(p-Vector2(0,5),249,66,TINTA,TINTA)
	_faixa(p-Vector2(0,2),245,59,LUZ,Color("9b5734"))
	_faixa(p,241,54,Color("674161"),TINTA)
	_faixa(p+Vector2(0,3),235,32,TINTA,Color("422639"))
	_faixa(p+Vector2(0,5),19+212*reserva,28,LUZ,OURO)
	_faixa(p+Vector2(0,5),19+212*vida,28,cor.lightened(.22),cor.darkened(.42))
	_faixa(p+Vector2(0,6),17+212*vida,9,Color(Color.WHITE,.4),Color(Color.WHITE,0))
	_texto("%d / %d"%[jogador.vida,jogador.vida_maxima()],p+Vector2(122,18),22)
	var q := p+Vector2(0,38)
	_faixa(q,211,13,TINTA,Color("503757"))
	var brilho := Color("ffe475") if ult>=1 else Color("7ffdec")
	_faixa(q+Vector2(0,2),15+192*ult,9,brilho,brilho.darkened(.42))
	for i in range(1,jogador.combate.ACERTOS_ULT):
		var x := q+Vector2(15+i*192./jogador.combate.ACERTOS_ULT,0)
		draw_line(x,x+Vector2(-5,13),TINTA,2,true)
	var gema := q+Vector2(213,6)
	if ult>=1:
		draw_circle(gema,18+3*sin(tempo*5),Color(OURO,.25),true,-1,true)
	_joia(gema,12,brilho if ult>=1 else Color("866593"))
	# A guarda aparece enquanto está sendo usada ou se recupera.
	var guarda: float = jogador.combate.guarda/jogador.combate.kit.casco.guarda_max
	if guarda<.999 or jogador.combate.bloqueando():
		_faixa(q+Vector2(0,15),211,7,TINTA,TINTA)
		_faixa(q+Vector2(0,16),15+192*guarda,5,Color("96e8dc"),Color("477f8c"))
	_aro(c,60)
	# Recorte circular do busto no primeiro quadro frontal.
	var pontos := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 64:
		var v := Vector2.from_angle(TAU*i/64.)
		pontos.append(c+52*v)
		uv.append((Vector2(192,121)+87*v)/ROSTO.get_size())
	draw_polygon(pontos,PackedColorArray([Color.WHITE]),uv,ROSTO)
	_joia(c+Vector2(0,55),10,cor)
	for i in retratos.size():
		_aro(_pet(i),29)
	if jogador.feira.efeitos:
		var linha := 0
		var fx = jogador.feira.efeitos
		for extra in [["Casca",fx.escudo],["Ultimate",fx.ultimates]]:
			if extra[1]>0:
				_texto("%s ×%d"%extra,Vector2(197,-14-25*linha),19,LUZ)
				linha += 1
		for tipo in fx.ativos:
			var i: int = fx.TIPOS.find(tipo)
			_texto("%s  %ds"%[fx.NOMES[i],ceili(fx.ativos[tipo])],Vector2(197,-14-25*linha),19,fx.cor_efeito(tipo))
			linha += 1

func _unhandled_input(evento: InputEvent) -> void:
	if jogador.remoto or jogador.replica:
		return
	if not is_visible_in_tree() or not jogador.is_physics_processing() or get_tree().paused:
		return
	if not ((evento is InputEventMouseButton and evento.button_index==MOUSE_BUTTON_LEFT) or evento is InputEventScreenTouch) or not evento.pressed:
		return
	var ponto: Vector2 = get_global_transform_with_canvas().affine_inverse()*evento.position
	if ponto.distance_to(_centro())<=60:
		var exp = jogador.feira.lab.expedicao
		if exp.sala==exp.Rota.ESPECIAL and exp.terreno.mercado.pode_comprar(indice):
			exp.terreno.mercado.loja.abrir(indice)
			exp.som.tocar("painel")
			get_viewport().set_input_as_handled()
		return
	for i in 2:
		var centro := _centro()+Vector2(199+i*52,-40)
		if Rect2(centro-Vector2(25,25),Vector2(50,50)).has_point(ponto):
			jogador.feira.usar(i)
			get_viewport().set_input_as_handled()
			return
