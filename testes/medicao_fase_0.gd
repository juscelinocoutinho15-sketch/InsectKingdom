extends SceneTree

const AQUECIMENTO := 2.0
const AMOSTRA := 6.0

func _initialize() -> void:
	executar.call_deferred()

func medir(nome: String) -> void:
	await create_timer(AQUECIMENTO).timeout
	var tempos: Array[float] = []
	var inicio := Time.get_ticks_usec()
	var anterior := inicio
	while Time.get_ticks_usec() - inicio < AMOSTRA * 1000000.0:
		await process_frame
		var agora := Time.get_ticks_usec()
		tempos.append((agora - anterior) / 1000.0)
		anterior = agora
	if tempos.is_empty():
		push_error("Amostra vazia em " + nome)
		return
	var soma := 0.0
	for tempo in tempos:
		soma += tempo
	tempos.sort()
	var media := soma / tempos.size()
	var p95 := tempos[mini(ceili(tempos.size() * 0.95) - 1, tempos.size() - 1)]
	print("MEDICAO ", JSON.stringify({
		"cena": nome, "quadros": tempos.size(), "fps_medio": snappedf(1000.0 / media, 0.1),
		"ms_medio": snappedf(media, 0.01), "ms_p95": snappedf(p95, 0.01),
		"memoria_estatica_mib": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"memoria_video_mib": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"texturas_mib": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		"chamadas_desenho": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	}))

func executar() -> void:
	var cena = preload("res://principal.tscn").instantiate()
	var lab = cena.get_node("Bancadas")
	var exp = cena.get_node("Expedicao")
	lab.arquivo = OS.get_temp_dir().path_join("ik-medicao-%d.cfg" % OS.get_process_id())
	root.add_child(cena)
	await medir("laboratorio")
	await exp._carregar()
	exp._entrar(0, Vector2.RIGHT)
	await medir("expedicao")
	exp._entrar(10, Vector2.RIGHT)
	await medir("goliat")
	cena.queue_free()
	await process_frame
	quit()
