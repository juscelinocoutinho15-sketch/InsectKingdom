extends SceneTree

const AQUECIMENTO := 1.5
const AMOSTRA := 4.0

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
		tempos.append((agora-anterior)/1000.0)
		anterior = agora
	if tempos.is_empty():
		return
	var soma := 0.0
	for tempo in tempos:
		soma += tempo
	tempos.sort()
	var media := soma/tempos.size()
	var p95 := tempos[mini(ceili(tempos.size()*0.95)-1,tempos.size()-1)]
	print("MEDICAO5 ", JSON.stringify({"cena": nome, "janela": str(root.size),
		"viewport": str(root.get_texture().get_size()), "quadros": tempos.size(),
		"fps": snappedf(1000./media,0.1), "ms": snappedf(media,0.01), "p95_ms": snappedf(p95,0.01),
		"video_mib": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,0.1),
		"texturas_mib": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.,0.1),
		"desenhos": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}))

func executar() -> void:
	if not OS.get_environment("IK_BENCH_VSYNC").is_empty():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args := OS.get_cmdline_user_args()
	var tamanho := Vector2i(1045,680)
	if args.size() >= 2:
		tamanho = Vector2i(args[0].to_int(),args[1].to_int())
	var configurada := OS.get_environment("IK_BENCH_RESOLUTION").split("x")
	if configurada.size() == 2:
		tamanho = Vector2i(configurada[0].to_int(),configurada[1].to_int())
	for i in 6:
		await process_frame
	seed(5015)
	var cena = preload("res://principal.tscn").instantiate()
	cena.get_node("Bancadas").arquivo = OS.get_temp_dir().path_join("ik-medicao5-%d.cfg" % OS.get_process_id())
	root.add_child(cena)
	# O menu de vídeo aplica a preferência salva ao iniciar. Defina o cenário
	# depois desse passo para comparar exatamente a mesma janela em ambas versões.
	await create_timer(0.7).timeout
	root.mode = Window.MODE_WINDOWED
	await create_timer(0.25).timeout
	root.borderless = true
	root.size = tamanho
	root.position = Vector2i(-10000,-10000)
	await create_timer(0.5).timeout
	if root.size != tamanho:
		push_error("Tamanho da janela diferente do solicitado: %s" % root.size)
		cena.queue_free()
		quit(1)
		return
	await medir("laboratorio")
	var exp = cena.get_node("Expedicao")
	await exp._carregar()
	if OS.get_environment("IK_BENCH_STAGE") == "goliat":
		exp._entrar(exp.Rota.CHEFE,Vector2.DOWN)
		await medir("goliat")
		cena.queue_free()
		await process_frame
		quit()
		return
	exp._entrar(0,Vector2.RIGHT)
	await medir("expedicao")
	exp._entrar(10,Vector2.RIGHT)
	await medir("goliat")
	cena.queue_free()
	await process_frame
	quit()
