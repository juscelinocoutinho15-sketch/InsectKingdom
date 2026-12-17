extends SceneTree

var falhas := 0
var eventos: Array[String] = []


func _initialize() -> void:
	executar.call_deferred()


func verificar(ok: bool, descricao: String) -> void:
	if not ok:
		falhas += 1
		push_error(descricao)


func executar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	cena.get_node("Som").arquivo_config = OS.get_environment("TEMP").path_join("ik-teste-volume-%d.cfg" % OS.get_process_id())
	root.add_child(cena)
	var som = cena.get_node("Som")
	var b: Besouro = cena.get_node("Besouro")
	b.set_physics_process(false)
	som.nivel_efeitos.set_value_no_signal(75)
	await process_frame
	for i in 3:
		b.feira.efeitos.mostrar("seiva","+1 seiva")
	verificar(som.gotas_pendentes==2 and b.feira.efeitos.pulsos.size()==1,"Três gotas com um aviso visual")
	await create_timer(.36).timeout
	var coletas := 0
	for voz in som.vozes:
		if voz.stream==som.sons["item_seiva"]:
			coletas += 1
	verificar(coletas==3 and som.gotas_pendentes==0,"Um som por gota simultânea")
	var faixa: AudioStreamWAV = som.musica.stream
	print("Trilha: ",faixa.get_length()," s, loop ",faixa.loop_mode," até ",faixa.loop_end)
	var ultimo := int(faixa.get_length()*faixa.mix_rate)-1
	verificar(faixa.loop_mode == AudioStreamWAV.LOOP_FORWARD and faixa.loop_begin == 0 and faixa.loop_end == ultimo,"Repetição da trilha")
	verificar(som.musica.playing and som.sons.size()==som.NIVEIS.size(), "Inicialização do áudio")
	for nova in [som.TERRARIO,som.ESPECIAL,som.GOLIAT]:
		verificar(nova.loop_mode==AudioStreamWAV.LOOP_FORWARD and nova.loop_begin==0 and nova.loop_end>=nova.get_length()*nova.mix_rate-2,"Loop completo de "+nova.resource_path)
	for efeito in som.sons:
		verificar(som.sons[efeito].get_length()>0,efeito)
	b.som.connect(func(nome): eventos.append(nome))
	b.combate.som.connect(func(nome): eventos.append(nome))
	for i in 48:
		b.avancar(Vector2.RIGHT,1.0/60)
	verificar(eventos.count("corrida")==2, "Dois apoios na corrida")
	b.reiniciar()
	for i in 425:
		b.avancar(Vector2.ZERO,1.0/60)
	verificar(eventos.count("chifre")==1, "Um gesto")
	for i in 80:
		b.combate.atualizar(1.0/60,"impacto" if i==0 else "",false,true)
	verificar(som.carga.playing and eventos.count("pronto")==1, "Carga completa")
	b.combate.atualizar(1.0/60,"",false,false)
	verificar(not som.carga.playing and not eventos.has("impacto"), "Soltura sem impacto prematuro")
	for i in 32:
		b.combate.atualizar(1.0/60,"",false,false)
	verificar(eventos.count("impacto")==1,"Contato no solo")
	for nome in ["golpe","varrida","estocada"]:
		b.combate.atualizar(1.0/60,"golpear",false,false)
		for i in 32:
			b.combate.atualizar(1.0/60,"",false,false)
		verificar(eventos.count(nome)==1,nome)
	var n: int = som.proxima
	som._ambiente("bolha", b.global_position+Vector2(950,0))
	verificar(n==som.proxima,"Atenuação à distância")
	som._ambiente("bolha", b.global_position)
	verificar(n!=som.proxima,"Som próximo")
	som.nivel_efeitos.set_value_no_signal(0)
	n=som.proxima
	som.tocar("golpe")
	verificar(som.proxima==n,"Efeitos silenciados")
	var painel = cena.get_node("Painel")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	painel._input(esc)
	await process_frame
	verificar(paused and painel.get_node("%Pausa").visible, "Esc abre o menu")
	var barra: HSlider = som.nivel_efeitos
	var trilha: float = som.nivel_musica.value
	barra.value = 55
	barra.get_parent().get_node("Mais").pressed.emit()
	await create_timer(0.22).timeout
	verificar(barra.value == 60 and painel.get_node("%Efeitos").text.ends_with("60%"), "Volume e porcentagem")
	verificar(som.amostra.playing, "Prévia do efeito na pausa")
	barra.get_parent().get_node("Menos").pressed.emit()
	verificar(barra.value == 55 and trilha == som.nivel_musica.value,"Ajustes independentes")
	var preferencias := ConfigFile.new()
	verificar(preferencias.load(som.arquivo_config) == OK and preferencias.get_value("som","efeitos")==55,"Volume salvo")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(som.arquivo_config))
	painel._input(esc)
	verificar(not paused, "Esc volta ao jogo")
	cena.queue_free()
	await create_timer(0.25).timeout
	print("Som: %d falha(s)." % falhas)
	quit(int(falhas>0))
