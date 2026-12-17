extends "res://interface/painel_pets.gd"

var campo_nome: LineEdit
var pagina := 0
var escolhido := -1
var relogios := {}
var ultimo := -1
const POR_PAGINA := 24
var trocando := false
var grade: GridContainer

func abrir() -> void:
	pagina = 0
	_trocar(0)

func _trocar(id: int) -> void:
	trocando = false
	aba = id
	escolhido = -1
	_render()

func _render(aviso := "") -> void:
	retrato = null
	campo_nome = null
	grade = null
	tempo_retrato = 0.0
	relogios.clear()
	for item in get_children():
		remove_child(item)
		item.queue_free()
	var topo := _linha(self)
	_texto(topo,"Clínica da veterinária",OURO,35).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botao(topo,"Terrário",_trocar.bind(0),aba==0)
	_botao(topo,"Incubadoras",_trocar.bind(1),aba==1)
	add_child(HSeparator.new())
	if aba==0:
		_terrario()
	elif escolhido>=0:
		_ovos()
	else:
		_incubadoras()
	if not lab.salvo:
		aviso = "Não foi possível salvar nesta sessão."
	if not aviso.is_empty():
		_texto(self,aviso,VERDE)
	_botao(self,"Voltar ao laboratório   ·   Esc",lab._fechar).grab_focus()

func _nome(id: int) -> String:
	if not pets.apelido(id).is_empty():
		return pets.apelido(id)
	return "%s   •   %s" % [pets.NOMES[pets.cores[id]],pets.HUMORES[pets.humores[id]]]

func _salvar_nome() -> void:
	pets.nomear(pagina,campo_nome.text)
	lab._salvar()
	_render()

func _editor_nome(v: VBoxContainer) -> void:
	var linha := _linha(v)
	linha.add_theme_constant_override("separation",8)
	campo_nome = LineEdit.new()
	campo_nome.placeholder_text = "Nome do pet"
	campo_nome.max_length = pets.LIMITE_NOME
	campo_nome.text = pets.apelido(pagina)
	campo_nome.size_flags_horizontal = SIZE_EXPAND_FILL
	campo_nome.add_theme_font_size_override("font_size",23)
	campo_nome.add_theme_color_override("font_color",Color.WHITE)
	campo_nome.add_theme_color_override("font_placeholder_color",CLARO)
	campo_nome.add_theme_stylebox_override("normal",get_theme_stylebox("normal","Button"))
	campo_nome.add_theme_stylebox_override("focus",get_theme_stylebox("pressed","Button"))
	linha.add_child(campo_nome)
	var salvar := _botao(linha,"Salvar",_salvar_nome,false,true)
	salvar.size_flags_horizontal = SIZE_SHRINK_END
	salvar.custom_minimum_size.y = 50
	campo_nome.text_changed.connect(func(valor: String):
		salvar.disabled = valor.strip_edges()==pets.apelido(pagina))
	campo_nome.text_submitted.connect(func(_valor: String):
		if not salvar.disabled:
			_salvar_nome())

func _terrario() -> void:
	var total: int = pets.cores.size()
	pagina = clampi(pagina,0,maxi(0,total-1))
	var linha := _linha(self)
	var ficha := _cartao(linha,OURO,396)
	ficha.alignment = BoxContainer.ALIGNMENT_CENTER
	if total:
		_ficha(ficha)
	else:
		_texto(ficha,"Terrário vazio",OURO,29)
		_texto(ficha,"Acolha seu primeiro slime\nnas incubadoras.",CLARO,23)
		_botao(ficha,"Ver incubadoras",_trocar.bind(1),true)
	var painel := _cartao(linha,VERDE,748)
	_texto(painel,"Quem vai sair da equipe?" if trocando else "Em campo    %d / 2" % pets.equipe.size(),OURO if trocando else VERDE,25)
	var slots := _linha(painel)
	for i in 2:
		_slot(slots,i)
	painel.add_child(HSeparator.new())
	var cab := _linha(painel)
	var inicio := (pagina/POR_PAGINA)*POR_PAGINA
	var fim := mini(total,inicio+POR_PAGINA)
	var titulo := "Coleção    ·    %d" % total
	if total>POR_PAGINA:
		titulo = "Coleção    ·    %d–%d de %d" % [inicio+1,fim,total]
		var anterior := _botao(cab,"‹",_selecionar.bind(inicio-POR_PAGINA),false,inicio==0)
		anterior.size_flags_horizontal = SIZE_SHRINK_BEGIN
		anterior.custom_minimum_size.x = 64
	_texto(cab,titulo,CLARO,25).size_flags_horizontal = SIZE_EXPAND_FILL
	if total>POR_PAGINA:
		var proximo := _botao(cab,"›",_selecionar.bind(fim),false,fim==total)
		proximo.size_flags_horizontal = SIZE_SHRINK_END
		proximo.custom_minimum_size.x = 64
	grade = GridContainer.new()
	grade.columns = 6
	grade.size_flags_horizontal = SIZE_SHRINK_CENTER
	for eixo in ["h_separation","v_separation"]:
		grade.add_theme_constant_override(eixo,10)
	painel.add_child(grade)
	for id in range(inicio,inicio+POR_PAGINA):
		_celula(id if id<total else -1)

func _ficha(v: VBoxContainer) -> void:
	var ativo: bool = pagina in pets.equipe
	var cor := Color(pets.CORES[pets.cores[pagina]])
	_texto(v,"SLIME  #%03d   ·   %s" % [pagina+1,pets.NOMES[pets.cores[pagina]]],OURO,23)
	var palco := CenterContainer.new()
	v.add_child(palco)
	palco.draw.connect(_iluminar.bind(palco,cor))
	retrato = _imagem_pet(palco,pagina,266)
	_editor_nome(v)
	_texto(v,"Em campo   ·   Vaga %d" % (pets.equipe.find(pagina)+1) if ativo else "Reserva",VERDE if ativo else CLARO,21)
	v.add_child(HSeparator.new())
	for titulo in ["Personalidade:","Bônus passivo","Habilidade"]:
		var linha := _linha(v)
		_texto(linha,titulo,OURO,22).size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_BEGIN
		_texto(linha,pets.HUMORES[pets.humores[pagina]] if titulo=="Personalidade:" else "A definir",CLARO,21)
	v.add_child(HSeparator.new())
	if ativo:
		_botao(v,"Retirar da equipe",_equipar.bind(pagina))
	elif pets.equipe.size()<2:
		_botao(v,"Equipar",_equipar.bind(pagina),true)
	else:
		_botao(v,"Cancelar troca" if trocando else "Trocar na equipe",_alternar_troca,not trocando)

func _iluminar(palco: Control, cor: Color) -> void:
	var centro := palco.size*0.5
	for i in 36:
		palco.draw_circle(centro,145-3*i,Color(cor,0.008))
	for i in 14:
		var p := centro+Vector2.from_angle(i*2.4)*Vector2(144,118)
		palco.draw_circle(p,1.5+i%3,Color(cor.lightened(0.5),0.24+i%3*0.15))
	var apoio := Vector2(centro.x,palco.size.y*BASE_RETRATO-2)
	palco.draw_set_transform(apoio,0,Vector2(1,0.115))
	for i in 12:
		palco.draw_circle(Vector2.ZERO,105-4*i,Color("10091c19"),true,-1,true)
	palco.draw_set_transform(Vector2.ZERO)

func _slot(pai: Control, i: int) -> void:
	if i>=pets.equipe.size():
		var livre := _botao(pai,"Vaga %d   ·   Livre" % (i+1),Callable(),false,true)
		livre.custom_minimum_size.y = 86
		return
	var id: int = pets.equipe[i]
	var b := _botao(pai,"",_clicar_slot.bind(i),trocando)
	b.custom_minimum_size.y = 86
	var linha := _linha(b)
	linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icone := _imagem_pet(linha,id,76)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone.size_flags_vertical = SIZE_SHRINK_CENTER
	var nome := _texto(linha,("Trocar" if trocando else "Vaga %d" % (i+1))+"   ·   #%03d\n" % (id+1)+_nome(id),Color("34162b") if trocando else CLARO,20)
	nome.custom_minimum_size.x = 222
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = _nome(id)

func _celula(id: int) -> void:
	var b := Button.new()
	grade.add_child(b)
	b.custom_minimum_size = Vector2(108,101)
	var estilo := StyleBoxFlat.new()
	estilo.set_corner_radius_all(15)
	estilo.bg_color = Color("19132c")
	estilo.set_border_width_all(2)
	estilo.border_color = Color("403357")
	if id<0:
		b.disabled = true
		b.focus_mode = FOCUS_NONE
		b.add_theme_stylebox_override("disabled",estilo)
		return
	var ordem: int = pets.equipe.find(id)
	estilo.bg_color = Color("302345").lerp(Color(pets.CORES[pets.cores[id]]),0.09)
	if pagina==id or ordem>=0:
		estilo.border_color = OURO if pagina==id else VERDE
		estilo.set_border_width_all(4)
		estilo.bg_color = estilo.bg_color.lerp(estilo.border_color,0.16)
	b.add_theme_stylebox_override("normal",estilo)
	var hover := estilo.duplicate() as StyleBoxFlat
	hover.bg_color = estilo.bg_color.lightened(0.14)
	hover.border_color = OURO
	b.add_theme_stylebox_override("hover",hover)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "#%03d   ·   " % (id+1)+_nome(id)
	b.pressed.connect(_selecionar.bind(id))
	var icone := _imagem_pet(b,id,94)
	icone.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ordem>=0:
		var selo := _texto(b,str(ordem+1),Color("172737"),18)
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = VERDE
		fundo.set_corner_radius_all(12)
		selo.add_theme_stylebox_override("normal",fundo)
		selo.custom_minimum_size = Vector2(26,26)
		selo.position = Vector2(80,2)

func _selecionar(id: int) -> void:
	pagina = id
	_trocar(0)
	grade.get_child(id%POR_PAGINA).grab_focus()

func _alternar_troca() -> void:
	trocando = not trocando
	_render()

func _clicar_slot(i: int) -> void:
	if not trocando:
		_selecionar(pets.equipe[i])
	elif pagina not in pets.equipe:
		pets.equipe[i] = pagina
		lab._salvar()
		_trocar(0)

func _equipar(id: int) -> void:
	if pets.equipar(id):
		lab._salvar()
		_trocar(0)

func _incubadoras() -> void:
	var linha := _linha(self)
	for i in 4:
		var cor: int = pets.slots[i]
		var pronta: bool = pets.nascidos[i]>=0
		var tom := VERDE if pronta else (OURO if cor>=0 else Color("b293d6"))
		var v := _cartao(linha,tom,274)
		_texto(v,"Cápsula %02d" % (i+1),OURO,27)
		var tanque := preload("res://interface/capsula.gd").new()
		v.add_child(tanque)
		tanque.iniciar(pets,i)
		if cor<0:
			_texto(v,"Livre",VERDE,24)
			var botao := _botao(v,"Colocar ovo",_escolher.bind(i),false,pets.estoque.is_empty())
			botao.add_theme_stylebox_override("disabled",get_theme_stylebox("normal","Button"))
		elif pronta:
			_texto(v,pets.NOMES[cor]+"  ·  "+pets.HUMORES[pets.nascidos[i]],VERDE,20).custom_minimum_size.y = 33
			_botao(v,"Acolher",_acolher.bind(i),true)
		else:
			_texto(v,"Ovo "+pets.NOMES[cor].to_lower(),CLARO,24)
			var tempo := _texto(v,"",OURO,32)
			tempo.custom_minimum_size.y = 58
			tempo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			relogios[i] = tempo

func _escolher(i: int) -> void:
	escolhido = i
	_render()

func _ovos() -> void:
	_texto(self,"Escolha um ovo para a cápsula %02d" % (escolhido+1),OURO,27)
	var grade := GridContainer.new()
	grade.columns = 5
	grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(grade)
	for cor in pets.NOMES.size():
		var qtd: int = pets.estoque.count(cor)
		if qtd>0:
			var caixa := _cartao(grade,VERDE,219)
			_imagem(caixa,cor,-1,130)
			_botao(caixa,"%s × %d" % [pets.NOMES[cor],qtd],_inserir.bind(cor))
	_botao(self,"Cancelar",_trocar.bind(1))

func _inserir(cor: int) -> void:
	if pets.incubar(escolhido,cor):
		lab._salvar()
		_trocar(1)

func _acolher(i: int) -> void:
	if pets.recolher(i):
		pagina = pets.cores.size()-1
		lab._salvar()
		_trocar(0)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	super(delta)
	if aba!=1:
		return
	for i in relogios:
		if pets.nascidos[i]>=0:
			_render()
			return
		var t: int = pets.falta(i)
		relogios[i].text = "%02d:%02d" % [t/60,t%60]
