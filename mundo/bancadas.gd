extends CanvasLayer

const TEMA := preload("res://interface/tema.tres")
const Palco := preload("res://interface/palco.gd")
const Posicionamento := preload("res://interface/posicionamento.gd")
const OURO := Color("ffcf74")
const VERDE := Color("92f4d8")
const Rota := preload("res://interface/rota.gd")
const ESTUDOS := ["Quitina dos chifres", "Fibras motoras", "Ressonância sísmica"]
const EFEITOS := ["+4 de dano nas chifradas", "−0,15 s na recarga da investida", "+10 de dano no impacto carregado"]

@onready var expedicao := $"../Expedicao"
var pets := preload("res://mundo/pets.gd").new()
var clinica := preload("res://interface/clinica.gd").new()
var loja := preload("res://interface/loja_pets.gd").new()
var seguidores := {}
var tempo_combate := 0.0
var proxima_acao := 2.5
var proximo_pet := 0
var ovos_mapa: Array[Sprite2D] = []
var visores := []
var arquivo := "user://laboratorio.cfg"
var presente_teste_recebido := false
var pontos := 3
var seiva: int:
	get: return b.feira.seiva
	set(valor): b.feira.seiva = valor
var aberta := -1
var salvo := true
var uso := Button.new()
var faixa := Label.new()
var fundo := ColorRect.new()
var lista := VBoxContainer.new()
@onready var b: Besouro = $"../Besouro"
@onready var mapa: Sprite2D = $"../Laboratorio/Mapa"
@onready var painel = $"../Painel"
@onready var postos := [$"../Laboratorio/Missoes", $"../Laboratorio/Melhorias", $"../Laboratorio/Mapa/Veterinaria", $"../Laboratorio/Mapa/Petshop"]


func _ready() -> void:
	var dados := ConfigFile.new()
	var encontrou_save := dados.load(arquivo) == OK
	b.definir_personagem(clampi(int(dados.get_value("jogador","personagem",0)),0,1))
	if encontrou_save:
		pontos = maxi(0,int(dados.get_value("lab","pontos",3)))
		presente_teste_recebido = bool(dados.get_value("teste","presente_sala_especial",false))
		for i in ESTUDOS.size():
			b.combate.pesquisa[i] = clampi(int(dados.get_value("lab",ESTUDOS[i],0)),0,3)
	pets.carregar(dados)
	b.feira.iniciar(self,b,pets,0,dados)
	var nasceu := pets.nascer()
	var ambiente := mapa.get_node("Ambiente")
	for x in ambiente.INCUBADORAS:
		var ovo := Sprite2D.new()
		ovo.position = Vector2(x,81)
		ovo.scale = Vector2.ONE*0.126
		ovo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mapa.add_child(ovo)
		# O vidro e as bolhas de Ambiente ficam na frente da casca.
		mapa.move_child(ovo,ambiente.get_index())
		ovos_mapa.append(ovo)
		var visor := preload("res://mundo/visor_incubadora.gd").new()
		visor.position = Vector2(x,139)
		mapa.add_child(visor)
		visores.append(visor)
	if nasceu or (encontrou_save and not dados.has_section("slimes")):
		_salvar()
	else:
		_atualizar_pets()
	b.combate.som.connect(_contato)
	uso.theme = TEMA
	uso.theme_type_variation = "Principal"
	uso.focus_mode = Control.FOCUS_NONE
	uso.custom_minimum_size = Vector2(320,60)
	uso.pressed.connect(_abrir)
	uso.hide()
	add_child(uso)
	faixa.theme = TEMA
	faixa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	faixa.add_theme_color_override("font_color",OURO)
	faixa.add_theme_constant_override("outline_size",9)
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(faixa)
	fundo.theme = TEMA
	fundo.color = Color("10091dcc")
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var palco := Palco.new()
	fundo.add_child(palco)
	var centro := CenterContainer.new()
	palco.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caixa := PanelContainer.new()
	caixa.theme_type_variation = "Cartao"
	centro.add_child(caixa)
	lista.custom_minimum_size.x = 910
	lista.add_theme_constant_override("separation",20)
	caixa.add_child(lista)
	caixa.add_child(clinica)
	clinica.iniciar(self)
	clinica.hide()
	caixa.add_child(loja)
	loja.iniciar(self)
	loja.hide()
	fundo.hide()


func _salvar(atualizar_pets := true) -> void:
	var dados := ConfigFile.new()
	if FileAccess.file_exists(arquivo):
		dados.load(arquivo)
	dados.set_value("jogador","personagem",b.personagem_id)
	dados.set_value("lab","pontos",pontos)
	dados.set_value("teste","presente_sala_especial",presente_teste_recebido)
	b.feira.gravar(dados)
	for placa in expedicao.equipe.get_children():
		if is_instance_valid(placa.jogador) and placa.jogador!=b and not placa.jogador.remoto:
			placa.jogador.feira.gravar(dados)
	for i in ESTUDOS.size():
		dados.set_value("lab",ESTUDOS[i],b.combate.pesquisa[i])
	pets.gravar(dados)
	salvo = dados.save(arquivo) == OK
	if atualizar_pets:
		_atualizar_pets()


func conceder_ovo_teste() -> int:
	if presente_teste_recebido:
		return -1
	var cor := randi_range(0,pets.CORES.size()-1)
	pets.estoque.append(cor)
	presente_teste_recebido = true
	_salvar()
	return cor


func _atualizar_pets() -> void:
	mapa.get_node("Terrario").atualizar(pets)
	if has_node("../Cooperativo"):
		get_node("../Cooperativo").atualizar_pets()
	for i in 4:
		var ovo := ovos_mapa[i]
		if pets.slots[i]<0:
			ovo.texture = null
			ovo.material = null
		else:
			pets.pintar(ovo,pets.slots[i],-1)
			ovo.material.set_shader_parameter("imerso",true)
			ovo.material.set_shader_parameter("eclodido",pets.nascidos[i]>=0)
	_atualizar_visores()
	for id in seguidores.keys():
		if id not in pets.equipe or pets.equipe.find(id)!=seguidores[id].get_meta("ordem"):
			seguidores[id].queue_free()
			seguidores.erase(id)
	for id in pets.equipe:
		if seguidores.has(id):
			pets.Acessorios.aplicar(seguidores[id].corpo,pets.visual(id),pets.humores[id])
			continue
		var pet := preload("res://mundo/seguidor.gd").new()
		var ordem := pets.equipe.find(id)
		pet.set_meta("ordem",ordem)
		mapa.get_parent().add_child(pet)
		seguidores[id] = pet
		pet.iniciar(pets,id,ordem,b)



func _perto() -> int:
	if expedicao.sala>=0 or expedicao.carregando:
		return -1
	var perto := -1
	var menor := INF
	for i in postos.size():
		var d: Vector2 = b.global_position - postos[i].global_position
		if absf(d.x) < (195 if i == 0 else 132) and d.y >= -35 and d.y < 165 and d.length_squared() < menor:
			perto = i
			menor = d.length_squared()
	return perto


func _input(evento: InputEvent) -> void:
	if b.menu_rede:
		return
	if aberta >= 0 and evento.is_action_pressed("pausar"):
		_fechar()
	elif not get_tree().paused and evento.is_action_pressed("interagir") and _perto() >= 0:
		_abrir()
	else:
		return
	get_viewport().set_input_as_handled()


func _abrir() -> void:
	if get_tree().paused or painel.bloqueado_local() or _perto() < 0 or b.combate.ativo():
		return
	aberta = _perto()
	painel.get_node("%Direcional").soltar()
	painel.process_mode = Node.PROCESS_MODE_DISABLED
	painel.hide()
	painel.bloquear_mundo("bancada",true)
	uso.hide()
	faixa.hide()
	fundo.show()
	lista.visible = aberta < 2
	clinica.visible = aberta == 2
	loja.visible = aberta == 3
	if aberta == 3:
		loja.abrir()
	elif aberta == 2:
		clinica.abrir()
	else:
		_menu()


func _fechar() -> void:
	aberta = -1
	fundo.hide()
	painel.show()
	painel.process_mode = Node.PROCESS_MODE_ALWAYS
	painel.bloquear_mundo("bancada",false)


func _texto(pai: Control, conteudo: String, tamanho: int, cor: Color) -> void:
	var rotulo := Label.new()
	rotulo.text = conteudo
	rotulo.add_theme_font_size_override("font_size",tamanho)
	rotulo.add_theme_color_override("font_color",cor)
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(rotulo)


func _botao(pai: Control, nome: String, acao: Callable, bloqueado := false) -> Button:
	var botao := Button.new()
	botao.text = nome
	botao.custom_minimum_size = Vector2(222,62)
	botao.disabled = bloqueado
	if not bloqueado and pai != lista:
		botao.theme_type_variation = "Principal"
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


func _menu(mensagem := "") -> void:
	for item in lista.get_children():
		lista.remove_child(item)
		item.queue_free()
	if aberta==0:
		_mural()
		return
	var cabecalho := HBoxContainer.new()
	cabecalho.add_theme_constant_override("separation",24)
	lista.add_child(cabecalho)
	_texto(cabecalho,"Aprimoramentos científicos",36,OURO)
	_texto(cabecalho,"%d pts de pesquisa" % pontos,24,VERDE)
	if mensagem.is_empty():
		mensagem = "Cada estudo tem três níveis. Os efeitos se acumulam."
	if not salvo:
		mensagem = "Não foi possível salvar. O progresso vale apenas nesta sessão."
	_texto(lista,mensagem,22,Color("e2cde9"))
	for i in 3:
		lista.add_child(HSeparator.new())
		var linha := HBoxContainer.new()
		lista.add_child(linha)
		var coluna := VBoxContainer.new()
		coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(coluna)
		var nivel: int = b.combate.pesquisa[i]
		_texto(coluna,ESTUDOS[i]+"    •    Nível %d/3" % nivel,26,VERDE)
		_texto(coluna,EFEITOS[i],22,Color.WHITE)
		var custo := "Nível máximo" if nivel == 3 else "Estudar  •  %d pt%s" % [nivel+1,"s" if nivel else ""]
		_botao(linha,custo,_comprar.bind(i),nivel == 3 or pontos <= nivel)
	_botao(lista,"Voltar ao laboratório   ·   Esc",_fechar).grab_focus()

func _mural() -> void:
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation",24)
	lista.add_child(topo)
	_texto(topo,"Expedições",38,OURO)
	_texto(topo,"Laboratório    •    Área segura",23,VERDE)
	lista.add_child(HSeparator.new())
	_texto(lista,"Terrário Contaminado",34,Color.WHITE)
	var rota := Rota.new()
	rota.custom_minimum_size = Vector2(980,358)
	lista.add_child(rota)
	var legenda := HBoxContainer.new()
	lista.add_child(legenda)
	_texto(legenda,"►   Entrada",23,Rota.VERDE)
	_texto(legenda,"★   Sala especial",23,Rota.OURO)
	_texto(legenda,"◆   Chefe",23,Rota.AZUL)
	_texto(lista,"Só a sala especial permite voltar à sala anterior.",22,Color("e4d7f6"))
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation",20)
	lista.add_child(botoes)
	_botao(botoes,"Voltar   ·   Esc",_fechar).theme_type_variation = &""
	var marcar := _botao(botoes,"Cancelar expedição" if expedicao.marcada else "Marcar expedição",expedicao.marcar)
	marcar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marcar.grab_focus()

func _comprar(i: int) -> void:
	var custo: int = b.combate.pesquisa[i]+1
	if aberta != 1 or custo > 3 or pontos < custo:
		return
	pontos -= custo
	b.combate.pesquisa[i] += 1
	_salvar()
	_menu("Estudo concluído. "+EFEITOS[i]+".")


func _contato(evento: String) -> void:
	if evento=="acerto" and not seguidores.is_empty():
		tempo_combate = 2.0

func _atualizar_visores() -> void:
	for i in visores.size():
		visores[i].atualizar(-1 if pets.slots[i]<0 else (0 if pets.nascidos[i]>=0 else pets.falta(i)))

func _process(delta: float) -> void:
	if pets.nascer():
		_salvar()
	else:
		_atualizar_visores()
	if not get_tree().paused:
		var tempo: float = mapa.get_node("Ambiente").tempo
		for i in ovos_mapa.size():
			var ovo := ovos_mapa[i]
			if ovo.texture:
				var fase := tempo*(1.36+0.08*i)+i*2.2
				ovo.position.y = 81.0+(2.0 if pets.nascidos[i]>=0 else 4.3)*sin(fase)
				ovo.rotation = 0.095*sin(fase*0.75+0.9)
		var ocupados := []
		for id in pets.equipe:
			var pet = seguidores[id]
			pet.seguir(b,delta,ocupados)
			ocupados.append(pet.global_position)
		if tempo_combate>0 and not seguidores.is_empty():
			tempo_combate = maxf(0,tempo_combate-delta)
			proxima_acao -= delta
			if proxima_acao<=0:
				seguidores[pets.equipe[proximo_pet%pets.equipe.size()]].habilidade()
				proximo_pet += 1
				proxima_acao = randf_range(5.0,8.0)
		else:
			proxima_acao = 2.5
	if get_tree().paused:
		uso.hide()
		faixa.hide()
		return
	var posto := _perto()
	uso.visible = posto >= 0 and not b.combate.ativo()
	if uso.visible:
		uso.text = painel.get_node("%Teclas").nome_atalho("interagir") + ["   •   Escolher expedição","   •   Falar com a cientista","   •   Falar com a veterinária","   •   Abrir loja pet"][posto]
		uso.reset_size()
		Posicionamento.colocar(uso,Vector2(0.5,1),Vector2(-uso.size.x/2,-218),uso.size)
	faixa.visible = not salvo
	if not salvo:
		faixa.text = "Progresso não salvo"
		faixa.reset_size()
		Posicionamento.colocar(faixa,Vector2(0.5,1),Vector2(-faixa.size.x/2,-125),faixa.size)
