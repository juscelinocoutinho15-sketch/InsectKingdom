extends CanvasLayer

const QUEDA := preload("res://arte/queda_besouro.png")
const ESPERA := 40.
const AJUDA := 5.
var caidos := {}
var tela := ColorRect.new()
var botao := Button.new()
var atraso := 0.
@onready var exp = get_parent()

func _ready() -> void:
	layer = 9
	tela.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	tela.theme = preload("res://interface/tema.tres")
	tela.color = Color("170d21da")
	add_child(tela)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.hide()
	var centro := CenterContainer.new()
	tela.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation",22)
	centro.add_child(coluna)
	var figura := TextureRect.new()
	figura.texture = AtlasTexture.new()
	figura.texture.atlas = QUEDA
	figura.texture.region = Rect2(941,947,312,300)
	figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.custom_minimum_size = Vector2(640,280)
	coluna.add_child(figura)
	var titulo := Label.new()
	titulo.theme_type_variation = &"Titulo"
	titulo.text = "Expedição encerrada"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size",48)
	titulo.add_theme_color_override("font_color",Color("ffd795"))
	coluna.add_child(titulo)
	botao.text = "Renascer no laboratório"
	botao.custom_minimum_size.y = 78
	botao.pressed.connect(exp.voltar)
	coluna.add_child(botao)

func _cair(j: Besouro) -> void:
	j.velocity = Vector2.ZERO
	j.combate.limpar()
	j.feira.efeitos.limpar()
	j._sprite.hide()
	var pose := Sprite2D.new()
	pose.texture = QUEDA
	pose.region_enabled = true
	pose.region_filter_clip_enabled = true
	pose.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pose.scale = Vector2.ONE*.405
	pose.flip_h = j._sprite.flip_h
	j.add_child(pose)
	var aviso := Label.new()
	aviso.theme = preload("res://interface/tema.tres")
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.position = Vector2(-240,-160)
	aviso.size.x = 480
	aviso.z_as_relative = false
	aviso.z_index = 302
	aviso.add_theme_color_override("font_color",Color("ffda89"))
	aviso.add_theme_constant_override("outline_size",7)
	aviso.add_theme_color_override("font_outline_color",Color("210f22"))
	j.add_child(aviso)
	var barra := ProgressBar.new()
	barra.position = Vector2(154,38)
	barra.size = Vector2(172,10)
	barra.show_percentage = false
	barra.max_value = AJUDA
	barra.step = .001
	for tipo in ["background","fill"]:
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color("20132c") if tipo=="background" else Color("72ffd0")
		estilo.set_corner_radius_all(5)
		barra.add_theme_stylebox_override(tipo,estilo)
	aviso.add_child(barra)
	caidos[j] = {"pose":pose,"aviso":aviso,"barra":barra,"tempo":0.,"ajuda":0.,"aliado":null,"morto":false}

func _pose(j: Besouro, estado: Dictionary) -> void:
	var progresso: float = estado.ajuda/AJUDA
	var i := roundi(15.*minf(1.,estado.tempo/.85)*(1.-progresso))
	var linha := i/4
	var y: int = [0,315,635,940][linha]
	var base: int = [312,628,925,1228][linha]
	var pose: Sprite2D = estado.pose
	pose.region_rect = Rect2((i%4)*313,y,313,base-y+2)
	pose.offset.y = -pose.region_rect.size.y*.5+3.
	pose.position.y = -j.elevacao
	estado.barra.visible = progresso>0
	estado.barra.value = estado.ajuda
	if progresso>0:
		pose.modulate = Color.WHITE.lerp(Color(1.4,1.75,1.4),.5+.5*sin(estado.ajuda*7.))
		estado.aviso.text = "Levantando  ·  %.1f s"%(AJUDA-estado.ajuda)
	else:
		pose.modulate = Color.WHITE
		estado.aviso.text = "[%s] Ajudar  ·  %d s"%[exp.lab.painel.get_node("%Teclas").nome_atalho("interagir"),ceili(ESPERA-estado.tempo)]
	estado.aviso.visible = estado.tempo>=.85 and not estado.morto
	if estado.morto:
		pose.modulate = Color("81718eaa")

func levantar(j: Besouro, hp: int) -> void:
	if caidos.has(j):
		caidos[j].pose.queue_free()
		caidos[j].aviso.queue_free()
		caidos.erase(j)
	j._sprite.show()
	j.vida = hp
	j.velocity = Vector2.ZERO
	j._acao = Besouro.Acao.REPOUSO
	j._quadro = 0
	j._atualizar_sprite()

func _ajudante(j: Besouro) -> Besouro:
	for placa in exp.equipe.get_children():
		var outro: Besouro = placa.jogador
		if not outro.interagindo():
			continue
		if outro.vida<=0 or outro.combate.ativo() or outro.global_position.distance_to(j.global_position)>114.:
			continue
		if caidos.values().any(func(e): return e.aliado==outro and e!=caidos[j]):
			continue
		var linha := PhysicsRayQueryParameters2D.create(j.global_position,outro.global_position,1)
		if j.get_world_2d().direct_space_state.intersect_ray(linha).is_empty():
			return outro
	return null

func atualizar(delta: float) -> bool:
	var vivos := 0
	for placa in exp.equipe.get_children():
		var j: Besouro = placa.jogador
		if j.vida<=0 and not caidos.has(j):
			if j.feira.reviver():
				j.combate.limpar()
				j.feira.efeitos.limpar()
				levantar(j,50)
				j.feira.efeitos.mostrar("cura","Casulo  +50 HP")
			else:
				_cair(j)
		if j.vida>0:
			vivos += 1
	for j in caidos.keys():
		var e: Dictionary = caidos[j]
		if e.morto:
			continue
		e.tempo += delta
		var aliado := _ajudante(j) if vivos and e.tempo>=.85 else null
		if aliado==null or aliado!=e.aliado:
			e.ajuda = 0.
		e.aliado = aliado
		if aliado:
			e.ajuda += delta
			if e.ajuda>=AJUDA-.00001 and e.tempo<=ESPERA+.00001:
				levantar(j,50)
				j.feira.efeitos.mostrar("cura","De volta!")
				continue
		e.morto = e.tempo>=ESPERA-.00001
		_pose(j,e)
		if vivos==0:
			e.aviso.hide()
	if vivos:
		atraso = 0.
		return false
	atraso += delta
	if atraso>=1.1 and not tela.visible:
		for placa in exp.equipe.get_children():
			placa.jogador.feira.perder_poco_expedicao()
		exp.hud.hide()
		exp.lab.painel.hide()
		exp.lab.painel.set_process_input(false)
		tela.show()
		get_tree().paused = true
		botao.grab_focus()
	return true

func entrar(especial: bool) -> void:
	for placa in exp.equipe.get_children():
		var j: Besouro = placa.jogador
		if j.vida<=0:
			if especial:
				levantar(j,j.VIDA_MAX)
				j.feira.efeitos.mostrar("cura","Renascimento")
			else:
				if not caidos.has(j):
					_cair(j)
				caidos[j].aliado = null
				caidos[j].ajuda = 0.
				if caidos[j].morto:
					caidos[j].pose.hide()
					caidos[j].aviso.hide()
		if j!=exp.b:
			j.global_position = exp.b.global_position+Vector2(0,1).rotated(placa.indice*TAU/3.)*54
			j.velocity = Vector2.ZERO

func limpar() -> void:
	for j in caidos.keys():
		if is_instance_valid(j):
			levantar(j,j.VIDA_MAX)
	caidos.clear()
	atraso = 0.
	if tela.visible:
		tela.hide()
		exp.hud.show()
		exp.lab.painel.show()
		get_tree().paused = false
		exp.lab.painel.set_process_input(true)
