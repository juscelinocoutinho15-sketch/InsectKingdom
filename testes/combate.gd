extends SceneTree

var erros := 0
var b: Besouro
var treino
const DT := 1.0/60


func _initialize() -> void:
	executar.call_deferred()


func conferir(ok: bool, titulo: String) -> void:
	if not ok:
		push_error(titulo)
		erros += 1


func simular(n: int) -> void:
	for i in n:
		b._physics_process(DT)


func executar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	cena.get_node("Bancadas").arquivo = OS.get_environment("TEMP").path_join("ik-combate-%d.cfg" % OS.get_process_id())
	cena.get_node("Painel").mostrar_direcional = true
	root.add_child(cena)
	b = cena.get_node("Besouro")
	treino = cena.get_node("Treino")
	b.set_physics_process(false)
	treino.set_physics_process(false)
	await physics_frame
	for comando in ["golpear","investir","defender","impacto","treinar","esquivar"]:
		conferir(InputMap.action_get_events(comando).size() == 1, comando)
	treino.alternar()
	conferir(treino.get_child_count() == 3,"Três alvos")
	var alvos: Array = treino.get_children()
	Input.action_press("golpear")
	await physics_frame
	simular(1)
	Input.action_release("golpear")
	await physics_frame
	simular(19)
	conferir(alvos[0].vida == 80 and alvos[1].vida == 100 and alvos[2].vida == 100,"Golpe único em cone")
	simular(12)
	Input.action_press("defender")
	await physics_frame
	simular(18)
	conferir(b.combate.protegido() and b.receber_dano(15) == 0 and b.vida == 100,"Defesa com casco")
	treino.tempo = 2.99
	treino._physics_process(DT)
	conferir(b.combate.aviso == "BLOQUEIO", "Pulso bloqueado")
	Input.action_release("defender")
	await physics_frame
	simular(14)
	conferir(not b.combate.protegido() and b.receber_dano(10) == 10 and b.vida == 90,"Saída do casco")
	b.reiniciar()
	Input.action_press("impacto")
	await physics_frame
	simular(90)
	conferir(b.combate.carga == 1 and alvos[1].vida == 100,"Carga sem dano antecipado")
	Input.action_release("impacto")
	await physics_frame
	simular(20)
	conferir(alvos[0].vida == 0 and alvos[1].vida == 20 and alvos[2].vida == 20 and b.combate.poeira > 0,"Impacto em área")
	var marcas := cena.get_node("Marcas")
	conferir(marcas.get_child_count()==1,"Marca de impacto")
	var marca = marcas.get_child(0)
	var ponto: Vector2 = marca.global_position
	b.position += Vector2(45,0)
	conferir(marca.global_position == ponto and marca.fendas.size() >= 6, "Rachaduras fixas no chão")
	marca._process(2.4)
	conferir(marca.is_queued_for_deletion(), "Rachaduras temporárias")
	cena._reiniciar()
	conferir(marcas.get_child_count()==0, "Limpar rachaduras")
	conferir(treino.get_child_count() == 0 and b.combate.poeira == 0,"Reinício")
	b.combate.atualizar(DT, "impacto", false, false)
	conferir(b.combate.quadro == 0, "Toque rápido começa na pose inicial")
	for i in 11:
		var anterior: int = b.combate.quadro
		b.combate.atualizar(DT, "", false, false)
		conferir(b.combate.quadro - anterior in [0, 1], "Sequência contínua do impacto")
		conferir((b.combate.poeira > 0) == (b.combate.quadro >= 10), "Contato e poeira sincronizados")
	conferir(b.combate.poeira > 0, "Impacto rápido")
	b.reiniciar()
	b.avancar(Vector2.RIGHT,DT)
	treino.alternar()
	var origem := b.position
	Input.action_press("investir")
	await physics_frame
	simular(1)
	Input.action_release("investir")
	await physics_frame
	simular(31)
	conferir(abs(b.position.x-origem.x-261) < 0.2 and treino.get_child(0).vida == 65,"Investida e dano sem repetir")
	conferir(not b.combate.atualizar(DT,"investir",false,false),"Recarga")
	cena._reiniciar()
	b.position = Vector2(2590,555)
	b.avancar(Vector2.RIGHT,DT)
	Input.action_press("investir")
	await physics_frame
	simular(1)
	Input.action_release("investir")
	await physics_frame
	simular(32)
	conferir(b.position.x <= 2710 and b.position.x > 2705,"A investida para na parede")
	cena._reiniciar()
	conferir(not InputMap.has_action("correr"), "Corrida automática")
	Input.action_press("direita")
	await physics_frame
	origem = b.position
	simular(12)
	conferir(b.estado() == "Corrida" and abs(b.position.x-origem.x-73.5)<0.02, "Corrida")
	conferir(b.get_node("Animacao").animation == "corrida_lateral", "Folha da corrida")
	simular(2)
	conferir(b.estado() == "Corrida", "Corrida contínua")
	Input.action_release("direita")
	treino.alternar()
	origem = b.position
	Input.action_press("esquivar")
	await physics_frame
	simular(1)
	Input.action_release("esquivar")
	await physics_frame
	simular(7)
	conferir(b.combate.esquivando() and b.receber_dano(10)==0, "Invulnerabilidade na esquiva")
	conferir(b.get_node("Animacao").animation == "esquiva_lateral", "Folha da esquiva")
	simular(16)
	conferir(abs(b.position.x-origem.x-145)<0.1 and treino.get_child(0).vida==100, "Esquiva sem dano")
	conferir(b.receber_dano(10)==10 and not b.combate.atualizar(DT,"esquivar",false,false), "Fim da esquiva e recarga")
	cena._reiniciar()
	b.position = Vector2(2660,555)
	b.avancar(Vector2.RIGHT,DT)
	Input.action_press("esquivar")
	await physics_frame
	simular(1)
	Input.action_release("esquivar")
	await physics_frame
	simular(24)
	conferir(b.position.x <= 2710 and b.position.x > 2705,"Esquiva respeita a parede")
	cena._reiniciar()
	treino.alternar()
	var alvo = treino.get_child(0)
	alvo.global_position = b.global_position + Vector2(60,60)
	var vida_esperada := 100
	for nome in ["golpe", "varrida", "estocada", "golpe"]:
		var inicio: Vector2 = b.global_position
		Input.action_press("golpear")
		await physics_frame
		simular(1)
		Input.action_release("golpear")
		await physics_frame
		conferir(b.get_node("Animacao").animation == nome + "_diagonal", "Sequência de J em " + nome)
		simular(31)
		var esperado := Vector2.ONE.normalized() * 72 if nome == "estocada" else Vector2.ZERO
		conferir(b.global_position.distance_to(inicio + esperado) < 0.02, "Deslocamento de " + nome)
		vida_esperada -= 20
		conferir(alvo.vida == vida_esperada, "Um acerto por alvo em " + nome)
	b.combate.atualizar(0.38,"golpear",false,false)
	b.combate.atualizar(0.13,"golpear",false,false)
	simular(1)
	conferir(b.combate.animacao == "estocada", "Toque durante a recuperação")
	cena._reiniciar()
	b.position = Vector2(2690,555)
	b.avancar(Vector2.RIGHT,DT)
	b.combate.proximo_golpe = 2
	b.combate.atualizar(DT,"golpear",false,false)
	simular(32)
	conferir(b.position.x <= 2710 and b.position.x > 2705, "Estocada respeita a parede")
	print("Combate: %d falha(s)." % erros)
	cena.queue_free()
	await create_timer(0.25).timeout
	quit(int(erros>0))

