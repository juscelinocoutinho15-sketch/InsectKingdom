extends PanelContainer

signal alterados
signal voltar

const HABILIDADES := {
	"golpear":"Ataque de chifres", "investir":"Investida", "defender":"Bloqueio",
	"esquivar":"Esquiva", "impacto":"Impacto carregado", "interagir":"Interagir"
}
const FIXAS := ["esquerda","direita","cima","baixo","reiniciar","treinar","colisoes","tela_cheia","pausar"]
const DICA := "Selecione uma habilidade e pressione a nova tecla.\nTeclas repetidas trocam de função."
var arquivo := "user://atalhos.cfg"
var padrao := {}
var teclas := {}
var botoes := {}
var esperando := ""


func _ready() -> void:
	for acao in HABILIDADES:
		var dados: Dictionary = ProjectSettings.get_setting("input/" + acao)
		padrao[acao] = dados.events[0].keycode
		var linha := HBoxContainer.new()
		var texto := Label.new()
		texto.text = HABILIDADES[acao]
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var botao := Button.new()
		botao.custom_minimum_size = Vector2(220,60)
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
	if dados.load(arquivo) == OK:
		var salvas := {}
		for acao in HABILIDADES:
			var tecla = dados.get_value("teclas",acao,0)
			if acao == "interagir" and not dados.has_section_key("teclas",acao):
				for candidato in [KEY_E,KEY_F,KEY_G,KEY_U,KEY_Y,KEY_H]:
					if candidato not in salvas.values():
						tecla = candidato
						break
			if tecla in [KEY_1,KEY_2] or (OS.is_debug_build() and tecla in [KEY_B,KEY_N]):
				# Preserva os outros atalhos de configurações anteriores.
				for candidato in [padrao[acao],KEY_F,KEY_G,KEY_U,KEY_Y,KEY_H,KEY_J,KEY_K]:
					if _valida(candidato) and candidato not in salvas.values() and not HABILIDADES.keys().any(func(a): return dados.get_value("teclas",a,0)==candidato):
						tecla = candidato
						break
			if not tecla is int or not _valida(tecla) or salvas.values().has(tecla):
				break
			salvas[acao] = tecla
		if salvas.size() == HABILIDADES.size():
			teclas = salvas
	_aplicar()
	_mostrar(DICA)


func _valida(codigo: int) -> bool:
	if codigo in [KEY_1,KEY_2] or (OS.is_debug_build() and codigo in [KEY_B,KEY_N]):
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


func _aplicar() -> void:
	for acao in HABILIDADES:
		Input.action_release(acao)
		for evento in InputMap.action_get_events(acao):
			if evento is InputEventKey:
				InputMap.action_erase_event(acao,evento)
		var tecla := InputEventKey.new()
		tecla.keycode = teclas[acao]
		InputMap.action_add_event(acao,tecla)
	alterados.emit()


func _mostrar(mensagem: String) -> void:
	$Lista/Ajuda.text = mensagem
	for acao in HABILIDADES:
		botoes[acao].text = "Pressione…" if esperando == acao else nome(acao)


func selecionar(acao: String) -> void:
	esperando = acao
	_mostrar("Pressione uma tecla para %s.\nEsc cancela a troca." % HABILIDADES[acao])


func _salvar(mensagem: String) -> void:
	esperando = ""
	_aplicar()
	var dados := ConfigFile.new()
	for acao in teclas:
		dados.set_value("teclas",acao,teclas[acao])
	_mostrar(mensagem if dados.save(arquivo)==OK else "Não foi possível salvar. A alteração vale só nesta sessão.")


func restaurar() -> void:
	teclas = padrao.duplicate()
	_salvar("Teclas padrão restauradas.")


func sair() -> void:
	esperando = ""
	_mostrar(DICA)
	voltar.emit()


func capturar(evento: InputEvent) -> bool:
	if not evento is InputEventKey or not evento.pressed:
		return false
	if evento.echo:
		return true
	if evento.keycode == KEY_ESCAPE:
		if esperando.is_empty():
			sair()
		else:
			esperando = ""
			_mostrar(DICA)
		return true
	if esperando.is_empty():
		return false
	var codigo: int = evento.keycode
	if not _valida(codigo) or evento.alt_pressed or evento.meta_pressed or (evento.ctrl_pressed and codigo!=KEY_CTRL) or (evento.shift_pressed and codigo!=KEY_SHIFT):
		_mostrar("Tecla reservada ou combinação inválida.\nEscolha outra tecla ou pressione Esc.")
		return true
	var mensagem := "Atalho salvo."
	var outra = teclas.find_key(codigo)
	if outra != null and outra != esperando:
		teclas[outra] = teclas[esperando]
		mensagem = "%s e %s trocaram de tecla." % [HABILIDADES[esperando], HABILIDADES[outra]]
	teclas[esperando] = codigo
	_salvar(mensagem)
	return true
