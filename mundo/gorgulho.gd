extends Node2D

const ATLAS := preload("res://arte/gorgulho_feira.png")
const ESCALA_NPC := .91
var loja = preload("res://interface/mercador.tscn").instantiate()
var npc: Sprite2D
var quadro := -1
var gesto := 5.
var pausa := 0.
var penumbra := GradientTexture2D.new()
const BANCADAS := preload("res://arte/bancadas_viajante.png")
const AMPLIACAO := 1.2
const ESCALA := .37*AMPLIACAO
const TEMA := preload("res://interface/tema.tres")
var figuras: Array[Sprite2D] = []
var luzes: Array[Sprite2D] = []
var placa := Label.new()
var perto := false
var tempo := 0.
@onready var exp := get_parent().get_parent()

func _ready() -> void:
	penumbra.fill = GradientTexture2D.FILL_RADIAL
	penumbra.fill_from = Vector2(.5,.5)
	penumbra.fill_to = Vector2(1,.5)
	penumbra.gradient = Gradient.new()
	penumbra.gradient.offsets = PackedFloat32Array([0,.45,.78,1])
	penumbra.gradient.colors = PackedColorArray([Color.WHITE,Color(Color.WHITE,.84),Color(Color.WHITE,.26),Color.TRANSPARENT])
	var piso := Sprite2D.new()
	piso.name = "Calçamento"
	piso.texture = preload("res://arte/piso_feira.png")
	piso.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	piso.scale = Vector2.ONE*.94
	piso.position = Vector2(0,60)
	piso.modulate = Color("bc939edb")
	piso.show_behind_parent = true
	add_child(piso)
	_bancada("Poções",Rect2(90,22,704,441),Vector2(-323,-72),451,Vector2(667,152),
		[116,363,180,302,666,217,750,260,771,330,674,364,312,459,214,443,121,399])
	_peca("Gorgulho",Rect2(0,0,240,254),Vector2.ZERO,ESCALA_NPC,238,Vector2(98,44)*AMPLIACAO)
	_pose(5)
	_bancada("Ferramentas",Rect2(895,30,680,449),Vector2(323,-72),460,Vector2(948,290),
		[964,275,1033,244,1502,227,1556,303,1517,384,1376,465,1263,432,975,365])
	_bancada("Relíquias",Rect2(99,463,690,470),Vector2(-401,158),910,Vector2(679,593),
		[127,758,267,703,686,684,760,797,660,831,339,922,178,869,128,830])
	_bancada("Carroça",Rect2(895,480,718,451),Vector2(401,158),896,Vector2(1334,651),
		[920,717,983,665,1457,627,1590,668,1590,693,1495,705,1502,765,1472,836,1346,910,1004,858])
	placa.theme = TEMA
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.z_as_relative = false
	placa.z_index = 242
	placa.position = Vector2(-340,-296)
	placa.size = Vector2(680,70)
	placa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placa.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	placa.add_theme_font_size_override("font_size",23)
	placa.add_theme_color_override("font_color",Color("ffda92"))
	placa.add_theme_color_override("font_outline_color",Color("1c0f25"))
	placa.add_theme_constant_override("outline_size",8)
	add_child(placa)
	add_child(loja)

func _bancada(nome: String, recorte: Rect2, ponto: Vector2, pe: int, chama: Vector2, contorno: Array) -> void:
	var corpo := StaticBody2D.new()
	corpo.name = nome
	corpo.position = ponto
	add_child(corpo)
	var origem := Vector2(recorte.get_center().x,pe)
	var col := CollisionPolygon2D.new()
	var pontos := PackedVector2Array()
	for i in range(0,contorno.size(),2):
		pontos.append((Vector2(contorno[i],contorno[i+1])-origem)*ESCALA)
	col.polygon = pontos
	corpo.add_child(col)
	var arte := _arte(corpo,BANCADAS,recorte,ESCALA,pe-recorte.position.y,-33.*AMPLIACAO)
	var acabamento := ShaderMaterial.new()
	acabamento.shader = preload("res://mundo/mercadorias.gdshader")
	acabamento.set_shader_parameter("fase",luzes.size()*1.67)
	acabamento.set_shader_parameter("chama",chama)
	arte.material = acabamento
	var luz := Sprite2D.new()
	luz.texture = exp.brilhos.halo
	luz.position = chama-origem
	var aditivo := CanvasItemMaterial.new()
	aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	luz.material = aditivo
	arte.add_child(luz)
	luzes.append(luz)

func _peca(nome: String, recorte: Rect2, ponto: Vector2, escala: float, base: int, tamanho: Vector2) -> void:
	var corpo := StaticBody2D.new()
	corpo.name = nome
	corpo.position = ponto
	add_child(corpo)
	var col := CollisionShape2D.new()
	var forma := CapsuleShape2D.new()
	forma.radius = tamanho.y*.5
	forma.height = tamanho.x
	col.rotation = PI*.5
	col.position.y = -tamanho.y*.4
	col.shape = forma
	corpo.add_child(col)
	npc = _arte(corpo,ATLAS,recorte,escala,base,col.position.y)

func _pose(i: int) -> void:
	if quadro==i:
		return
	quadro = i
	desenhar_pose(npc,i)

func desenhar_pose(arte: Sprite2D, i: int) -> void:
	var coluna := i%6
	var x: int = [42,288,534,781,1029,1273][coluna]
	var y := floori(i/6.)*256
	var pe: int = [160,407,654,901,1148,1394][coluna]
	arte.region_rect = Rect2(x,y,238,255)
	arte.offset = arte.region_rect.size*.5-Vector2(pe-x,238)

func _animar(delta: float) -> void:
	# A aproximação pode inverter a sequência sem reiniciar a pose.
	var destino := 18. if perto else 5.
	if (perto and gesto<18.) or (not perto and gesto>5.):
		gesto = move_toward(gesto,destino,delta*14.)
		pausa = 0.
	else:
		pausa += delta
		var ciclo := fposmod(pausa,6.3)
		var mover := smoothstep(.95,2.36,ciclo)-smoothstep(3.,4.65,ciclo)
		# No quadro 23 a mão larga a lapela.
		gesto = destino+(4. if perto else -5.)*mover
	_pose(roundi(gesto))

func _arte(corpo: StaticBody2D, atlas: Texture2D, recorte: Rect2, escala: float, base: float, profundidade: float) -> Sprite2D:
	var arte := Sprite2D.new()
	arte.texture = atlas
	arte.region_enabled = true
	arte.region_rect = recorte
	arte.region_filter_clip_enabled = true
	arte.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	arte.offset.y = recorte.size.y*.5-base
	arte.scale = Vector2.ONE*escala
	arte.z_as_relative = false
	arte.z_index = roundi((position.y+corpo.position.y+profundidade)/10.)
	corpo.add_child(arte)
	figuras.append(arte)
	return arte

func atualizar(jogador: Node2D) -> void:
	var p := to_local(jogador.global_position)
	for placa_vida in exp.equipe.get_children():
		var outro: Vector2 = to_local(placa_vida.jogador.global_position)
		if outro.y> -55 and (p.y<= -55 or outro.length()<p.length()):
			p = outro
	perto = (p.length()<211 and p.y> -80) if perto else (p.length()<175 and p.y> -55)
	placa.visible = p.length()<430 and p.y> -55 and placa.get_global_transform_with_canvas().origin.y>=86
	var texto := "Gorgulho  •  Mercador"
	if perto:
		texto += "\n[ %s ]  Comprar"%exp.lab.painel.get_node("%Teclas").nome_atalho("interagir")
		if exp.equipe.get_child_count()>1:
			texto += "  •  ou toque no seu retrato"
	placa.text = texto
	for figura in figuras:
		var d := figura.to_local(jogador.global_position)
		var cobre := d.y<0 and d.y> -figura.region_rect.size.y and absf(d.x)<figura.region_rect.size.x*.46
		figura.modulate.a = .48 if cobre else 1.

func _unhandled_input(evento: InputEvent) -> void:
	if perto and exp.sala==exp.Rota.ESPECIAL and evento.is_action_pressed("interagir"):
		var indice := 0
		if evento is InputEventJoypadButton:
			indice = evento.device
		elif exp.visitante:
			for i in exp.equipe.get_child_count():
				if exp.equipe.get_child(i).jogador==exp.b:
					indice = i
					break
		if not pode_comprar(indice):
			return
		loja.abrir(indice)
		exp.som.tocar("painel")
		get_viewport().set_input_as_handled()

func pode_comprar(indice: int) -> bool:
	if indice<0 or indice>=exp.equipe.get_child_count():
		return false
	var dono = exp.equipe.get_child(indice).jogador
	return pode_comprar_jogador(dono)

func pode_comprar_jogador(dono: Node2D) -> bool:
	if not is_instance_valid(dono):
		return false
	var pos := to_local(dono.global_position)
	return dono.vida>0 and pos.length()<211 and pos.y> -80

func _process(delta: float) -> void:
	tempo += delta
	_animar(delta)
	for i in luzes.size():
		var fase := tempo+i*1.75
		var chama := .82+.09*sin(fase*4)+.06*sin(fase*9.3)+.03*sin(fase*17)
		luzes[i].scale = Vector2.ONE*(2.6+chama*.8)
		luzes[i].modulate = Color("ff962d",.62*chama)

func _sombra(p: Vector2, raio: Vector2, alfa: float, angulo := 0.) -> void:
	draw_set_transform(p,angulo)
	draw_texture_rect(penumbra,Rect2(-raio,2*raio),false,Color("1b0918",alfa))

func _draw() -> void:
	_sombra(Vector2(0,-6),Vector2(76,21),.42)
	_sombra(Vector2(-31,1),Vector2(24,9),.68)
	_sombra(Vector2(29,-5),Vector2(29,9),.64)
	# Apoios no atlas: pés, fardos, caixas e roda da carroça.
	var apoios := [
		[Vector2(185,420),Vector2(314,456),Vector2(417,408),Vector2(683,367),Vector2(721,342)],
		[Vector2(998,371),Vector2(1100,387),Vector2(1280,442),Vector2(1376,461),Vector2(1486,390)],
		[Vector2(196,859),Vector2(335,916),Vector2(430,887),Vector2(610,832),Vector2(692,825)],
		[Vector2(1042,860),Vector2(1349,910),Vector2(1455,837)]]
	for i in luzes.size():
		var arte := luzes[i].get_parent() as Sprite2D
		var origem := arte.region_rect.position-arte.get_rect().position
		var p: Vector2 = arte.get_parent().position
		_sombra(p+Vector2(0,-28),Vector2(167,54),.33,[-.18,.16,-.14,.13][i])
		for apoio in apoios[i]:
			_sombra(p+(apoio-origem)*ESCALA,Vector2(37,12),.57)
