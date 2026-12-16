extends SceneTree
## Grava só a saída interna da Godot, sem microfone ou áudio do sistema.
func _initialize() -> void:
	gravar.call_deferred()


func gravar() -> void:
	var gravador := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0,gravador)
	var cena := preload("res://principal.tscn").instantiate()
	root.add_child(cena)
	var som = cena.get_node("Som")
	som.nivel_efeitos.set_value_no_signal(75)
	som.entrada.kill()
	som.musica.volume_db = linear_to_db(0.33)
	som.musica.play(13.33)
	var b: Besouro = cena.get_node("Besouro")
	b.set_physics_process(false)
	gravador.set_recording_active(true)
	for i in 900:
		if i < 120:
			b.avancar(Vector2.ZERO,1.0/60)
		elif i < 288:
			b.avancar(Vector2.LEFT,1.0/60)
		elif i < 384:
			b.avancar(Vector2.RIGHT,1.0/60)
		else:
			var pedido: String = {410:"golpear",450:"golpear",490:"golpear",545:"defender",
				613:"esquivar",665:"impacto"}.get(i,"")
			b.combate.atualizar(1.0/60,pedido,i>=545 and i<590,i>=665 and i<750)
		if i == 820:
			create_tween().tween_property(som.musica,"volume_db",-60,1.3)
		await physics_frame
	gravador.set_recording_active(false)
	var faixa := gravador.get_recording()
	print("Duração da prévia: ",faixa.get_length())
	var erro := faixa.save_to_wav("res://ferramentas/som/previa.wav")
	cena.queue_free()
	await create_timer(0.25).timeout
	quit(erro)
