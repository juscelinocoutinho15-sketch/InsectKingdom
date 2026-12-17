extends SceneTree

var erros := 0
var painel


func _initialize() -> void:
	executar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	if not ok:
		erros += 1
		push_error(mensagem)


func tecla(codigo: Key) -> void:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	painel._input(evento)


func executar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	painel = cena.get_node("Painel")
	var menu = painel.get_node("%Teclas")
	menu.arquivo = OS.get_environment("TEMP").path_join("ik-teclas-%d.cfg" % OS.get_process_id())
	root.add_child(cena)
	await process_frame
	tecla(KEY_ESCAPE)
	painel.get_node("%EditarTeclas").pressed.emit()
	await process_frame
	verificar(paused and menu.is_visible_in_tree() and menu.botoes.size()==6,"Menu de atalhos")
	verificar(menu.size.y <= 1088, "Altura do menu")
	menu.botoes["impacto"].pressed.emit()
	tecla(KEY_R)
	verificar(menu.esperando=="impacto" and paused, "Tecla de reinício protegida")
	tecla(KEY_W)
	verificar(menu.esperando=="impacto", "Movimento protegido")
	tecla(KEY_ESCAPE)
	verificar(menu.esperando=="" and menu.visible and paused, "Cancelar troca")
	menu.botoes["golpear"].pressed.emit()
	tecla(KEY_K)
	verificar(menu.nome("golpear")=="K" and menu.nome("investir")=="J","Trocar teclas entre habilidades")
	menu.botoes["defender"].pressed.emit()
	tecla(KEY_F)
	verificar("F  Casco" in painel.get_node("%Atalhos/Comandos").text,"Legenda atualizada")
	menu.teclas.clear()
	menu.carregar()
	verificar(InputMap.action_get_events("defender")[0].keycode==KEY_F,"Atalho salvo")
	tecla(KEY_ESCAPE)
	verificar(paused and not menu.visible, "Voltar à pausa")
	tecla(KEY_ESCAPE)
	verificar(not paused, "Voltar ao jogo")
	var evento := InputEventKey.new()
	evento.keycode = KEY_F
	evento.pressed = true
	Input.parse_input_event(evento)
	await physics_frame
	await physics_frame
	verificar(cena.get_node("Besouro/Combate").animacao=="casco","Atalho novo aciona habilidade")
	evento.pressed = false
	Input.parse_input_event(evento)
	menu.restaurar()
	verificar(menu.teclas==menu.padrao and menu.nome("defender")=="L","Restaurar padrão")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(menu.arquivo))
	cena.queue_free()
	await create_timer(0.3).timeout
	print("Atalhos: %d falha(s)." % erros)
	quit(int(erros>0))
