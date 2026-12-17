extends "res://interface/painel_pets.gd"

const CATEGORIAS := ["Chapéus","Máscaras","Óculos","Laços","Asas"]
var selecionado := -1
var seletores: Array[Button] = []
var abas: Array[Button] = []
var legenda: Label
var nome: Label
var detalhes: Label
var palco: CenterContainer
const GRUPOS := [[1,2,3,4,5],[],[16],[32,64],[8]]
var itens := {}

func abrir() -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	seletores.clear()
	abas.clear()
	retrato = null
	itens.clear()
	selecionado = -1
	var cab := _linha(self)
	var titulo := _texto(cab,"Loja pet",OURO,38)
	titulo.size_flags_horizontal = SIZE_EXPAND_FILL
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_texto(cab,"Pets em campo    %d / 2" % pets.equipe.size(),VERDE,24)
	add_child(HSeparator.new())
	var linha := _linha(self)
	var esquerda := _cartao(linha,OURO,438)
	_texto(esquerda,"Provador",OURO,28)
	var opcoes := _linha(esquerda)
	for id in pets.equipe:
		var b := _botao(opcoes,"",_selecionar.bind(id))
		b.custom_minimum_size = Vector2(112,96)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		b.tooltip_text = _identidade(id)
		var mini := _imagem_pet(b,id,86)
		mini.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
		mini.mouse_filter = MOUSE_FILTER_IGNORE
		seletores.append(b)
	palco = CenterContainer.new()
	palco.custom_minimum_size.y = 366
	palco.size_flags_vertical = SIZE_EXPAND_FILL
	esquerda.add_child(palco)
	palco.draw.connect(_desenhar_palco)
	nome = _texto(esquerda,"Nenhum pet equipado",Color.WHITE,28)
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detalhes = _texto(esquerda,"Equipe um slime na veterinária.",CLARO,21)
	if not pets.equipe.is_empty():
		_selecionar(pets.equipe[0])
	var direita := _cartao(linha,VERDE,706)
	_texto(direita,"Acessórios",VERDE,28)
	var categorias := _linha(direita)
	categorias.add_theme_constant_override("separation",9)
	for i in CATEGORIAS.size():
		var b := _botao(categorias,"",_categoria.bind(i))
		b.custom_minimum_size = Vector2(124,96)
		b.draw.connect(_icone.bind(b,i))
		abas.append(b)
	var vitrine := Control.new()
	vitrine.size_flags_vertical = SIZE_EXPAND_FILL
	vitrine.custom_minimum_size.y = 370
	direita.add_child(vitrine)
	vitrine.draw.connect(_prateleiras.bind(vitrine))
	for grupo in GRUPOS:
		for j in grupo.size():
			var codigo: int = grupo[j]
			var botao := Button.new()
			vitrine.add_child(botao)
			botao.anchor_left = (j%4)/4.0
			botao.anchor_top = floorf(j/4.0)/3.0
			botao.anchor_right = botao.anchor_left+0.25
			botao.anchor_bottom = botao.anchor_top+1.0/3
			botao.offset_left = 6
			botao.offset_top = 6
			botao.offset_right = -6
			botao.offset_bottom = -6
			var icone := TextureRect.new()
			icone.texture = pets.Acessorios.ITENS[codigo][1]
			icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icone.mouse_filter = MOUSE_FILTER_IGNORE
			botao.add_child(icone)
			icone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,14)
			icone.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			botao.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			botao.pressed.connect(_alternar.bind(codigo))
			botao.mouse_entered.connect(_legenda.bind(codigo))
			botao.focus_entered.connect(_legenda.bind(codigo))
			itens[codigo] = botao
	legenda = _texto(direita,"",CLARO,23)
	_categoria(0)
	_botao(self,"Voltar ao laboratório   ·   Esc",lab._fechar)
	(abas[0] if seletores.is_empty() else seletores[0]).grab_focus()

func _identidade(id: int) -> String:
	var apelido: String = pets.apelido(id)
	return apelido if not apelido.is_empty() else "Slime #%03d" % (id+1)

func _selecionar(id: int) -> void:
	if id not in pets.equipe:
		return
	selecionado = id
	for i in seletores.size():
		seletores[i].theme_type_variation = "Principal" if pets.equipe[i]==id else ""
	if retrato:
		palco.remove_child(retrato)
		retrato.queue_free()
	tempo_retrato = 0.0
	retrato = _imagem_pet(palco,id,314)
	palco.queue_redraw()
	nome.text = _identidade(id)
	nome.tooltip_text = nome.text
	detalhes.text = "%s   •   %s" % [pets.NOMES[pets.cores[id]],pets.HUMORES[pets.humores[id]]]
	if not itens.is_empty():
		_categoria(aba)

func _alternar(codigo: int) -> void:
	if selecionado not in pets.equipe or codigo not in GRUPOS[aba]:
		return
	pets.vestir(selecionado,codigo)
	lab._salvar()
	var mini := seletores[pets.equipe.find(selecionado)].get_child(0)
	pets.Acessorios.aplicar(mini,pets.visual(selecionado),pets.humores[selecionado],86)
	_selecionar(selecionado)
	_legenda(codigo)
	if not lab.salvo:
		legenda.text = "Não foi possível salvar nesta sessão."

func _legenda(codigo: int) -> void:
	legenda.text = itens[codigo].tooltip_text

func _categoria(indice: int) -> void:
	aba = indice
	for i in abas.size():
		abas[i].theme_type_variation = "Principal" if aba==i else ""
		abas[i].queue_redraw()
	legenda.text = CATEGORIAS[aba]+" em breve"
	for codigo in itens:
		var botao: Button = itens[codigo]
		botao.visible = codigo in GRUPOS[aba]
		if not botao.visible:
			continue
		var usando: bool = (pets.visual(selecionado)&7)==codigo if codigo<8 else (pets.visual(selecionado)&codigo)!=0
		botao.disabled = selecionado<0
		botao.theme_type_variation = "Principal" if usando else ""
		botao.tooltip_text = pets.Acessorios.ITENS[codigo][0]
		if selecionado>=0:
			botao.tooltip_text += "   ·   "+("Retirar" if usando else "Equipar")
		if usando or codigo==GRUPOS[aba][0]:
			_legenda(codigo)

func _desenhar_palco() -> void:
	var centro := palco.size/2
	var cor := OURO if selecionado<0 else Color(pets.CORES[pets.cores[selecionado]])
	for i in 32:
		palco.draw_circle(centro,185-4*i,Color(cor,0.009))
	for i in 12:
		var p := centro+Vector2.from_angle(i*2.4)*Vector2(171,144)
		var r := float(3+i%5)
		palco.draw_colored_polygon(PackedVector2Array([p-Vector2(0,r),p+Vector2(r*0.52,0),p+Vector2(0,r),p-Vector2(r*0.52,0)]),Color(OURO,0.68))
	var base := centro+Vector2(0,314*(BASE_RETRATO-0.5))
	for i in 4:
		palco.draw_set_transform(base+Vector2(0,12-i*4),0,Vector2(1,0.14))
		palco.draw_circle(Vector2.ZERO,156-i,Color(["190e29","744257","ffbf65","492f51"][i]),true,-1,true)
	palco.draw_circle(Vector2.ZERO,123,Color("1b102b99"))
	palco.draw_set_transform(Vector2.ZERO)

func _icone(b: Button, i: int) -> void:
	var cor := Color("4b2440") if aba==i else CLARO
	var p := Vector2(b.size.x/2,30)
	b.draw_set_transform(p)
	match i:
		0:
			b.draw_colored_polygon(PackedVector2Array([Vector2(-17,6),Vector2(-14,-15),Vector2(14,-15),Vector2(17,6)]),cor)
			b.draw_line(Vector2(-24,10),Vector2(24,10),cor,6,true)
		1:
			for lado in [-1,1]:
				b.draw_set_transform(p,0,Vector2(lado,1))
				b.draw_polyline(PackedVector2Array([Vector2(0,-3),Vector2(19,-9),Vector2(15,6),Vector2(8,9),Vector2(0,3)]),cor,5,true)
		2:
			for lado in [-1,1]:
				b.draw_arc(Vector2(lado*13,1),10,0,TAU,32,cor,4,true)
			b.draw_line(Vector2(-4,0),Vector2(4,0),cor,4,true)
		3:
			for lado in [-1,1]:
				b.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(lado*19,-13),Vector2(lado*19,13)]),cor)
			b.draw_circle(Vector2.ZERO,6,cor)
		4:
			for lado in [-1,1]:
				b.draw_set_transform(p,0,Vector2(lado,1))
				b.draw_colored_polygon(PackedVector2Array([Vector2(2,9),Vector2(3,-3),Vector2(15,-13),Vector2(24,-6),Vector2(29,9),Vector2(19,4),Vector2(15,10),Vector2(8,6)]),cor)
	b.draw_set_transform(Vector2.ZERO)
	b.draw_string(b.get_theme_default_font(),Vector2(0,77),CATEGORIAS[i],HORIZONTAL_ALIGNMENT_CENTER,b.size.x,21,cor)

func _prateleiras(v: Control) -> void:
	var passo := v.size/Vector2(4,3)
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(16)
	caixa.bg_color = Color("19132c")
	caixa.set_border_width_all(2)
	caixa.border_color = Color("413355")
	for y in 3:
		for x in 4:
			var pos := Vector2(x,y)*passo
			v.draw_style_box(caixa,Rect2(pos,passo).grow(-6))
			var p := pos+passo/2
			var tinta := Color("493958")
			v.draw_arc(p-Vector2(0,11),6,PI,TAU*1.25,20,tinta,3,true)
			v.draw_polyline(PackedVector2Array([p-Vector2(0,5),p+Vector2(-22,10),p+Vector2(22,10),p-Vector2(0,5)]),tinta,3,true)
