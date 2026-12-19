extends CanvasLayer
## Este nó continua ativo durante a pausa para receber Esc e os botões.

signal reinicio_solicitado
signal colisoes_alteradas(visiveis: bool)
signal ritmo_alterado(valor: float)
signal direcional_movido(direcao: Vector2)
signal sair_solicitado

const ICONE_JANELA := preload("res://interface/icones/janela.svg")
const ICONE_TELA_CHEIA := preload("res://interface/icones/tela_cheia.svg")
const VideoConfig := preload("res://interface/video_config.gd")
const TEMA := preload("res://interface/tema.tres")

@export var mostrar_direcional := false  ## Permite testar o direcional no computador.
var treino_disponivel := true
var configuracao_inicial := false
var video := VideoConfig.new()
var comandos_toque: Array[TouchScreenButton] = []
var bloqueios_locais := {}

func bloqueado_local() -> bool:
	return not bloqueios_locais.is_empty()

func bloquear_mundo(origem: String, ativo: bool) -> void:
	var jogador = get_node("../Besouro")
	var rede = get_node_or_null("../Cooperativo")
	if ativo:
		if rede and rede.canal:
			bloqueios_locais[origem] = true
			jogador.menu_local = true
			jogador.velocity = Vector2.ZERO
		else:
			get_tree().paused = true
	elif bloqueios_locais.erase(origem):
		jogador.menu_local = bloqueado_local()
	else:
		get_tree().paused = false


func _ready() -> void:
	video.iniciar(get_window())
	_atualizar_tela()
	%VideoMenu.iniciar(video)
	%VideoMenu.voltar.connect(_mostrar_video.bind(false))
	%VideoMenu.alterado.connect(_atualizar_tela)
	%Video.pressed.connect(_mostrar_video.bind(true))
	%EditarTeclas.pressed.connect(_mostrar_teclas.bind(true))
	%Teclas.voltar.connect(_fechar_teclas)
	%Teclas.alterados.connect(_legenda_teclas)
	_legenda_teclas()
	_configurar_volume(%VolumeMusica, %Musica, "Música")
	_configurar_volume(%VolumeEfeitos, %Efeitos, "Efeitos sonoros e ambiente")
	%Pausar.pressed.connect(_alternar_pausa)
	%Continuar.pressed.connect(_alternar_pausa)
	%Reiniciar.pressed.connect(_reiniciar)
	%ReiniciarPausa.pressed.connect(_reiniciar)
	_adicionar_botao_saida()
	%TelaCheia.pressed.connect(_alternar_tela)
	%Colisoes.toggled.connect(colisoes_alteradas.emit)
	%Ritmo.value_changed.connect(_definir_ritmo)
	%Direcional.movido.connect(direcional_movido.emit)
	var toque := mostrar_direcional or DisplayServer.is_touchscreen_available()
	if mostrar_direcional and not DisplayServer.is_touchscreen_available():
		Input.emulate_touch_from_mouse = true
	%Direcional.visible = toque
	%AjudaToque.visible = toque
	%Atalhos.visible = not toque
	if toque:
		_criar_comandos()
		get_viewport().size_changed.connect(_ajustar_toque)
		_ajustar_toque()
	if %Teclas.precisa_configurar() and get_tree().current_scene == get_parent():
		configuracao_inicial = true
		%Teclas.iniciar_configuracao_inicial()
		%Pausa.visible = true
		%Menu.visible = false
		%Teclas.visible = true
		bloquear_mundo("configuracao_inicial",true)


func _adicionar_botao_saida() -> void:
	var itens := %Menu.get_node("Itens") as VBoxContainer
	itens.add_child(HSeparator.new())
	var sair := Button.new()
	sair.text = "Salvar e fechar o jogo"
	sair.tooltip_text = "Gravar o progresso deste jogador e encerrar"
	sair.custom_minimum_size = Vector2(340,62)
	sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sair.theme_type_variation = &"Principal"
	sair.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	itens.add_child(sair)
	var confirmar := ConfirmationDialog.new()
	confirmar.title = "Salvar e sair?"
	confirmar.dialog_text = "O progresso local será salvo antes de fechar. Se você for o anfitrião, os outros jogadores serão desconectados."
	confirmar.theme = TEMA
	confirmar.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(confirmar)
	confirmar.get_ok_button().text = "Salvar e fechar"
	confirmar.get_cancel_button().text = "Continuar jogando"
	sair.pressed.connect(confirmar.popup_centered.bind(Vector2i(760,280)))
	confirmar.confirmed.connect(sair_solicitado.emit)


func informar_falha_salvamento() -> void:
	var aviso := AcceptDialog.new()
	aviso.title = "Save não concluído"
	aviso.dialog_text = "Não foi possível gravar o progresso. O jogo continua aberto para você tentar novamente."
	aviso.theme = TEMA
	aviso.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(aviso)
	aviso.popup_centered(Vector2i(680,220))


func _configurar_volume(barra: HSlider, legenda: Label, nome: String) -> void:
	var exibir := func(valor: float):
		legenda.text = "%s   %d%%" % [nome, roundi(valor)]
	barra.value_changed.connect(exibir)
	exibir.call(barra.value)
	barra.get_parent().get_node("Menos").pressed.connect(func(): barra.value -= 5)
	barra.get_parent().get_node("Mais").pressed.connect(func(): barra.value += 5)


func _criar_comandos() -> void:
	var comandos := ["golpear", "investir", "defender", "impacto", "treinar", "esquivar"]
	var textos := ["Chifres", "Investida", "Casco", "Impacto", "Treino", "Esquiva"]
	var centros := [Vector2(1550,900), Vector2(1398,900), Vector2(1474,760), Vector2(1322,760), Vector2(1550,625), Vector2(1246,900)]
	for i in comandos.size():
		var botao := TouchScreenButton.new()
		botao.position = centros[i]
		botao.action = comandos[i]
		var disco := CircleShape2D.new()
		disco.radius = 65
		botao.shape = disco
		botao.process_mode = Node.PROCESS_MODE_PAUSABLE
		$Quadro.add_child(botao)
		comandos_toque.append(botao)
		$Quadro.move_child(botao, %Direcional.get_index())
		botao.draw.connect(func():
			botao.draw_circle(Vector2.ZERO, 63, Color("572967ea") if botao.is_pressed() else Color("211431ce"))
			botao.draw_arc(Vector2.ZERO, 63, 0, TAU, 64, Color("ffcc6f"), 3, true)
			botao.draw_string(ThemeDB.fallback_font, Vector2(-62,7), textos[i], HORIZONTAL_ALIGNMENT_CENTER,124,22)
		)


func _ajustar_toque() -> void:
	var deslocamento := get_viewport().get_visible_rect().size - Vector2(1672,1088)
	for botao in comandos_toque:
		botao.set_meta("deslocamento_base",botao.get_meta("deslocamento_base",botao.position))
		botao.position = Vector2(botao.get_meta("deslocamento_base")) + deslocamento


func _mostrar_teclas(aberto: bool) -> void:
	%Menu.visible = not aberto
	%Teclas.visible = aberto
	if aberto:
		%Teclas.botoes["golpear"].grab_focus()
	else:
		%EditarTeclas.grab_focus()


func _fechar_teclas() -> void:
	if configuracao_inicial:
		configuracao_inicial = false
		%Teclas.concluir_configuracao_inicial()
		%Teclas.hide()
		%Menu.show()
		%VideoMenu.hide()
		%Pausa.hide()
		bloquear_mundo("configuracao_inicial",false)
		%Direcional.set_process_input(true)
		return
	_mostrar_teclas(false)


func _mostrar_video(aberto: bool) -> void:
	%Menu.visible = not aberto
	%VideoMenu.visible = aberto
	if aberto:
		%VideoMenu.get_node("%Modo").grab_focus()
	else:
		%Video.grab_focus()


func habilitar_treino(ativo: bool) -> void:
	treino_disponivel = ativo
	for botao in $Quadro.get_children():
		if botao is TouchScreenButton and botao.action == "treinar":
			botao.visible = ativo
	_legenda_teclas()


func _legenda_teclas() -> void:
	var texto := "WASD  Correr    %s  Esquiva    %s  Chifres    %s  Investida    %s  Casco    %s  Impacto    T  Treino    Esc  Menu"
	if not treino_disponivel:
		texto = texto.replace("    T  Treino","")
	var legenda: Label = %Atalhos.get_node("Comandos")
	legenda.text = texto % [%Teclas.nome_atalho("esquivar"),%Teclas.nome_atalho("golpear"),%Teclas.nome_atalho("investir"),%Teclas.nome_atalho("defender"),%Teclas.nome_atalho("impacto")]
	var fonte := legenda.get_theme_font("font")
	var largura := fonte.get_string_size(legenda.text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	legenda.add_theme_font_size_override("font_size",mini(20,floori(19950/maxf(largura,1))))


func _input(evento: InputEvent) -> void:
	if %Teclas.is_visible_in_tree() and (evento is InputEventKey or evento is InputEventMouseButton):
		if %Teclas.capturar(evento):
			get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("pausar"):
		_alternar_pausa()
	elif evento.is_action_pressed("reiniciar"):
		_reiniciar()
	elif evento.is_action_pressed("colisoes"):
		%Colisoes.button_pressed = not %Colisoes.button_pressed
	elif evento.is_action_pressed("tela_cheia"):
		_alternar_tela()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(aviso: int) -> void:
	if aviso == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		%Direcional.soltar()


func _alternar_pausa() -> void:
	if configuracao_inicial:
		return
	if %Teclas.visible:
		%Teclas.sair()
		return
	if %VideoMenu.visible:
		_mostrar_video(false)
		return
	if get_tree().paused and not %Pausa.visible:
		return
	%Direcional.soltar()
	var abrir: bool = not %Pausa.visible
	if abrir:
		# Recoloca o painel principal em primeiro plano. Se outro submenu foi
		# fechado por Esc, não deixe a sobreposição escura sem conteúdo visível.
		%Menu.show()
		%Teclas.hide()
		%VideoMenu.hide()
	bloquear_mundo("pausa",abrir)
	%Pausa.visible = abrir
	%Direcional.set_process_input(not abrir)


func _reiniciar() -> void:
	if %Pausa.visible:
		_alternar_pausa()
	%Direcional.soltar()
	reinicio_solicitado.emit()


func _alternar_tela() -> void:
	video.alternar()
	_atualizar_tela()


func _atualizar_tela() -> void:
	var tela_cheia: bool = video.tela_cheia
	if %VideoMenu.video != null:
		%VideoMenu._atualizar()
	%TelaCheia.icon = ICONE_JANELA if tela_cheia else ICONE_TELA_CHEIA
	%TelaCheia.tooltip_text = "Sair da tela cheia (F11)" if tela_cheia else "Tela cheia (F11)"


func _definir_ritmo(valor: float) -> void:
	%Fator.text = ("%.2f×" % valor).replace(".", ",")
	ritmo_alterado.emit(valor)


func atualizar(besouro: Besouro) -> void:
	%Rumo.rotation = besouro.angulo_direcao()
	%Direcao.text = besouro.nome_direcao()
	%Estado.text = besouro.estado()
	%Contador.text = "%02d / %02d" % [besouro.quadro_atual(), besouro.total_quadros()]
