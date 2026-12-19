extends PanelContainer

signal alterados
signal voltar

const HABILIDADES := {
	"golpear":"Ataque fraco · Chifres", "investir":"Ataque forte · Investida",
	"impacto":"Ultimate · Impacto carregado", "defender":"Bloqueio",
	"esquivar":"Esquiva", "interagir":"Interagir"
}
const FIXAS := ["esquerda","direita","cima","baixo","reiniciar","treinar","colisoes","tela_cheia","pausar"]
const DICA := "Clique em um atalho e pressione uma tecla ou botão do mouse.\nA nova escolha substitui o atalho atual."
var arquivo := "user://atalhos.cfg"
var padrao := {}
var teclas := {}
var botoes_mouse := {}
var botoes := {}
var esperando := ""
var primeira_configuracao := false


func _ready() -> void:
	var cabecalho := HBoxContainer.new()
	var acao_label := Label.new()
	acao_label.text = "Ação"
	acao_label.custom_minimum_size.x = 220
	acao_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(acao_label)
	var atalho_label := Label.new()
	atalho_label.text = "Atalho"
	atalho_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	atalho_label.custom_minimum_size.x = 210
	cabecalho.add_child(atalho_label)
	$Lista/Acoes.add_child(cabecalho)
	for acao in HABILIDADES:
		var dados: Dictionary = ProjectSettings.get_setting("input/" + acao)
		padrao[acao] = dados.events[0].keycode
		var linha := HBoxContainer.new()
		var texto := Label.new()
		texto.text = HABILIDADES[acao]
		texto.custom_minimum_size.x = 220
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var botao := Button.new()
		botao.custom_minimum_size = Vector2(210,60)
		botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		botao.pressed.connect(selecionar.bind(acao))
		linha.add_child(texto)
		linha.add_child(botao)
		$Lista/Acoes.add_child(linha)
		botoes[acao] = botao
	$Lista/Restaurar.pressed.connect(restaurar)
	$Lista/Voltar.pressed.connect(sair)
	carregar()


func carregar() -> void:
	var dados := ConfigFile.new()
	teclas = padrao.duplicate()
	botoes_mouse.clear()
	for acao in HABILIDADES:
		botoes_mouse[acao] = 0
	if dados.load(arquivo) == OK:
		var teclas_salvas := {}
		var mouse_salvos := {}
		var config_valida := true
		for acao in HABILIDADES:
			var tecla: int = int(dados.get_value("teclas",acao,padrao[acao]))
			var mouse: int = int(dados.get_value("mouse",acao,0))
			# Migra os atalhos salvos pela versão anterior: se havia tecla e mouse,
			# mantém o mouse como único vínculo daquela ação.
			if mouse > 0:
				if not _botao_mouse_valido(mouse) or mouse_salvos.values().has(mouse):
					config_valida = false
					break
				teclas_salvas[acao] = 0
				mouse_salvos[acao] = mouse
			elif _valida(tecla) and not teclas_salvas.values().has(tecla):
				teclas_salvas[acao] = tecla
				mouse_salvos[acao] = 0
			else:
				config_valida = false
				break
		if config_valida and teclas_salvas.size() == HABILIDADES.size():
			teclas = teclas_salvas
			botoes_mouse = mouse_salvos
	_aplicar()
	_mostrar(DICA)


func precisa_configurar() -> bool:
	var dados := ConfigFile.new()
	return dados.load(arquivo) != OK or not bool(dados.get_value("controle","configurado",false))


func iniciar_configuracao_inicial() -> void:
	primeira_configuracao = true
	$Lista/Titulo.text = "Configure seus controles"
	$Lista/Voltar.text = "Salvar e começar a jogar"
	$Lista/Restaurar.text = "Usar teclas padrão"
	_mostrar("Escolha uma tecla ou botão do mouse para cada ação.\nA configuração fica salva neste computador.")
	botoes["golpear"].grab_focus()


func concluir_configuracao_inicial() -> void:
	primeira_configuracao = false
	_salvar_arquivo()
	$Lista/Titulo.text = "Atalhos das habilidades"
	$Lista/Voltar.text = "Voltar à pausa"
	$Lista/Restaurar.text = "Restaurar teclas padrão"
	for acao in ["golpear","investir","impacto","defender","esquivar"]:
		Input.action_release(acao)


func _valida(codigo: int) -> bool:
	if OS.is_debug_build() and codigo in [KEY_B,KEY_N]:
		return false
	if codigo <= 0 or codigo > KEY_SPECIAL + 1024 or codigo in [KEY_ESCAPE,KEY_TAB,KEY_ENTER,KEY_KP_ENTER,KEY_META,KEY_ALT,KEY_CAPSLOCK]:
		return false
	for acao in FIXAS:
		for evento in InputMap.action_get_events(acao):
			if evento is InputEventKey and evento.keycode == codigo:
				return false
	return true


func nome(acao: String) -> String:
	var codigo: int = teclas[acao]
	return "Espaço" if codigo == KEY_SPACE else OS.get_keycode_string(codigo)


func nome_atalho(acao: String) -> String:
	var mouse: int = int(botoes_mouse.get(acao,0))
	return nome_mouse(mouse) if mouse > 0 else nome(acao)


func _aplicar() -> void:
	for acao in HABILIDADES:
		Input.action_release(acao)
		for evento in InputMap.action_get_events(acao):
			if evento is InputEventKey or evento is InputEventMouseButton:
				InputMap.action_erase_event(acao,evento)
		var codigo: int = int(teclas.get(acao,0))
		if codigo > 0:
			var tecla := InputEventKey.new()
			tecla.keycode = codigo
			InputMap.action_add_event(acao,tecla)
		var botao_mouse := int(botoes_mouse.get(acao,0))
		if botao_mouse > 0:
			var evento_mouse := InputEventMouseButton.new()
			evento_mouse.button_index = botao_mouse
			InputMap.action_add_event(acao,evento_mouse)
	alterados.emit()


func _mostrar(mensagem: String) -> void:
	$Lista/Ajuda.text = mensagem
	for acao in HABILIDADES:
		botoes[acao].text = "Pressione tecla ou mouse…" if esperando == acao else nome_atalho(acao)


func selecionar(acao: String) -> void:
	esperando = acao
	_mostrar("Pressione uma tecla ou botão do mouse para %s.\nEsc cancela a troca." % HABILIDADES[acao])


func nome_mouse(botao: int) -> String:
	match botao:
		1: return "Mouse esquerdo"
		2: return "Mouse direito"
		3: return "Mouse do meio"
		6: return "Botão lateral 1"
		7: return "Botão lateral 2"
	return ""


func _botao_mouse_valido(botao: int) -> bool:
	return botao in [1,2,3,6,7]


func _controle(acao: String) -> Dictionary:
	var mouse: int = int(botoes_mouse.get(acao,0))
	return {"tecla":int(teclas.get(acao,0)),"mouse":mouse}


func _definir_controle(acao: String, controle: Dictionary) -> void:
	teclas[acao] = int(controle.get("tecla",0))
	botoes_mouse[acao] = int(controle.get("mouse",0))


func _salvar_arquivo() -> bool:
	var dados := ConfigFile.new()
	if FileAccess.file_exists(arquivo):
		dados.load(arquivo)
	for acao in teclas:
		dados.set_value("teclas",acao,int(teclas.get(acao,0)))
		dados.set_value("mouse",acao,int(botoes_mouse.get(acao,0)))
	dados.set_value("controle","configurado",true)
	return dados.save(arquivo) == OK


func _salvar(mensagem: String) -> void:
	esperando = ""
	_aplicar()
	_mostrar(mensagem if _salvar_arquivo() else "Não foi possível salvar. A alteração vale só nesta sessão.")


func restaurar() -> void:
	teclas = padrao.duplicate()
	for acao in HABILIDADES:
		botoes_mouse[acao] = 0
	_salvar("Teclas padrão restauradas.")


func sair() -> void:
	esperando = ""
	_mostrar(DICA)
	voltar.emit()


func capturar(evento: InputEvent) -> bool:
	if esperando.is_empty():
		return false
	if evento is InputEventKey and evento.pressed and evento.keycode == KEY_ESCAPE:
		esperando = ""
		_mostrar(DICA)
		return true
	if evento is InputEventKey:
		if not evento.pressed or evento.echo:
			return true
		var codigo: int = evento.keycode
		if not _valida(codigo) or evento.alt_pressed or evento.meta_pressed or (evento.ctrl_pressed and codigo!=KEY_CTRL) or (evento.shift_pressed and codigo!=KEY_SHIFT):
			_mostrar("Tecla reservada ou combinação inválida.\nEscolha outra tecla ou pressione Esc.")
			return true
		var mensagem := "Atalho de teclado salvo."
		var outra := ""
		for acao in HABILIDADES:
			if acao != esperando and int(teclas.get(acao,0)) == codigo:
				outra = acao
				break
		var controle_anterior := _controle(esperando)
		if not outra.is_empty():
			_definir_controle(outra,controle_anterior)
			mensagem = "Atalhos de %s e %s trocados." % [HABILIDADES[esperando],HABILIDADES[outra]]
		_definir_controle(esperando,{"tecla":codigo,"mouse":0})
		_salvar(mensagem)
		return true
	if evento is InputEventMouseButton:
		if not evento.pressed:
			return true
		var botao_mouse: int = evento.button_index
		if not _botao_mouse_valido(botao_mouse):
			_mostrar("Use um botão esquerdo, direito, do meio ou lateral do mouse.")
			return true
		var mensagem := "Atalho do mouse salvo."
		var outra := ""
		for acao in HABILIDADES:
			if acao != esperando and int(botoes_mouse.get(acao,0)) == botao_mouse:
				outra = acao
				break
		var controle_anterior := _controle(esperando)
		if not outra.is_empty():
			_definir_controle(outra,controle_anterior)
			mensagem = "Atalhos de %s e %s trocados." % [HABILIDADES[esperando],HABILIDADES[outra]]
		_definir_controle(esperando,{"tecla":0,"mouse":botao_mouse})
		_salvar(mensagem)
		return true
	return false
