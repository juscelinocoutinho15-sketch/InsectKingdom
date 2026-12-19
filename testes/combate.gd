extends SceneTree

const Reacao := preload("res://mundo/reacao_combate.gd")
const DT := 1./60.
var erros := 0
var b: Besouro
var c

class AlvoTeste extends CharacterBody2D:
	var vida := 100
	var brilho := 0.
	func _ready() -> void:
		collision_layer = 4
		collision_mask = 1
		var col := CollisionShape2D.new()
		var forma := CircleShape2D.new()
		forma.radius = 26
		col.shape = forma
		add_child(col)
		add_to_group("alvos")
	func receber_dano(valor: int) -> bool:
		vida = maxi(0,vida-valor)
		return vida==0

func _initialize() -> void:
	executar.call_deferred()

func conferir(ok: bool, titulo: String) -> void:
	if not ok:
		push_error(titulo)
		erros += 1

func avancar(n: int, defesa := false, carga := false) -> void:
	for i in n:
		c.atualizar(DT,"",defesa,carga)

func acabar() -> void:
	for i in 180:
		if not c.ativo():
			return
		c.atualizar(DT,"",false,false)
	conferir(false,"A ação terminou")

func preparar(alvo: AlvoTeste, offset: Vector2) -> void:
	alvo.vida = 100
	alvo.global_position = b.global_position+offset
	if alvo.has_meta(Reacao.CHAVE):
		alvo.remove_meta(Reacao.CHAVE)

func executar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	cena.get_node("Bancadas").arquivo = OS.get_environment("TEMP").path_join("ik-combate-%d.cfg" % OS.get_process_id())
	root.add_child(cena)
	b = cena.get_node("Besouro")
	c = b.combate
	b.set_physics_process(false)
	await physics_frame
	b.avancar(Vector2.RIGHT,DT)
	var alvo := AlvoTeste.new()
	cena.add_child(alvo)
	await physics_frame
	for comando in ["golpear","investir","defender","impacto","esquivar"]:
		conferir(InputMap.action_get_events(comando).size()==1,comando)
	# A borda da forma conta para o alcance.
	preparar(alvo,Vector2.RIGHT*138)
	c.animacao = "golpe"
	c.direcao = Vector2.RIGHT
	c._atingir(c.kit.golpe,117,20,63)
	c._atingir(c.kit.golpe,117,20,63)
	conferir(alvo.vida==80,"Alcance pela forma e contato único")
	conferir(c.pausa_impacto>=.04 and c.pausa_impacto<=.06,"Pausa de impacto")
	var x: float = alvo.position.x
	conferir(Reacao.avancar(alvo,DT) and alvo.position.x>x,"Empurrão e atordoamento")
	c.limpar()
	preparar(alvo,Vector2.LEFT*70)
	c.animacao = "estocada"
	c.direcao = Vector2.RIGHT
	c._atingir(c.kit.estocada,146,28,34)
	conferir(alvo.vida==100,"Estocada não acerta atrás")
	c.limpar()
	# Os três golpes têm dano e movimento próprios.
	var nomes := ["golpe","varrida","estocada"]
	for nome in nomes:
		preparar(alvo,Vector2.RIGHT*78)
		var inicio := b.global_position
		c.atualizar(DT,"golpear",false,false)
		conferir(c.animacao==nome,"Sequência "+nome)
		acabar()
		conferir(alvo.vida==100-c.kit.obter(nome).dano,"Dano "+nome)
		var esperado: float = c.kit.obter(nome).deslocamento
		conferir(absf(b.global_position.distance_to(inicio)-esperado)<.1,"Avanço "+nome)
	c.limpar()
	preparar(alvo,Vector2.RIGHT*78)
	c.atualizar(DT,"golpear",false,false)
	avancar(25)
	c.atualizar(DT,"esquivar",false,false)
	conferir(c.animacao=="esquiva","Esquiva cancela recuperação")
	avancar(5)
	conferir(c.esquivando() and b.receber_dano(20)==0,"Janela de esquiva")
	acabar()
	c.limpar()
	c.animacao = "golpe"
	c.tempo = .4
	c.espera_esquiva = .5
	c.atualizar(DT,"esquivar",false,false)
	conferir(c.animacao=="golpe","Esquiva em recarga não cancela o golpe")
	c.limpar()
	c.atualizar(.13,"defender",true,false)
	conferir(c.bloqueando() and b.receber_dano(20,false,alvo)==0,"Bloqueio perfeito")
	conferir(c.aviso=="PERFEITO","Feedback do bloqueio perfeito")
	c.atualizar(.1,"",true,false)
	conferir(b.receber_dano(20)==6 and b.vida==94,"Bloqueio comum reduz dano")
	for i in 8:
		b.receber_dano(20)
	conferir(c.guarda_travada and not c.bloqueando(),"Guarda esgotada")
	c.atualizar(.3,"",false,false)
	c.atualizar(2.5,"",false,false)
	conferir(not c.guarda_travada and c.guarda>0,"Guarda recuperada")
	b.reiniciar()
	preparar(alvo,Vector2(0,500))
	var origem := b.position
	c.atualizar(DT,"investir",false,false)
	avancar(30)
	conferir(c.ativo() and b.position.distance_to(origem)>250,"Recuperação adicional ao errar")
	avancar(20)
	conferir(not c.ativo() and not c.atualizar(DT,"investir",false,false),"Recarga da investida")
	c.limpar()
	c.em_expedicao = true
	conferir(not c.atualizar(DT,"impacto",false,true),"Ultimate requer energia")
	c.energia = c.ACERTOS_ULT
	preparar(alvo,Vector2.RIGHT*100)
	c.atualizar(DT,"impacto",false,true)
	avancar(80,false,true)
	conferir(c.carga==1 and alvo.vida==100,"Carga sem dano antecipado")
	c.atualizar(DT,"",false,false)
	avancar(12)
	conferir(alvo.vida==20 and c.energia==0 and c.poeira>0,"Impacto carregado")
	conferir(cena.get_node("Marcas").get_child_count()>0,"Marca de impacto")
	c.limpar()
	c.em_expedicao = false
	# Movimento real continua respeitando as paredes.
	b.position = Vector2(2690,555)
	b.avancar(Vector2.RIGHT,DT)
	c.proximo_golpe = 2
	c.atualizar(DT,"golpear",false,false)
	acabar()
	conferir(b.position.x<=2710 and b.position.x>2705,"Estocada respeita parede")
	print("Combate: %d falha(s)." % erros)
	cena.queue_free()
	await create_timer(.25).timeout
	quit(int(erros>0))
