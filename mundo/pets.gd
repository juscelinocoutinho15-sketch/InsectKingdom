extends RefCounted

const NOMES := ["Verde","Marrom","Vermelho","Amarelo","Branco","Laranja","Roxo","Azul","Rosa","Preto"]
const HUMORES := ["Feliz","Indiferente","Caipira","Esnobe","Medroso","Comilão"]
const CORES := ["83cd52","996b4d","e5656d","e5cd45","e5e2d9","e59648","9f74c9","65bbe5","e59cc5","434049"]
const REPOUSO := preload("res://arte/slimes.png")
const SALTO := preload("res://arte/slimes_salto_padded.png")
const GESTOS := preload("res://arte/slimes_gestos.png")
const OVO := preload("res://arte/pets.png")
const Acessorios := preload("res://mundo/acessorios.gd")
const CAMPOS := ["cores","humores","equipe","estoque","slots","prazos","nascidos","apelidos","visuais"]
var visuais := []

func visual(id: int) -> int:
	if id>=0 and id<visuais.size() and visuais[id] is int and Acessorios.valido(visuais[id]):
		return visuais[id]
	return 0

func vestir(id: int, codigo: int) -> void:
	if id not in equipe or not Acessorios.ITENS.has(codigo):
		return
	while visuais.size()<=id:
		visuais.append(0)
	var atual := visual(id)
	for campo in Acessorios.CAMPOS:
		if codigo & campo:
			visuais[id] = (atual & ~campo) | (0 if (atual & campo)==codigo else codigo)
			break

const LIMITE_NOME := 16
var apelidos := []
var cores := []
var humores := []
var equipe := []
var estoque := []
var slots := [-1,-1,-1,-1]
var prazos := [0,0,0,0]
var nascidos := [-1,-1,-1,-1]

func carregar(cfg: ConfigFile) -> void:
	if cfg.has_section("slimes"):
		for chave in CAMPOS:
			var valor = cfg.get_value("slimes",chave,get(chave))
			if valor is Array:
				set(chave,valor)
		if not cfg.has_section_key("slimes","visuais"):
			var antigos_gatos: Array = cfg.get_value("slimes","com_orelhas",[])
			for id in cores.size():
				visuais.append(1 if id in antigos_gatos else 0)
		return
	# Converte apenas a coleção antiga. Preserva os dados originais em [pets].
	var anteriores: Array = cfg.get_value("pets","tipos",[])
	for tipo in anteriores:
		cores.append([0,2,6][tipo])
		humores.append(randi_range(0,5))
	equipe = cfg.get_value("pets","equipe",[])
	var quantidades: Array = cfg.get_value("pets","estoque",[0,0,0])
	for i in 3:
		for j in quantidades[i]:
			estoque.append([0,2,6][i])
	var antigos: Array = cfg.get_value("pets","slots",slots)
	for i in 4:
		if antigos[i]>=0:
			slots[i] = [0,2,6][antigos[i]]
	prazos = cfg.get_value("pets","prazos",prazos)

func gravar(cfg: ConfigFile) -> void:
	for chave in CAMPOS:
		cfg.set_value("slimes",chave,get(chave))

func apelido(id: int) -> String:
	return apelidos[id] if id>=0 and id<apelidos.size() else ""

func nomear(id: int, texto: String) -> void:
	if id<0 or id>=cores.size():
		return
	while apelidos.size()<=id:
		apelidos.append("")
	apelidos[id] = texto.strip_edges().left(LIMITE_NOME)

func equipar(id: int) -> bool:
	if id in equipe:
		equipe.erase(id)
	elif equipe.size()<2 and id>=0 and id<cores.size():
		equipe.append(id)
	else:
		return false
	return true

func incubar(slot: int, cor: int) -> bool:
	if slot not in [0,1,2,3] or slots[slot]!=-1 or cor not in estoque:
		return false
	estoque.erase(cor)
	slots[slot] = cor
	prazos[slot] = Time.get_unix_time_from_system()+60
	return true

func falta(slot: int) -> int:
	return maxi(0,ceili(prazos[slot]-Time.get_unix_time_from_system()))

func nascer() -> bool:
	var mudou := false
	for i in 4:
		if slots[i]>=0 and nascidos[i]<0 and falta(i)==0:
			nascidos[i] = randi_range(0,HUMORES.size()-1)
			mudou = true
	return mudou

func recolher(slot: int) -> bool:
	if slot not in [0,1,2,3] or nascidos[slot]<0:
		return false
	cores.append(slots[slot])
	humores.append(nascidos[slot])
	slots[slot] = -1
	nascidos[slot] = -1
	prazos[slot] = 0
	return true

func textura(humor: int, salto := false) -> AtlasTexture:
	var recorte := AtlasTexture.new()
	recorte.atlas = OVO if humor<0 else (SALTO if salto else REPOUSO)
	recorte.region = Rect2(0,512,512,512) if humor<0 else Rect2(512*(humor%3),512*(humor/3),512,512)
	if salto and humor>=0:
		recorte.region.position = Vector2(516*(humor%3)+2,516*(humor/3)+2)
	recorte.filter_clip = true
	return recorte

func gesto(humor: int, piscar: bool) -> AtlasTexture:
	var quadro := AtlasTexture.new()
	quadro.atlas = GESTOS
	var linha := humor/3 + (2 if piscar else 0)
	quadro.region = Rect2([7,364,722][humor%3],[0,333,700,1063][linha],356,331)
	quadro.filter_clip = true
	return quadro

func pintar(item: CanvasItem, cor: int, humor: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://mundo/slime.gdshader")
	mat.set_shader_parameter("tom",Color(CORES[cor]))
	item.material = mat
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	item.set("texture",textura(humor))
	if humor<0:
		return
	mat.set_shader_parameter("humor",humor)
