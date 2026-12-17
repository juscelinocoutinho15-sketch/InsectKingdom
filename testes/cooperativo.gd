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
			print("Cliente na bifurcação")
			etapa = 3
		if exp.sala==6:
			etapa = 4
		if exp.sala==10 and etapa==4:
			etapa = 5
		if exp.sala==-1 and etapa==5:
			print("Convidado completou percurso")
			quit()
		return false
	var outro = exp.equipe.get_child(1).jogador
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
				prazo = agora+600
				etapa = 3
		3:
			if agora>prazo:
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
		quit()
	return false
