extends CanvasLayer
## Este nó continua ativo durante a pausa para receber Esc e os botões.

signal reinicio_solicitado
signal colisoes_alteradas(visiveis: bool)
signal ritmo_alterado(valor: float)
signal direcional_movido(direcao: Vector2)

const ICONE_JANELA := preload("res://interface/icones/janela.svg")
const ICONE_TELA_CHEIA := preload("res://interface/icones/tela_cheia.svg")

@export var mostrar_direcional := false  ## Permite testar o direcional no computador.
var treino_disponivel := true


func _ready() -> void:
	%EditarTeclas.pressed.connect(_mostrar_teclas.bind(true))
	%Teclas.voltar.connect(_mostrar_teclas.bind(false))
	%Teclas.alterados.connect(_legenda_teclas)
	_legenda_teclas()
	_configurar_volume(%VolumeMusica, %Musica, "Música")
	_configurar_volume(%VolumeEfeitos, %Efeitos, "Efeitos sonoros e ambiente")
	%Pausar.pressed.connect(_alternar_pausa)
	%Continuar.pressed.connect(_alternar_pausa)
	%Reiniciar.pressed.connect(_reiniciar)
	%ReiniciarPausa.pressed.connect(_reiniciar)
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
		$Quadro.move_child(botao, %Direcional.get_index())
		botao.draw.connect(func():
			botao.draw_circle(Vector2.ZERO, 63, Color("572967ea") if botao.is_pressed() else Color("211431ce"))
			botao.draw_arc(Vector2.ZERO, 63, 0, TAU, 64, Color("ffcc6f"), 3, true)
			botao.draw_string(ThemeDB.fallback_font, Vector2(-62,7), textos[i], HORIZONTAL_ALIGNMENT_CENTER,124,22)
		)


func _mostrar_teclas(aberto: bool) -> void:
	%Menu.visible = not aberto
	%Teclas.visible = aberto
	if aberto:
		%Teclas.botoes["golpear"].grab_focus()
	else:
		%EditarTeclas.grab_focus()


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
	legenda.text = texto % [%Teclas.nome("esquivar"),%Teclas.nome("golpear"),%Teclas.nome("investir"),%Teclas.nome("defender"),%Teclas.nome("impacto")]
	var fonte := legenda.get_theme_font("font")
	var largura := fonte.get_string_size(legenda.text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	legenda.add_theme_font_size_override("font_size",mini(20,floori(19950/maxf(largura,1))))


func _input(evento: InputEvent) -> void:
	if %Teclas.is_visible_in_tree() and evento is InputEventKey:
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
	if %Teclas.visible:
		%Teclas.sair()
	%Direcional.soltar()
	get_tree().paused = not get_tree().paused
	%Pausa.visible = get_tree().paused
	%Direcional.set_process_input(not get_tree().paused)


func _reiniciar() -> void:
	if get_tree().paused:
		_alternar_pausa()
	%Direcional.soltar()
	reinicio_solicitado.emit()


func _alternar_tela() -> void:
	var tela_cheia := get_window().mode != Window.MODE_FULLSCREEN
	get_window().mode = Window.MODE_FULLSCREEN if tela_cheia else Window.MODE_WINDOWED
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
