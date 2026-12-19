extends Control

const TEMA := preload("res://interface/tema.tres")
const FUNDO := preload("res://arte/menu_inicial.png")
const QUADROS_BESOURO: SpriteFrames = preload("res://personagem/animacoes.tres")
const QUADROS_NOVO := preload("res://personagem/novo/quadros.gd")
const VIDEO_CONFIG := preload("res://interface/video_config.gd")
const SAVE_PATH := "user://laboratorio.cfg"
const AUDIO_PATH := "user://audio.cfg"
const LARGURA_ARTE := 1344.0
const ALTURA_ARTE := 768.0

var video = VIDEO_CONFIG.new()
var save_existe := false
var save_valido := false
var modal_opcoes: ColorRect
var modal_personagem: ColorRect
var personagem_pendente := 0
var quadros_guardiao: SpriteFrames
var seletor_slider: Texture2D
var rotulo_musica: Label
var rotulo_efeitos: Label
var volume_musica: HSlider
var volume_efeitos: HSlider
var modo_tela: OptionButton
var resolucao: OptionButton


func _ready() -> void:
	theme = TEMA
	video.iniciar(get_window())
	quadros_guardiao = QUADROS_NOVO.criar()
	_verificar_save()
	_montar()


func _verificar_save() -> void:
	save_existe = FileAccess.file_exists(SAVE_PATH)
	var dados := ConfigFile.new()
	save_valido = save_existe and dados.load(SAVE_PATH) == OK and not dados.get_sections().is_empty()


func _montar() -> void:
	var fundo := TextureRect.new()
	fundo.texture = FUNDO
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)

	# A imagem fornecida contém a arte e as legendas. Estas áreas transparentes
	# tornam os cinco botões desenhados nela clicáveis e navegáveis pelo teclado.
	_criar_area("Jogar",Rect2(496,312,348,116),_jogar)
	_criar_area("Opções",Rect2(506,436,322,84),_abrir_opcoes)
	_criar_area("Sair",Rect2(506,531,322,84),_confirmar_sair)
	_criar_area("Novo jogo",Rect2(897,300,278,80),_novo_jogo)
	_criar_area("Carregar jogo",Rect2(897,380,278,82),_carregar_jogo)
	_montar_opcoes()
	_montar_seletor_personagem()


func _criar_area(rotulo: String, area: Rect2, acao: Callable) -> Button:
	var botao := Button.new()
	botao.name = rotulo.replace(" ","")
	botao.anchor_left = area.position.x/LARGURA_ARTE
	botao.anchor_top = area.position.y/ALTURA_ARTE
	botao.anchor_right = (area.position.x+area.size.x)/LARGURA_ARTE
	botao.anchor_bottom = (area.position.y+area.size.y)/ALTURA_ARTE
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	botao.focus_mode = Control.FOCUS_ALL
	botao.tooltip_text = rotulo
	botao.pressed.connect(acao)

	var invisivel := StyleBoxEmpty.new()
	botao.add_theme_stylebox_override("normal",invisivel)
	botao.add_theme_stylebox_override("disabled",invisivel)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1.0,0.78,0.38,0.08)
	hover.border_color = Color(1.0,0.78,0.38,0.32)
	hover.set_border_width_all(2)
	hover.set_corner_radius_all(18)
	botao.add_theme_stylebox_override("hover",hover)
	botao.add_theme_stylebox_override("focus",hover)
	var pressionado := StyleBoxFlat.new()
	pressionado.bg_color = Color(1.0,0.78,0.38,0.15)
	pressionado.border_color = Color(1.0,0.78,0.38,0.55)
	pressionado.set_border_width_all(3)
	pressionado.set_corner_radius_all(18)
	botao.add_theme_stylebox_override("pressed",pressionado)
	for estado in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
		botao.add_theme_color_override(estado,Color(0,0,0,0))
	add_child(botao)
	return botao


func _montar_opcoes() -> void:
	modal_opcoes = ColorRect.new()
	modal_opcoes.color = Color(0.035,0.02,0.06,0.78)
	modal_opcoes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_opcoes.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_opcoes.visible = false
	add_child(modal_opcoes)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_opcoes.add_child(centro)

	var cartao := PanelContainer.new()
	cartao.theme_type_variation = &"Cartao"
	cartao.custom_minimum_size = Vector2(730,650)
	centro.add_child(cartao)

	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation",14)
	cartao.add_child(lista)
	var titulo := _texto(lista,"OPÇÕES",34,Color("ffce72"))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subtitulo := _texto(lista,"Preferências locais deste computador",18,Color("d8c9e5"))
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var audio := ConfigFile.new()
	audio.load(AUDIO_PATH)
	var musica := float(audio.get_value("som","musica",55.0))
	var efeitos := float(audio.get_value("som","efeitos",75.0))
	rotulo_musica = _texto(lista,"Música   %d%%" % roundi(musica),19,Color("f1e4f5"))
	volume_musica = HSlider.new()
	volume_musica.min_value = 0
	volume_musica.max_value = 100
	volume_musica.step = 1
	volume_musica.custom_minimum_size.y = 42
	volume_musica.value = musica
	_estilizar_slider(volume_musica)
	lista.add_child(volume_musica)
	volume_musica.value_changed.connect(_salvar_musica)

	rotulo_efeitos = _texto(lista,"Efeitos sonoros   %d%%" % roundi(efeitos),19,Color("f1e4f5"))
	volume_efeitos = HSlider.new()
	volume_efeitos.min_value = 0
	volume_efeitos.max_value = 100
	volume_efeitos.step = 1
	volume_efeitos.custom_minimum_size.y = 42
	volume_efeitos.value = efeitos
	_estilizar_slider(volume_efeitos)
	lista.add_child(volume_efeitos)
	volume_efeitos.value_changed.connect(_salvar_efeitos)

	_texto(lista,"Modo de exibição",19,Color("f1e4f5"))
	modo_tela = OptionButton.new()
	modo_tela.custom_minimum_size.y = 52
	modo_tela.add_item("Tela cheia")
	modo_tela.add_item("Janela")
	modo_tela.select(0 if video.tela_cheia else 1)
	lista.add_child(modo_tela)
	modo_tela.item_selected.connect(_definir_modo)

	resolucao = OptionButton.new()
	resolucao.custom_minimum_size.y = 52
	lista.add_child(resolucao)
	_atualizar_resolucoes()
	resolucao.item_selected.connect(_definir_resolucao)

	var controles := _texto(lista,"Atalhos: Esc → Atalhos das habilidades. Na primeira entrada, o jogo oferece a configuração inicial.",16,Color("c9b8d6"))
	controles.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controles.custom_minimum_size.y = 50

	var voltar := Button.new()
	voltar.text = "VOLTAR AO MENU"
	voltar.custom_minimum_size.y = 58
	voltar.theme_type_variation = &"Principal"
	voltar.pressed.connect(_fechar_opcoes)
	lista.add_child(voltar)


func _montar_seletor_personagem() -> void:
	modal_personagem = ColorRect.new()
	modal_personagem.name = "SeletorPersonagem"
	modal_personagem.color = Color(0.035,0.02,0.06,0.84)
	modal_personagem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_personagem.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_personagem.visible = false
	modal_personagem.z_index = 30
	add_child(modal_personagem)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_personagem.add_child(centro)
	var cartao := PanelContainer.new()
	cartao.theme = TEMA
	cartao.theme_type_variation = &"Cartao"
	cartao.custom_minimum_size = Vector2(930,610)
	centro.add_child(cartao)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation",12)
	cartao.add_child(coluna)
	var titulo := _texto(coluna,"ESCOLHA SEU PERSONAGEM",32,Color("ffce72"))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subtitulo := _texto(coluna,"Escolha quem vai explorar o Terrário Contaminado.",18,Color("d8c9e5"))
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var opcoes := HBoxContainer.new()
	opcoes.add_theme_constant_override("separation",18)
	opcoes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(opcoes)
	_criar_cartao_personagem(opcoes,"Besouro atual","Movimentos e ataques completos.",QUADROS_BESOURO,"repouso_frente",0)
	_criar_cartao_personagem(opcoes,"Novo personagem","Movimento e repouso próprios. Os ataques usam poses provisórias até recebermos os sprites de combate.",quadros_guardiao,"repouso_frente",1)

	var voltar := Button.new()
	voltar.text = "VOLTAR AO MENU"
	voltar.custom_minimum_size.y = 54
	voltar.pressed.connect(func(): modal_personagem.hide())
	coluna.add_child(voltar)


func _criar_cartao_personagem(pai: Control, nome: String, descricao: String, quadros: SpriteFrames, animacao: StringName, id: int) -> void:
	var moldura := PanelContainer.new()
	moldura.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	moldura.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("281c37")
	estilo.border_color = Color("b68250")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(18)
	estilo.set_content_margin_all(14)
	moldura.add_theme_stylebox_override("panel",estilo)
	pai.add_child(moldura)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation",10)
	moldura.add_child(coluna)
	var titulo := _texto(coluna,nome,23,Color("ffce72"))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var retrato := TextureRect.new()
	retrato.texture = quadros.get_frame_texture(animacao,0)
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.custom_minimum_size = Vector2(270,250)
	retrato.size_flags_vertical = Control.SIZE_EXPAND_FILL
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(retrato)
	var timer := Timer.new()
	timer.wait_time = 1.0/maxf(1.0,quadros.get_animation_speed(animacao))
	timer.autostart = true
	timer.timeout.connect(_avancar_retrato.bind(retrato,quadros,animacao,{"frame":0}))
	coluna.add_child(timer)
	var detalhe := _texto(coluna,descricao,15,Color("d8c9e5"))
	detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalhe.custom_minimum_size.y = 48
	var escolher := Button.new()
	escolher.text = "ESCOLHER"
	escolher.custom_minimum_size.y = 54
	escolher.theme_type_variation = &"Principal"
	escolher.pressed.connect(_selecionar_personagem.bind(id))
	coluna.add_child(escolher)


func _avancar_retrato(retrato: TextureRect, quadros: SpriteFrames, animacao: StringName, estado: Dictionary) -> void:
	if not is_instance_valid(retrato) or not retrato.is_visible_in_tree():
		return
	var total := quadros.get_frame_count(animacao)
	if total <= 1:
		return
	estado["frame"] = (int(estado.get("frame",0))+1)%total
	retrato.texture = quadros.get_frame_texture(animacao,int(estado["frame"]))


func _texto(pai: Control, conteudo: String, tamanho: int, cor: Color) -> Label:
	var rotulo := Label.new()
	rotulo.text = conteudo
	rotulo.add_theme_font_size_override("font_size",tamanho)
	rotulo.add_theme_color_override("font_color",cor)
	pai.add_child(rotulo)
	return rotulo


func _jogar() -> void:
	_verificar_save()
	if save_valido:
		_carregar_jogo()
	else:
		_novo_jogo()


func _novo_jogo() -> void:
	modal_personagem.show()


func _selecionar_personagem(id: int) -> void:
	personagem_pendente = clampi(id,0,1)
	modal_personagem.hide()
	if save_existe:
		var confirmar := ConfirmationDialog.new()
		confirmar.theme = TEMA
		confirmar.title = "Começar um novo jogo?"
		confirmar.dialog_text = "O save atual será copiado para um backup antes de iniciar o novo progresso."
		confirmar.confirmed.connect(_confirmar_novo_jogo)
		add_child(confirmar)
		confirmar.get_ok_button().text = "Fazer backup e começar"
		confirmar.get_cancel_button().text = "Voltar"
		confirmar.popup_centered(Vector2i(720,260))
	else:
		_iniciar_novo_jogo()


func _confirmar_novo_jogo() -> void:
	if save_existe:
		var backup := "user://laboratorio_backup_%d.cfg" % Time.get_unix_time_from_system()
		var origem := ProjectSettings.globalize_path(SAVE_PATH)
		var destino := ProjectSettings.globalize_path(backup)
		var copia := DirAccess.copy_absolute(origem,destino)
		if copia != OK:
			_mostrar_aviso("Não foi possível criar o backup do save. O novo jogo não foi iniciado.")
			return
		var remocao := DirAccess.remove_absolute(origem)
		if remocao != OK:
			_mostrar_aviso("O backup foi criado, mas não foi possível reiniciar o save atual.")
			return
	_iniciar_novo_jogo()


func _iniciar_novo_jogo() -> void:
	var dados := ConfigFile.new()
	dados.set_value("jogador","personagem",personagem_pendente)
	var erro := dados.save(SAVE_PATH)
	if erro != OK:
		_mostrar_aviso("Não foi possível iniciar o save. Código: %d." % erro)
		return
	_abrir_jogo()


func _carregar_jogo() -> void:
	_verificar_save()
	if not save_valido:
		_mostrar_aviso("Não há um save válido para carregar. Escolha NOVO JOGO para começar.")
		return
	_abrir_jogo()


func _abrir_jogo() -> void:
	var erro := get_tree().change_scene_to_file("res://principal.tscn")
	if erro != OK:
		_mostrar_aviso("Não foi possível abrir o laboratório. Código: %d." % erro)


func _abrir_opcoes() -> void:
	modal_opcoes.show()
	modo_tela.grab_focus()


func _fechar_opcoes() -> void:
	modal_opcoes.hide()


func _confirmar_sair() -> void:
	var confirmar := ConfirmationDialog.new()
	confirmar.theme = TEMA
	confirmar.title = "Sair do jogo?"
	confirmar.dialog_text = "Deseja fechar Insect Kingdom?"
	confirmar.confirmed.connect(get_tree().quit)
	add_child(confirmar)
	confirmar.get_ok_button().text = "Sair"
	confirmar.get_cancel_button().text = "Voltar"
	confirmar.popup_centered(Vector2i(520,210))


func _salvar_musica(valor: float) -> void:
	_gravar_volume("musica",valor,rotulo_musica,"Música")


func _salvar_efeitos(valor: float) -> void:
	_gravar_volume("efeitos",valor,rotulo_efeitos,"Efeitos sonoros")


func _gravar_volume(chave: String, valor: float, rotulo: Label, titulo: String) -> void:
	rotulo.text = "%s   %d%%" % [titulo,roundi(valor)]
	var dados := ConfigFile.new()
	if FileAccess.file_exists(AUDIO_PATH):
		dados.load(AUDIO_PATH)
	dados.set_value("som","musica",valor if chave=="musica" else float(dados.get_value("som","musica",55.0)))
	dados.set_value("som","efeitos",valor if chave=="efeitos" else float(dados.get_value("som","efeitos",75.0)))
	dados.save(AUDIO_PATH)


func _estilizar_slider(barra: HSlider) -> void:
	if seletor_slider == null:
		var imagem := Image.create(24,24,false,Image.FORMAT_RGBA8)
		for y in 24:
			for x in 24:
				var distancia := Vector2(x-11.5,y-11.5).length()
				var cor := Color(0,0,0,0)
				if distancia <= 10.8:
					cor = Color("281b35") if distancia > 8.5 else (Color("ffca69") if distancia > 5.5 else Color("fff0c7"))
				imagem.set_pixel(x,y,cor)
		seletor_slider = ImageTexture.create_from_image(imagem)
	barra.add_theme_icon_override("grabber",seletor_slider)
	barra.add_theme_icon_override("grabber_highlight",seletor_slider)


func _definir_modo(indice: int) -> void:
	video.tela_cheia = indice == 0
	video.aplicar()
	_atualizar_resolucoes()


func _atualizar_resolucoes() -> void:
	if not resolucao:
		return
	resolucao.clear()
	for opcao in video.resolucoes():
		resolucao.add_item("%d × %d" % [opcao.x,opcao.y])
		var i := resolucao.item_count-1
		resolucao.set_item_metadata(i,opcao)
		if opcao == video.tamanho:
			resolucao.select(i)
	resolucao.disabled = video.tela_cheia


func _definir_resolucao(indice: int) -> void:
	if indice < 0:
		return
	video.tamanho = resolucao.get_item_metadata(indice)
	video.aplicar()


func _mostrar_aviso(mensagem: String) -> void:
	var aviso := AcceptDialog.new()
	aviso.theme = TEMA
	aviso.title = "Insect Kingdom"
	aviso.dialog_text = mensagem
	add_child(aviso)
	aviso.popup_centered(Vector2i(700,230))
