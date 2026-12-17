extends RefCounted

# Um valor por categoria. Os quatro campos também cabem no código do terrário.
const ITENS := {
	1:["Orelhinhas de gato",preload("res://arte/tiara_gato.svg")],
	2:["Orelhas de morcego",preload("res://arte/orelhas_morcego.svg")],
	3:["Chapéu de frio",preload("res://arte/gorro.svg")],
	4:["Cartola",preload("res://arte/cartola.svg")],
	5:["Chapéu de palha",preload("res://arte/chapeu_palha.svg")],
	8:["Asas de morcego",preload("res://arte/asas_morcego.svg")],
	16:["Monóculo preto",preload("res://arte/monoculo.svg")],
	32:["Laço vermelho",preload("res://arte/laco_vermelho.svg")],
	64:["Duplo laço rosa",preload("res://arte/lacos_rosa.svg")]
}
const CAMPOS := [7,8,16,96]
const CAMADAS := ["Cabeca","Asas","Monoculo","Lacos"]
# Centro da faixa, curvatura, meia largura e espessura da borda inferior.
# Coordenadas locais de cada peça, em pixels do SVG.
const ENCAIXES := [
	Vector4.ZERO, Vector4(6,54,144,16), Vector4(40,42,135,12),
	Vector4(85,23,154,4), Vector4(103,-30,150,4), Vector4(87,-15,183,4)
]

static func valido(valor: int) -> bool:
	return valor>=0 and valor<128 and (valor&7)<=5 and (valor&96)!=96

static func aplicar(item: CanvasItem, valor: int, humor: int, lado := 512.0) -> void:
	item.material.set_shader_parameter("encaixe",ENCAIXES[valor & 7])
	item.material.set_shader_parameter("cabeca",valor & 7)
	for i in CAMPOS.size():
		var codigo := valor & int(CAMPOS[i])
		var p := item.get_node_or_null(CAMADAS[i]) as Sprite2D
		if not codigo:
			if p:
				p.hide()
			continue
		if not p:
			p = Sprite2D.new()
			p.name = CAMADAS[i]
			p.show_behind_parent = i==1
			p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			item.add_child(p)
		p.texture = ITENS[codigo][1]
		p.show()
	item.set_meta("visual",valor)
	if valor:
		posicionar(item,valor,humor,lado)

static func posicionar(item: CanvasItem, valor: int, humor: int, lado := 512.0, pose := 0) -> void:
	var centro := Vector2([19,0,-10][humor%3],0)
	var topo: float = [-200,-211,-96,-169][pose]
	var olho := Vector2([23,0,-8,24,-1,-14][humor],[-19,-14,-21,-4,-10,-20][humor])
	if pose>=2:
		centro.x = 0
		olho = Vector2(0,34 if pose==2 else -1)
	elif pose==1:
		olho.y -= 12
	var fator := lado/512.0
	var origem := Vector2.ZERO
	if item is Control:
		origem = Vector2.ONE*lado/2
		if lado<150:
			fator *= 0.84
			origem.y += lado*0.037
	for i in CAMPOS.size():
		var codigo := valor & int(CAMPOS[i])
		if not codigo:
			continue
		var p := item.get_node(CAMADAS[i]) as Sprite2D
		var pos := centro
		var escala := 1.0
		match i:
			0:
				pos.y = topo+[0,16,-12,-20,-16,-2][codigo]
				escala = 0.91 if pose==1 else 1.0
			1:
				pos.y = topo+161
				escala = 0.87 if item is Control else 1.0
				pos.x = 0
			2:
				pos = olho+Vector2(31,36)
			3:
				if codigo==32:
					pos += Vector2(0,181 if pose!=2 else 195)
					escala = 0.69
				else:
					pos.y = topo+64
					escala = 0.88
		p.scale = Vector2.ONE*escala*fator
		p.position = origem+pos*fator
		if i==0:
			# A máscara acompanha a peça, inclusive nos quadros menores de pouso e piscada.
			p.scale.x *= [1.0,1.07,1.14,1.13,1.04,1.0][codigo]
			if item is Control and lado<150:
				p.scale.x /= 0.84
				p.position.y = lado*(0.5+pos.y/512.0+0.014)
			item.material.set_shader_parameter("peca",Vector4(p.position.x,p.position.y,p.scale.x,p.scale.y))
