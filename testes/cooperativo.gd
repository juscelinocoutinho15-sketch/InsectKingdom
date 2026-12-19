extends SceneTree

var cena
var rede
var exp
var b
var host := false
var etapa := 0
var inicio: int
var prazo := 0
var confirmado := false
var pausa_testada := false
var progresso_testado := false
var seiva_gravada := false
var medidor := preload("res://mundo/fluxo_estado.gd").new()
var tempo_medicao := 0.
var bytes_completos := 0
var bytes_deltas := 0
var encerrando := false

func _initialize() -> void:
	iniciar.call_deferred()

func iniciar() -> void:
	host = "--host" in OS.get_cmdline_user_args()
	cena = preload("res://principal.tscn").instantiate()
	cena.get_node("Bancadas").arquivo = OS.get_environment("TEMP").path_join("ik-lan-%s.cfg"%OS.get_process_id())
	root.add_child(cena)
	rede = cena.get_node("Cooperativo")
	exp = cena.get_node("Expedicao")
	b = exp.b
	inicio = Time.get_ticks_msec()
	if host:
		rede.hospedar("127.0.0.1")
		rede.codigo = "654321"
	else:
		await create_timer(1.5).timeout
		rede.entrar("127.0.0.1","654321")

func verificar(ok: bool, texto: String) -> void:
	if not ok:
		push_error(texto)
		quit(1)

func encerrar() -> void:
	if encerrando:
		return
	encerrando = true
	var som = cena.get_node("Som")
	for filho in som.get_children():
		if filho is AudioStreamPlayer:
			filho.stop()
	await create_timer(.35).timeout
	quit()

func testar_alvos(outro: Besouro) -> void:
	for inimigo in exp.hordas.get_children():
		if not "jogador" in inimigo or inimigo.has_method("alvo_travado"):
			continue
		var pos_b: Vector2 = b.global_position
		var pos_outro := outro.global_position
		var alvo_anterior = inimigo.jogador
		var centro: Vector2 = inimigo.global_position
		b.global_position = centro+Vector2(100,0)
		outro.global_position = centro+Vector2(80,0)
		inimigo.jogador = b
		inimigo.set_meta("tempo_troca_alvo",0.)
		exp.atualizar_alvos_inimigos(1.2)
		verificar(inimigo.jogador==b,"Margem evita alternância por pequena diferença")
		outro.global_position = centro+Vector2(30,0)
		inimigo.set_meta("tempo_troca_alvo",0.)
		exp.atualizar_alvos_inimigos(1.2)
		verificar(inimigo.jogador==outro,"Inimigo escolhe o aliado bem mais próximo")
		var vida: int = outro.vida
		outro.vida = 0
		exp.atualizar_alvos_inimigos(.01)
		verificar(inimigo.jogador==b,"Inimigo troca quando o alvo cai")
		outro.vida = vida
		b.global_position = pos_b
		outro.global_position = pos_outro
		inimigo.jogador = alvo_anterior
		return
	verificar(false,"Nenhum inimigo disponível para testar alvos")

func _process(_dt: float) -> bool:
	if not rede:
		return false
	var agora := Time.get_ticks_msec()
	if agora-inicio>24000:
		push_error("Tempo esgotado na etapa %s, sala %s, %s"%[etapa,exp.sala,rede.mensagem.text])
		return true
	if rede.jogadores.size()<2:
		return false
	if not host:
		if not progresso_testado and etapa==0:
			var lab = exp.lab
			verificar(b.feira.seiva==0 and lab.pets.cores.is_empty(),"Save novo do convidado começa vazio")
			lab.pets.estoque.append(2)
			verificar(lab.pets.incubar(0,2),"Incubação do convidado")
			lab.pets.prazos[0] = 0
			lab.pets.nascer()
			verificar(lab.pets.recolher(0) and lab.pets.equipar(0),"Equipar pet do convidado")
			b.feira.seiva = 3
			b.feira.prazo = int(Time.get_unix_time_from_system())+3600
			b.feira.estoque = b.feira.LIMITE.duplicate()
			verificar(b.feira.comprar(0),"Compra do convidado")
			lab._salvar()
			var cfg := ConfigFile.new()
			verificar(cfg.load(lab.arquivo)==OK and cfg.get_value("slimes","cores",[])==[2],"Pet gravado no save do convidado")
			verificar(cfg.get_value("feira_j1","item0",[])==[0,1],"Item gravado no save do convidado")
			progresso_testado = true
		if b.feira.seiva>0 and not seiva_gravada:
			var cfg := ConfigFile.new()
			verificar(cfg.load(exp.lab.arquivo)==OK and cfg.get_value("feira_j1","seiva",0)==b.feira.seiva,"Seiva gravada no save do convidado")
			seiva_gravada = true
		if exp.sala==0 and etapa==2 and not pausa_testada:
			var painel = cena.get_node("Painel")
			painel._alternar_pausa()
			verificar(painel.bloqueado_local() and not paused,"Pausa do convidado deve ser local")
			painel._alternar_pausa()
			pausa_testada = true
		if etapa==0:
			Input.action_press("direita")
			etapa = 1
		elif etapa==1 and b.position.x>1540:
			Input.action_release("direita")
			etapa = 2
		if exp.sala==0 and exp.hordas.get_child_count()>=3:
			confirmado = true
		if exp.sala==1 and etapa==2:
			verificar(confirmado,"Faltam inimigos na réplica")
			verificar(seiva_gravada,"Faltou salvar a seiva do convidado")
			print("Cliente na bifurcação")
			etapa = 3
		if exp.sala==6:
			etapa = 4
		if exp.sala==10 and etapa==4:
			etapa = 5
		if exp.sala==-1 and etapa==5 and not encerrando:
			print("Convidado completou percurso")
			encerrar()
		return false
	var outro = exp.equipe.get_child(1).jogador
	if exp.sala==0 and exp.hordas.ativa:
		tempo_medicao += _dt
		if tempo_medicao>=.05:
			tempo_medicao = 0.
			var estado: Array = rede.espelho.capturar(exp,rede.jogadores)
			bytes_completos += var_to_bytes(estado).size()
			bytes_deltas += medidor.codificar(medidor.compactar(estado)).size()
	match etapa:
		0:
			if outro.position.x>1540:
				etapa = 1
				exp.marcada = true
				exp.abertura = 1.
				exp.porta.disabled = true
				b.position = Vector2(1408,985)
				prazo = agora+450
		1:
			if agora>prazo:
				verificar(exp.sala==-1 and not exp.carregando,"Porta sul sem equipe")
				outro.position = b.position
				etapa = 2
		2:
			if exp.sala==0 and exp.hordas.get_child_count()>=3:
				verificar(outro.itens_rapidos[0].get("id","")=="nectar","Item do convidado disponível na simulação")
				testar_alvos(outro)
				rede.creditar_seiva(outro)
				cena.get_node("Painel")._alternar_pausa()
				verificar(cena.get_node("Painel").bloqueado_local() and b.menu_local and not paused,"Pausa do anfitrião deve ser local")
				prazo = agora+400
				etapa = 20
		20:
			if agora>prazo:
				cena.get_node("Painel")._alternar_pausa()
				verificar(not cena.get_node("Painel").bloqueado_local() and not b.menu_local,"Retorno da pausa local")
				prazo = agora+200
				etapa = 3
		3:
			if agora>prazo:
				print("Estados da horda em Variant: completos=",bytes_completos," bytes, deltas=",bytes_deltas," bytes.")
				exp.hordas.limpar()
				b.position = exp.to_global(exp._portal(Vector2.RIGHT))
				etapa = 4
				prazo = agora+300
		4:
			if agora>prazo:
				verificar(exp.sala==0 and exp.reunidos.get(1)==1,"Saída solo")
				outro.position = b.position
				etapa = 5
		5:
			if exp.sala==1:
				exp.hordas.limpar()
				b.position = exp.to_global(exp._portal(Vector2.UP))
				outro.position = exp.to_global(exp._portal(Vector2.RIGHT))
				etapa = 6
				prazo = agora+400
		6:
			if agora>prazo:
				verificar(exp.sala==1 and exp.reunidos.size()==2,"Portas diferentes")
				exp._entrar(5,Vector2.RIGHT)
				exp.hordas.limpar()
				outro.vida = 0
				b.position = exp.to_global(exp._portal(Vector2.UP))
				etapa = 7
		7:
			if exp.sala==6:
				verificar(outro.vida==100,"Reviver aliado")
				etapa = 8
				prazo = agora+450
		8:
			if agora>prazo:
				exp._entrar(10,Vector2.RIGHT)
				etapa = 9
				prazo = agora+650
		9:
			if agora>prazo:
				exp.voltar()
				etapa = 10
				print("Anfitrião completou percurso")
	return false

func _physics_process(_dt: float) -> bool:
	if host and etapa==10 and rede.jogadores.size()==1:
		encerrar()
	return false
