extends RefCounted

signal recolheu
signal gastou(espaco: int)

const NOMES := ["Poção pequena de néctar","Poção grande de néctar","Frasco de mel","Cogumelo misterioso","Ovo de slime",
	"Mel de abelha rainha","Gota de orvalho","Casulo de emergência","Cogumelo-furioso","Casca crocante","Pó de asa de mariposa"]
const DESCRICOES := ["Recupera 20 HP.","Recupera 50 HP.","Enche a barra da ultimate instantaneamente.","Possui efeitos desconhecidos.","Vai para a clínica da veterinária.",
	"Libera 3 ultimates consecutivas.","Remove todos os efeitos negativos.","Ao cair, revive você uma vez com 50 HP.","Custa 20 HP e aumenta o dano em 30% por 30 s.","Bloqueia os próximos 2 ataques.","Ataques básicos 50% mais rápidos por 20 s."]
const IDS := ["nectar","nectar_grande","frasco_mel","cogumelo","ovo","rainha","orvalho","casulo","furioso","casca","po"]
const PRECO := [3,8,9,21,22,31,21,32,8,22,4]
const LIMITE := [4,2,1,1,1,1,1,1,2,1,2]
const RARIDADE := [0,1,1,2,2,3,2,3,1,2,0]
const CHANCE := [100,50,20,5]
const DIA := 86400
const ATLAS := preload("res://arte/consumiveis_feira.png")
const RECORTES := [Rect2(223,85,218,480),Rect2(716,62,430,520),Rect2(695,724,437,453),Rect2(115,700,425,487)]
var seiva := 0
var prazo := 0
var estoque := []
var cor := 0
var jogador
var pets
var indice := 0
var lab
var secao: String
var efeitos

func iniciar(origem, dono, colecao, numero: int, cfg: ConfigFile) -> void:
	lab = origem
	jogador = dono
	pets = colecao
	indice = numero
	secao = "feira_j%d"%(indice+1)
	seiva = maxi(0,int(cfg.get_value(secao,"seiva",cfg.get_value("lab","seiva",0) if indice==0 else 0)))
	prazo = int(cfg.get_value(secao,"prazo",0))
	estoque = cfg.get_value(secao,"estoque",[])
	cor = clampi(int(cfg.get_value(secao,"cor",0)),0,9)
	if indice>0:
		pets.estoque = cfg.get_value(secao,"ovos",pets.estoque)
	for i in 2:
		var item = cfg.get_value(secao,"item%d"%i,[])
		if item.size()==2 and item[0] in range(IDS.size()) and item[0]!=4:
			_equipar(i,item[0],item[1])
	efeitos = jogador.get_node_or_null("EfeitosItens")
	if efeitos==null:
		efeitos = preload("res://personagem/efeitos_itens.gd").new()
		efeitos.name = "EfeitosItens"
		jogador.add_child(efeitos)

func gravar(cfg: ConfigFile) -> void:
	cfg.set_value(secao,"seiva",seiva)
	cfg.set_value(secao,"prazo",prazo)
	cfg.set_value(secao,"estoque",estoque)
	cfg.set_value(secao,"cor",cor)
	if indice>0:
		cfg.set_value(secao,"ovos",pets.estoque)
	for i in 2:
		var item: Dictionary = jogador.itens_rapidos[i]
		var persistentes: int = item.get("quantidade",0)-item.get("temporarias",0)
		cfg.set_value(secao,"item%d"%i,[] if item.is_empty() or persistentes<=0 else [IDS.find(item.id),persistentes])

func renovar(agora: int) -> bool:
	if prazo>agora and estoque.size()==5:
		for id in range(5,IDS.size()):
			estoque.append(LIMITE[id] if randi_range(1,100)<=CHANCE[RARIDADE[id]] else -1)
		lab._salvar(false)
		return true
	if prazo>agora and estoque.size()==IDS.size():
		return false
	prazo = agora+DIA if prazo<=0 or prazo>agora else agora+DIA-((agora-prazo)%DIA)
	# O estoque zero ainda pertence à oferta do dia, mesmo depois da última venda.
	var usadas := []
	for placa in lab.expedicao.equipe.get_children():
		var outra = placa.jogador.feira
		if outra!=self and outra.prazo>agora:
			usadas.append(outra.estoque.map(func(q): return q>=0))
	# Sorteie lendários uma única vez, inclusive quando duas vitrines coincidem.
	var lendarios := [randi_range(1,100),randi_range(1,100)]
	for tentativa in 32:
		estoque = []
		for id in IDS.size():
			var dado: int = lendarios[0] if id==5 else (lendarios[1] if id==7 else randi_range(1,100))
			estoque.append(LIMITE[id] if dado<=CHANCE[RARIDADE[id]] else -1)
		if estoque.map(func(q): return q>=0) not in usadas:
			break
	cor = randi_range(0,9)
	lab._salvar(false)
	return true

func icone(id: int) -> Texture2D:
	if id==4:
		return pets.textura(-1)
	var img := AtlasTexture.new()
	if id>=5:
		img.atlas = preload("res://arte/raridades.png")
		img.region = Rect2(512*((id-5)%3)+26,512*((id-5)/3)+8,460,469)
	else:
		img.atlas = ATLAS
		img.region = RECORTES[id]
	img.filter_clip = true
	return img

func _equipar(i: int, id: int, quantidade: int) -> void:
	jogador.equipar_item(i,IDS[id],icone(id),quantidade)

func conceder_poco_expedicao() -> void:
	# Torna a concessão idempotente se o carregamento/rede repetir a chamada.
	perder_poco_expedicao()
	for i in 2:
		if jogador.itens_rapidos[i].is_empty():
			_equipar(i,0,4)
			jogador.itens_rapidos[i]["temporarias"] = 4
			return

func perder_poco_expedicao() -> void:
	for i in 2:
		var item: Dictionary = jogador.itens_rapidos[i]
		var temporarias: int = item.get("temporarias",0)
		if temporarias<=0:
			continue
		item["quantidade"] = maxi(0,item.get("quantidade",0)-temporarias)
		item["temporarias"] = 0
		if item["quantidade"]<=0:
			jogador.retirar_item(i)

func espaco(id: int) -> int:
	var livre := -1
	for i in 2:
		var item: Dictionary = jogador.itens_rapidos[i]
		if item.is_empty():
			if livre<0:
				livre = i
		elif item.id==IDS[id]:
			return i
	return livre

func impedimento(id: int) -> String:
	if estoque[id]<=0:
		return "Esgotado"
	if seiva<PRECO[id]:
		return "Seiva insuficiente"
	if id!=4 and espaco(id)<0:
		return "Espaços cheios"
	return ""

func comprar(id: int) -> bool:
	if lab.expedicao.visitante:
		return lab.expedicao.jogo.get_node("Cooperativo").solicitar_compra(id)
	return comprar_local(id)

func comprar_local(id: int) -> bool:
	if renovar(int(Time.get_unix_time_from_system())) or not id in range(IDS.size()) or impedimento(id)!="":
		return false
	if id==4:
		pets.estoque.append(cor)
	else:
		var i := espaco(id)
		_equipar(i,id,1+jogador.itens_rapidos[i].get("quantidade",0))
	seiva -= PRECO[id]
	estoque[id] -= 1
	lab._salvar(false)
	return true

func usar(i: int) -> bool:
	if i not in [0,1] or jogador.vida<=0 or not jogador.combate.em_expedicao:
		return false
	var item: Dictionary = jogador.itens_rapidos[i]
	if item.is_empty() or not efeitos.consumir(IDS.find(item.id)):
		return false
	_gastar(i)
	return true

func reviver() -> bool:
	for i in 2:
		if jogador.itens_rapidos[i].get("id","")=="casulo":
			_gastar(i)
			return true
	return false

func _gastar(i: int) -> void:
	gastou.emit(i)
	var item: Dictionary = jogador.itens_rapidos[i]
	item.quantidade -= 1
	if item.get("temporarias",0)>0:
		item.temporarias -= 1
	if item.quantidade==0:
		jogador.retirar_item(i)
	lab._salvar(false)

func coletar_seiva() -> void:
	recolheu.emit()
	seiva += 1
	efeitos.mostrar("seiva","+1 seiva")
	lab._salvar(false)

