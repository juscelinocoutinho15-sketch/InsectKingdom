extends SceneTree

const Interpolacao := preload("res://mundo/interpolacao.gd")
const Fluxo := preload("res://mundo/fluxo_estado.gd")
const Espelho := preload("res://mundo/espelho.gd")
var falhas := 0

func conferir(ok: bool, descricao: String) -> void:
	if not ok:
		falhas += 1
		push_error(descricao)

func _initialize() -> void:
	var interpolacao := Interpolacao.new()
	interpolacao.registrar({1:Vector2.ZERO},1.)
	interpolacao.registrar({1:Vector2(10,0)},1.05)
	interpolacao.registrar({1:Vector2(20,0)},1.10)
	conferir(interpolacao.posicoes(1.175)[1].is_equal_approx(Vector2(15,0)),"Interpolação entre amostras")
	interpolacao.registrar({1:Vector2(500,0)},1.15)
	conferir(interpolacao.posicoes(1.15)[1]==Vector2(500,0),"Mudança de sala sem arrastar a réplica")
	interpolacao.registrar({},1.2)
	conferir(interpolacao.posicoes(1.2).is_empty(),"Remoção de trilhas")
	var envio := Fluxo.new()
	var recepcao := Fluxo.new()
	var registros := [[10,Vector2.ZERO],[20,Vector2.ONE]]
	var pacote := envio.compactar(registros)
	conferir(recepcao.expandir(pacote)==registros,"Estado inicial")
	recepcao.expandir(envio.compactar(registros)) # Repetição da referência.
	pacote = envio.compactar(registros)
	conferir(pacote[1].is_empty(),"Registros iguais não são reenviados")
	registros = [[10,Vector2(2,0)]]
	envio.compactar(registros) # Simula uma atualização perdida.
	for i in Fluxo.RENOVACAO:
		pacote = envio.compactar(registros)
		if not pacote[1].is_empty():
			recepcao.expandir(pacote)
	conferir(recepcao.expandir(pacote)==registros,"Renovação recupera atualização perdida e remove entidades")
	envio.limpar()
	recepcao.limpar()
	var base := [[1,0,Vector2.ZERO,0,Color.WHITE,true,[0,100,0.,Vector2.RIGHT],[0,false]]]
	recepcao.expandir(envio.compactar(base))
	var mudado := base.duplicate(true)
	mudado[0][2] = Vector2(5,0)
	mudado[0][6][1] = 80
	envio.compactar(mudado) # Perde este pacote.
	mudado[0][2] = Vector2(10,0)
	pacote = envio.compactar(mudado)
	conferir(envio.decodificar(envio.codificar(pacote))==pacote,"Formato binário preserva o delta")
	conferir(recepcao.expandir(pacote)==mudado,"Delta recupera mudanças sem depender do pacote anterior")
	conferir(recepcao.expandir(envio.compactar(base))==base,"Campos retornam ao estado de referência")
	envio.limpar()
	recepcao.limpar()
	envio.compactar(base) # Perde a primeira referência.
	pacote = envio.compactar(mudado)
	conferir(recepcao.expandir(pacote)==mudado,"Repetição recupera a referência perdida")
	interpolacao.limpar()
	var ultima := -1.
	var fila := []
	for quadro in 120:
		var agora := quadro/60.
		if quadro%3==0 and quadro not in [30,33]:
			fila.append([agora+.04,{1:Vector2(100.*agora,0)}])
		while not fila.is_empty() and float(fila[0][0])<=agora:
			interpolacao.registrar(fila.pop_front()[1],agora)
		var pos := interpolacao.posicoes(agora).get(1,Vector2.ZERO) as Vector2
		conferir(pos.x+0.001>=ultima,"Movimento monotônico com atraso e perda simulados")
		ultima = pos.x
	var espelho := Espelho.new()
	var inimigo = espelho._obter(0)
	root.add_child(inimigo)
	var id: int = inimigo.get_instance_id()
	espelho._recolher(inimigo)
	var reutilizado = espelho._obter(0)
	conferir(reutilizado.get_instance_id()==id,"Reutilização de réplica")
	reutilizado.free()
	espelho.liberar_reserva()
	print("Cooperativo Fase 3: ",falhas," falha(s).")
	quit(1 if falhas else 0)
