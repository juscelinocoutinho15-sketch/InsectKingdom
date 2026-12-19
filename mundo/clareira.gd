extends StaticBody2D

const ATLAS := preload("res://arte/ilhas.png")
const Broto := preload("res://mundo/broto.gd")
const ESTUFA := preload("res://arte/estufa_pintada.png")
var agua := ShaderMaterial.new()
var mata_vento := ShaderMaterial.new()
const EFEITOS := preload("res://mundo/ilhas.gdshader")
const LAJES := preload("res://arte/lajes.png")
var pedras: Array[Sprite2D] = []
const TAMANHO := Vector2(3072,2048)
const CENTRO := Vector2(1536,1090)
const NOMES := ["Raízes antigas","Bifurcação","Vasos esquecidos","Bosque de esporos",
	"Tronco oco","Jardim de pedra","Sala especial","Pedreira","Ninho de fungos",
	"Galeria alagada","Sala do chefe"]
const PERIMETRO := [Vector2(184,700),Vector2(390,520),Vector2(950,364),
	Vector2(2122,364),Vector2(2682,520),Vector2(2888,700),Vector2(2888,1330),
	Vector2(2620,1640),Vector2(2060,1810),Vector2(1012,1810),Vector2(452,1640),Vector2(184,1330)]

# Índice no atlas, centro da base no chão, escala (negativa espelha a arte).
const SALAS := [
	[[6,838,785,1.35],[0,1470,1090,1.48],[2,910,1520,0.82],[1,2240,710,1.16],[2,2360,1420,-1.1]],
	[[3,830,760,1.1],[8,2020,885,-1.35],[0,1180,1450,-1.4],[2,2460,1510,0.7]],
	[[4,1080,865,1.65],[3,2120,650,0.95],[4,2230,1430,-0.9],[6,615,1380,1.05]],
	[[2,930,830,1.38],[2,1160,640,0.64],[8,1950,1390,1.45],[5,2380,810,-1.15],[2,800,1490,-0.95]],
	[[0,1030,1090,-1.65],[8,2060,770,1.25],[6,2400,1490,-1.15],[2,620,1420,0.9]],
	[[1,885,805,-1.28],[3,1950,775,1.05],[6,1120,1460,1.2],[1,2280,1420,0.86]],
	[], # O piso e as bancadas da sala especial pertencem ao mercado.
	[[1,870,1080,1.35],[1,1180,940,-0.74],[5,2100,790,1.18],[1,2480,1470,1.2],[2,860,1530,0.88]],
	[[8,1090,760,-1.55],[2,1950,910,1.25],[2,2290,775,-0.88],[5,910,1430,1.22],[2,2260,1430,1.1]],
	[[3,820,790,1.3],[4,2200,790,-1.24],[0,975,1420,1.13],[3,2050,1470,-1.23]],
	[[7,740,740,1.06],[7,2332,740,-1.06],[5,2090,1530,1.13],[5,982,1530,-1.13]]
]
# Pontos de apoio em pixels de ilhas.png. As copas ficam livres para passar atrás.
const BASES := [
	[83,206,104,157,181,144,299,168,399,194,442,224,432,258,399,278,416,291,338,293,191,286,150,254,96,260,75,241],
	[604,254,644,209,709,190,762,157,839,158,879,203,910,206,940,232,925,262,893,283,747,298,649,293,608,273],
	[1105,236,1150,193,1203,166,1256,174,1323,196,1407,208,1433,241,1415,265,1315,298,1230,293,1130,277],
	[77,533,104,514,142,508,153,475,203,449,279,441,355,452,397,477,406,521,426,552,399,571,370,577,363,601,314,608,238,604,145,591,117,553,80,548],
	[591,580,645,546,677,493,744,455,853,453,901,489,889,546,938,582,862,579,814,608,692,610,644,598,596,608],
	[1106,520,1121,499,1161,488,1213,492,1282,452,1350,439,1408,458,1427,506,1415,553,1375,575,1334,610,1307,609,1240,590,1165,589,1152,574,1174,539,1113,537],
	[62,922,108,892,164,854,236,849,284,878,351,913,398,916,418,936,391,952,329,948,344,966,280,952,176,966,116,950,84,956],
	[597,927,648,855,711,835,770,851,860,831,898,856,910,910,941,932,939,949,851,958,735,962,617,953],
	[1067,943,1127,880,1192,845,1287,825,1380,856,1448,908,1443,933,1378,946,1391,962,1284,974,1187,956,1120,954,1145,926]
]
var borda := CollisionPolygon2D.new()
var ilhas: Array[Sprite2D] = []
const Mercado := preload("res://mundo/gorgulho.gd")
var mercado: Mercado

func _ready() -> void:
	agua.shader = preload("res://mundo/agua_estufa.gdshader")
	mata_vento.shader = agua.shader
	mata_vento.set_shader_parameter("estufa",false)
	borda.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	borda.polygon = PackedVector2Array(PERIMETRO)
	add_child(borda)

func montar(id: int, fundo: Sprite2D, mata: Texture2D) -> void:
	for parte in get_children():
		if parte!=borda:
			remove_child(parte)
			parte.queue_free()
	ilhas.clear()
	pedras.clear()
	mercado = null
	if id==preload("res://interface/rota.gd").ESPECIAL:
		mercado = Mercado.new()
		mercado.position = Vector2(1536,980)
		add_child(mercado)
	fundo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fundo.texture = ESTUFA if id in [1,2,5,6,9] else mata
	fundo.material = agua if fundo.texture==ESTUFA else mata_vento
	fundo.scale = TAMANHO/fundo.texture.get_size()
	fundo.flip_h = id in [2,3,5,7,10]
	fundo.modulate = Color("bdc3fc") if id==10 else Color.WHITE
	for dados in SALAS[id]:
		_ilha(dados[0],Vector2(dados[1],dados[2]),dados[3])
	# Grupos de lajes baixas, independentes das bases sólidas.
	var locais := [Vector2(530,1480),Vector2(1080,1040),Vector2(1380,585),
		Vector2(1730,1510),Vector2(2050,1120),Vector2(2590,920),Vector2(650,610)]
	for i in locais.size():
		var centro: Vector2 = locais[i]
		if mercado and absf(centro.x-mercado.position.x)<900:
			continue
		if ilhas.any(func(obj): return absf(centro.x-obj.position.x)<200*absf(obj.scale.x)+160 and absf(centro.y-obj.position.y)<160):
			continue
		var tipo := (i+id)%4
		_laje(centro,tipo,[0.29,0.21,0.26,0.18][tipo])
		match tipo:
			0:
				_laje(centro+Vector2(144,-47),1,0.16)
				_laje(centro+Vector2(-104,-78),2,0.13)
			1:
				_laje(centro+Vector2(-106,25),3,0.12)
			3:
				_laje(centro+Vector2(115,28),2,0.17)
				_laje(centro+Vector2(144,-35),0,0.10)

func _laje(ponto: Vector2, tipo: int, escala: float) -> void:
	var laje := Sprite2D.new()
	laje.texture = LAJES
	laje.hframes = 2
	laje.vframes = 2
	laje.frame = tipo
	laje.position = ponto
	laje.scale = Vector2.ONE*escala
	laje.modulate = Color("ae91aa") if tipo%2==0 else Color("987d94")
	laje.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sombra := Sprite2D.new()
	sombra.texture = LAJES
	sombra.hframes = 2
	sombra.vframes = 2
	sombra.frame = tipo
	sombra.position = ponto+Vector2(0,15*escala)
	sombra.scale = laje.scale*1.04
	sombra.modulate = Color("210f2175")
	sombra.texture_filter = laje.texture_filter
	add_child(sombra)
	add_child(laje)
	pedras.append(laje)

func altura(p: Vector2) -> float:
	var h := 0.0
	for laje in pedras:
		var d := (p-laje.position).abs()/laje.scale
		# Distância até a borda da face superior, com cantos chanfrados.
		var margem := minf(324-d.x,minf(172-d.y,(438-d.x-d.y)*0.71))
		h = maxf(h,36*laje.scale.x*smoothstep(-16,16,margem*laje.scale.x))
	return h

func _ilha(tipo: int, ponto: Vector2, escala: float) -> void:
	var arte := Sprite2D.new()
	arte.texture = ATLAS
	arte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	arte.region_enabled = true
	arte.region_rect = Rect2((tipo%3)*512,(tipo/3)*341,512,341)
	arte.region_filter_clip_enabled = true
	arte.position = ponto
	arte.scale = Vector2(escala,absf(escala))
	arte.offset.y = -74
	arte.z_as_relative = false
	var efeito := ShaderMaterial.new()
	efeito.shader = EFEITOS
	efeito.set_shader_parameter("tipo",tipo)
	efeito.set_shader_parameter("fase",ponto.x*.017+ponto.y*.011)
	arte.material = efeito
	add_child(arte)
	Broto.montar(arte,tipo)
	ilhas.append(arte)
	var forma := CollisionPolygon2D.new()
	var pontos := PackedVector2Array()
	var base: Array = BASES[tipo]
	for i in range(0,base.size(),2):
		var local := Vector2(base[i],base[i+1])-arte.region_rect.position+arte.get_rect().position
		pontos.append(arte.transform*local)
	forma.polygon = pontos
	add_child(forma)

func animar(fundo: Sprite2D, tempo: float) -> void:
	fundo.material.set_shader_parameter("tempo",tempo)
	for ilha in ilhas:
		ilha.material.set_shader_parameter("tempo",tempo)
		for broto in ilha.get_children():
			broto.animar(tempo)

func profundidade(jogador: Node2D, pets: Array) -> void:
	if mercado:
		mercado.atualizar(jogador)
	for ator in [jogador]+pets:
		var p := to_local(ator.global_position)
		ator.z_index = roundi(p.y/10)
		ator.elevacao = altura(p)
	for ilha in ilhas:
		ilha.z_index = roundi(ilha.position.y/10)
		var d := ilha.to_local(jogador.global_position)
		ilha.modulate.a = 0.6 if d.y<0 and d.y>-230 and absf(d.x)<195 else 1.0
