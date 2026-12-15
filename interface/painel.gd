extends CanvasLayer
## Este nó continua ativo durante a pausa para receber Esc e os botões.

signal reinicio_solicitado
signal colisoes_alteradas(visiveis: bool)
signal ritmo_alterado(valor: float)
signal direcional_movido(direcao: Vector2)

const ICONE_JANELA := preload("res://interface/icones/janela.svg")
const ICONE_TELA_CHEIA := preload("res://interface/icones/tela_cheia.svg")

@export var mostrar_direcional := false  ## Permite testar o direcional no computador.


func _ready() -> void:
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


func _input(evento: InputEvent) -> void:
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
