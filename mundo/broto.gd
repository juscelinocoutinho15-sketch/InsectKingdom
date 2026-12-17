extends Sprite2D

const TEXTURA := preload("res://arte/brotos.png")
const PIVOS := [Vector2(258,334),Vector2(256,337),Vector2(256,331),
	Vector2(208,412),Vector2(177,411),Vector2(204,410)]
# Quadro, ponto de apoio na pintura original e escala fixa em milésimos.
const PECAS := [
	[[3,215,122,137],[5,246,128,111],[4,91,214,-107],[5,264,258,86],[0,142,220,148],[1,301,265,123]],
	[[3,708,194,-160],[5,870,190,122],[4,617,230,-111],[0,852,252,89]],
	[[4,1400,175,125],[0,1334,124,376],[1,1252,170,209],[2,1354,206,271]],
	[[5,169,459,-138],[3,407,492,110],[0,162,570,127]],
	[[3,681,481,-235],[4,683,482,125],[5,903,556,137],[1,711,578,119]],
	[[5,1227,466,-139],[3,1416,518,119],[0,1273,570,110]],
	[[3,154,840,-172],[5,287,880,108],[1,151,858,114]],
	[[3,653,855,-160],[4,862,838,99],[0,901,888,110]],
	[[5,1198,791,-128],[3,1407,874,153],[4,1137,914,-128],[0,1428,909,131]]
]
var fase := 0.0

static func montar(ilha: Sprite2D, tipo: int) -> void:
	for dados in PECAS[tipo]:
		var parte := new()
		parte.texture = TEXTURA
		parte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		parte.hframes = 3
		parte.vframes = 2
		parte.frame = dados[0]
		parte.centered = false
		parte.offset = -PIVOS[parte.frame]
		parte.position = Vector2(dados[1],dados[2])-ilha.region_rect.position+ilha.get_rect().position
		parte.scale = Vector2(dados[3],absf(dados[3]))*.001
		parte.fase = ilha.position.x*.017+dados[1]*.079+dados[2]*.023
		parte.modulate = Color("ab94af") if parte.frame>=3 else Color("ebcfea")
		ilha.add_child(parte)

func animar(tempo: float) -> void:
	var onda := sin(tempo*1.64+fase)+.32*sin(tempo*2.76+fase*.68)
	rotation = onda*(.145 if frame>=3 else .092)
