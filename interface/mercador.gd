extends CanvasLayer

var retrato := Sprite2D.new()
var tempo := 0.
var fundo := ColorRect.new()
var janela := Control.new()
var fala: Label
var saldo: Label
var seiva_exibida := -1
var luz := Sprite2D.new()
var feira
var produtos := Control.new()
var relogio: Label
var nome_item: Label
var descricao: Label
var comprar := Button.new()
var selecionado := 0
var segundo := 0
var saudacao := ""
const TONS := ["93ebbd","86caff","e5a1ff","ffcd56"]
var pagina := 0
var proxima := Button.new()
var anterior := Button.new()
var rodape: Label

func _ready() -> void:
	hide()
	layer = 8
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	fundo.color = Color("12091dbf")
	fundo.theme = preload("res://interface/tema.tres")
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(janela)
	janela.size = Vector2(1672,1088)
	janela.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	var aura := Sprite2D.new()
	aura.texture = get_parent().exp.brilhos.halo
	aura.position = Vector2(390,475)
	aura.scale = Vector2(1150,1240)/aura.texture.get_size()
	aura.modulate = Color("f99643aa")
	janela.add_child(aura)
	retrato.texture = preload("res://arte/gorgulho_gestos.png")
	retrato.region_enabled = true
	retrato.region_filter_clip_enabled = true
	retrato.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	retrato.centered = false
	retrato.scale = Vector2.ONE*2.78
	janela.add_child(retrato)
	var balcao := Sprite2D.new()
	balcao.texture = preload("res://arte/gorgulho.png")
	balcao.region_enabled = true
	balcao.region_rect = Rect2(0,0,780,676)
	balcao.centered = false
	balcao.position = Vector2(-48,543)
	balcao.scale = Vector2.ONE*.92
	janela.add_child(balcao)
	luz.texture = aura.texture
	luz.position = balcao.position+Vector2(138,270)*balcao.scale
	luz.scale = Vector2.ONE*265./luz.texture.get_width()
	janela.add_child(luz)
	var vitrine := Control.new()
	vitrine.size = janela.size
	janela.add_child(vitrine)
	vitrine.draw.connect(_decorar.bind(vitrine))
	_texto("Mercadorias",820,90,440,44,"fff0b8")
	var gota := Sprite2D.new()
	gota.texture = preload("res://interface/icones/seiva.svg")
	gota.position = Vector2(1346,121)
	gota.scale = Vector2.ONE*.59
	janela.add_child(gota)
	_texto("SEIVA",1385,83,144,22,"ffcf71")
	saldo = _texto("0",1385,109,144,34,"fff3ba")
	_texto("Gorgulho",94,788,301,35,"ffe1a1")
	fala = _texto("Chegue mais perto! Vamos ver o que trouxe na mochila...",124,886,1020,30,"442034")
	fala.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	saudacao = fala.text
	relogio = _texto("",810,187,728,23,"f6c987")
	janela.add_child(produtos)
	nome_item = _texto("",800,450,746,32,"fff0b8")
	descricao = _texto("",808,507,732,24,"ffead7")
	comprar.position = Vector2(950,579)
	comprar.size = Vector2(448,66)
	comprar.pressed.connect(_comprar)
	comprar.add_theme_color_override("font_color",Color("ffdc87"))
	comprar.add_theme_color_override("font_disabled_color",Color("ddbbad"))
	janela.add_child(comprar)
	rodape = _texto("",810,668,728,21,"edb78d")
	for botao in [anterior,proxima]:
		botao.text = "‹" if botao==anterior else "›"
		botao.position = Vector2(828 if botao==anterior else 1448,579)
		botao.size = Vector2(72,66)
		botao.pressed.connect(_paginar.bind(-1 if botao==anterior else 1))
		janela.add_child(botao)
	var voltar := Button.new()
	voltar.text = "Voltar à feira    ·    Esc"
	voltar.position = Vector2(1180,873)
	voltar.size = Vector2(348,76)
	for estado in ["normal","hover","pressed","focus"]:
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color("55213b" if estado=="normal" else "842c44")
		estilo.border_color = Color("b77b45" if estado=="normal" else "ffd375")
		estilo.set_border_width_all(3)
		estilo.set_corner_radius_all(14)
		voltar.add_theme_stylebox_override(estado,estilo)
	voltar.add_theme_color_override("font_color",Color("ffe7af"))
	voltar.pressed.connect(fechar)
	janela.add_child(voltar)

func _texto(valor: String, x: int, y: int, largura: int, fonte: int, cor: String) -> Label:
	var label := Label.new()
	label.text = valor
	if fonte>30:
		label.theme_type_variation = &"Titulo"
	label.add_theme_color_override("font_color",Color(cor))
	label.add_theme_font_size_override("font_size",fonte)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(x,y)
	label.size.x = largura
	janela.add_child(label)
	return label

func _caixa(t: Control, area: Rect2, cor: String, borda: String, raio: int, largura := 2) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(cor)
	estilo.border_color = Color(borda)
	estilo.set_border_width_all(largura)
	estilo.set_corner_radius_all(raio)
	t.draw_style_box(estilo,area)

func _joia(t: Control, p: Vector2, r: float, cor: String) -> void:
	var pontos := PackedVector2Array()
	for d in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
		pontos.append(p+d*r)
	t.draw_colored_polygon(pontos,Color(cor))

func _decorar(t: Control) -> void:
	var estojo := Rect2(768,116,812,640)
	_caixa(t,estojo.grow(10),"411d26","190f20",35,6)
	_caixa(t,estojo,"653332","eab770",28,5)
	_caixa(t,estojo.grow(-14),"2d1828","a36642",18,4)
	_caixa(t,estojo.grow(-23),"471e34","794038",12)
	_caixa(t,Rect2(815,442,718,213),"2b1829","794038",16)
	for p in [estojo.position,estojo.end,Vector2(768,756),Vector2(1580,116)]:
		var canto: Vector2 = p+p.direction_to(estojo.get_center())*24
		_joia(t,canto,26,"37182a")
		_joia(t,canto,21,"efb85c")
		_joia(t,canto,15,"8c4b31")
		_joia(t,canto,9,"ffdc87")
	_faixa(t,Rect2(820,73,440,96))
	var carteira := Rect2(1298,73,250,96)
	_caixa(t,carteira.grow(5),"6c382a","1e1022",25,4)
	_caixa(t,carteira,"39182a","efb96f",21,4)
	_caixa(t,carteira.grow(-9),"281325","874333",14)
	var papel := Rect2(64,812,1544,200)
	_caixa(t,papel.grow(9),"61323a","1c0e20",27,6)
	_caixa(t,papel,"edc186","ffdb89",20,5)
	_caixa(t,papel.grow(-10),"fff0ca","aa6641",12,3)
	_caixa(t,papel.grow(-19),"ffebbf","edc58d",7)
	for x in [88,1584]:
		_joia(t,Vector2(x,988),10,"b56c42")
	_faixa(t,Rect2(106,778,277,71))

func _faixa(t: Control, area: Rect2) -> void:
	_caixa(t,area.grow(5),"653130","1e1022",17,4)
	_caixa(t,area,"66223a","efb96f",13,4)
	_caixa(t,area.grow(-9),"76243c","ab4d46",6)
	for x in [area.position.x,area.end.x]:
		var p := Vector2(x,area.get_center().y)
		_joia(t,p,18,"422033")
		_joia(t,p,14,"f1c571")
		_joia(t,p,9,"a4363d")
		_joia(t,p-Vector2(1,3),4,"ff9c71")

func abrir(indice := 0) -> void:
	if not get_parent().pode_comprar(indice):
		return
	feira = get_parent().exp.equipe.get_child(indice).jogador.feira
	feira.renovar(int(Time.get_unix_time_from_system()))
	segundo = 0
	selecionado = 0
	fala.text = saudacao
	_listar()
	tempo = 0.
	_animar()
	get_parent().placa.hide()
	get_parent().exp.lab.painel.set_process_input(false)
	get_tree().paused = true
	show()

func fechar() -> void:
	hide()
	get_tree().paused = false
	get_parent().exp.lab.painel.set_process_input(true)

func _input(evento: InputEvent) -> void:
	if visible and OS.is_debug_build() and evento is InputEventKey and evento.keycode==KEY_L and evento.pressed and not evento.echo:
		get_viewport().set_input_as_handled()
		feira.prazo = 0
		segundo = 0
		_animar()
		get_parent().exp.som.tocar("painel")
		return
	if visible and evento.is_action_pressed("pausar"):
		get_viewport().set_input_as_handled()
		fechar()

func _process(delta: float) -> void:
	if visible:
		tempo += delta
		_animar()

func _animar() -> void:
	var agora := int(Time.get_unix_time_from_system())
	if agora!=segundo:
		segundo = agora
		if feira.renovar(agora):
			selecionado = 0
			_listar()
		var t: int = feira.prazo-agora
		relogio.text = "J%d     •     Novo estoque em %02d:%02d:%02d"%[feira.indice+1,t/3600,t/60%60,t%60]
	var valor: int = feira.seiva
	if valor != seiva_exibida:
		seiva_exibida = valor
		saldo.text = str(valor)
		_detalhes()
		saldo.add_theme_font_size_override("font_size",clampi(floori(200./saldo.text.length()),16,34))
	var ciclo := fposmod(tempo,6.4)
	var pose := roundi(3.*(smoothstep(.5,2.1,ciclo)-smoothstep(2.9,4.7,ciclo)))
	retrato.region_rect = Rect2([0,314,627,940][pose],836,313,410)
	retrato.position = Vector2(-72,57+5.*cos(tempo*1.7))
	luz.modulate = Color("ffae42",.46+.07*sin(tempo*3.)+.03*sin(tempo*7.))
	fala.visible_characters = floori(tempo*36.)

func _paginar(delta: int) -> void:
	pagina += delta
	selecionado = -1
	_listar()

func _listar() -> void:
	for anterior in produtos.get_children():
		produtos.remove_child(anterior)
		anterior.queue_free()
	var disponiveis := []
	for id in feira.estoque.size():
		if feira.estoque[id]>=0:
			disponiveis.append(id)
	if selecionado==0:
		pagina = 0
	var paginas := ceili(disponiveis.size()/5.)
	pagina = clampi(pagina,0,paginas-1)
	anterior.visible = pagina>0
	proxima.visible = pagina+1<paginas
	rodape.text = "Página %d/%d    •    Usar itens: 1 e 2"%[pagina+1,paginas]
	if OS.is_debug_build():
		rodape.text += "    •    Renovar: L"
	disponiveis = disponiveis.slice(pagina*5,pagina*5+5)
	if selecionado not in disponiveis:
		selecionado = disponiveis[0]
	for i in disponiveis.size():
		var id: int = disponiveis[i]
		var botao := Button.new()
		botao.size = Vector2(130,181)
		botao.position = Vector2(1109+(i-(disponiveis.size()-1)*.5)*143,240)
		botao.tooltip_text = feira.NOMES[id]
		botao.pressed.connect(_selecionar.bind(id))
		botao.set_meta("id",id)
		produtos.add_child(botao)
		var arte := TextureRect.new()
		arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		arte.size = Vector2(102,100)
		arte.position = Vector2(14,11)
		arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if id==4:
			arte.size = Vector2(145,145)
			arte.position = Vector2(-7,-10)
			feira.pets.pintar(arte,feira.cor,-1)
		else:
			arte.texture = feira.icone(id)
		botao.add_child(arte)
		var raridade: int = feira.RARIDADE[id]
		var qtd: int = feira.estoque[id]
		var texto := Label.new()
		texto.position = Vector2(0,112)
		texto.size.x = 130
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texto.text = "%s\n%s"%[["Comum","Raro","Épico","Lendário"][raridade],"× %d"%qtd if qtd else "Esgotado"]
		texto.add_theme_font_size_override("font_size",21)
		texto.add_theme_color_override("font_color",Color(TONS[raridade]))
		texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		botao.add_child(texto)
		if not qtd:
			arte.modulate.a = .35
	_detalhes()

func _selecionar(id: int) -> void:
	selecionado = id
	_detalhes()

func _detalhes() -> void:
	for botao in produtos.get_children():
		var ativo: bool = botao.get_meta("id")==selecionado
		for estado in ["normal","hover","pressed","focus"]:
			var estilo := StyleBoxFlat.new()
			estilo.bg_color = Color("583042" if ativo or estado!="normal" else "261627")
			estilo.border_color = Color("ffcd78" if ativo or estado!="normal" else "935646")
			estilo.set_border_width_all(4 if ativo else 2)
			estilo.set_corner_radius_all(15)
			botao.add_theme_stylebox_override(estado,estilo)
	nome_item.text = feira.NOMES[selecionado]
	descricao.text = feira.DESCRICOES[selecionado]
	var erro: String = feira.impedimento(selecionado)
	comprar.disabled = erro!=""
	comprar.text = "%s  ·  %d seivas"%[erro if erro else "Comprar 1",feira.PRECO[selecionado]]

func _comprar() -> void:
	if feira.comprar(selecionado):
		get_parent().exp.som.tocar("item_compra")
		fala.text = "Seu ovo já está na clínica!" if selecionado==4 else "Guardei no espaço %d. Boa viagem!"%(1+feira.espaco(selecionado))
		var pulso := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		saldo.modulate = Color("ff9933")
		pulso.tween_property(saldo,"modulate",Color.WHITE,.6)
	else:
		selecionado = 0
	segundo = 0
	_listar()
	_animar()
