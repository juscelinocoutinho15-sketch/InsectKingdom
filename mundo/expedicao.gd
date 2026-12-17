extends Node2D

const Rota := preload("res://interface/rota.gd")
const ARTE := "res://arte/clareira_pintada.png"
const Clareira := preload("res://mundo/clareira.gd")
var terreno := Clareira.new()
var hordas := preload("res://mundo/hordas.gd").new()
var projeteis := Node2D.new()
var gotas_seiva := Node2D.new()
var resgate := preload("res://mundo/resgate.gd").new()
var estado := Label.new()
var vida_chefe := Control.new()
var brilhos := preload("res://mundo/brilhos.gd").new()
var mata: Texture2D
const TEMA := preload("res://interface/tema.tres")
var sala := -1
var origem_teste := -1
var posicao_teste := Vector2.ZERO
var marcada := false
var visitante := false
var reunidos := {}
var vivos := 0
var carregando := false
var abertura := 0.0
var tempo := 0.0
var hud := CanvasLayer.new()
var equipe := HBoxContainer.new()
const Medalhao := preload("res://interface/vida.gd")
var mini := Rota.new()
var titulo := Label.new()
var aviso := Label.new()
var tela := ColorRect.new()
var barra := ProgressBar.new()
var fundo := Sprite2D.new()
@onready var jogo := get_parent()
@onready var lab := $"../Bancadas"
@onready var mapa := $"../Laboratorio/Mapa"
@onready var porta := $"../Laboratorio/Obstaculos/Porta"
@onready var b := $"../Besouro"
@onready var camera := $"../Camera2D"
@onready var som := $"../Som"

func _ready() -> void:
	position = Vector2(4000,0)
	z_index = -4
	fundo.centered = false
	fundo.show_behind_parent = true
	add_child(fundo)
	add_child(terreno)
	add_child(hordas)
	add_child(projeteis)
	add_child(gotas_seiva)
	add_child(resgate)
	add_child(brilhos)
	hud.layer = 2
	add_child(hud)
	mini.compacto = true
	mini.position = Vector2(1370,101)
	mini.size = Vector2(280,133)
	hud.add_child(mini)
	mini.hide()
	_rotulo(hud,titulo,Vector2(26,101),Vector2(630,50),26)
	var placa := StyleBoxFlat.new()
	placa.bg_color = Color("140f24df")
	placa.set_corner_radius_all(14)
	titulo.add_theme_stylebox_override("normal",placa)
	titulo.hide()
	_rotulo(hud,estado,Vector2(26,156),Vector2(230,43),23)
	equipe.position = Vector2(20,875)
	equipe.add_theme_constant_override("separation",8)
	equipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(equipe)
	equipe.hide()
	estado.add_theme_stylebox_override("normal",placa)
	estado.hide()
	vida_chefe.position = Vector2(466,101)
	vida_chefe.size = Vector2(740,86)
	vida_chefe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(vida_chefe)
	vida_chefe.draw.connect(_barra_chefe)
	vida_chefe.hide()
	_rotulo(hud,aviso,Vector2(380,888),Vector2(912,60),26)
	aviso.hide()
	tela.color = Color("150e25")
	hud.add_child(tela)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rotulo(tela,Label.new(),Vector2(0,206),Vector2(1672,80),48).text = "Terrário Contaminado"
	var roteiro := Rota.new()
	tela.add_child(roteiro)
	roteiro.position = Vector2(411,330)
	roteiro.size = Vector2(850,350)
	roteiro.atual = 0
	_rotulo(tela,Label.new(),Vector2(0,735),Vector2(1672,60),28).text = "Carregando expedição…"
	tela.add_child(barra)
	barra.position = Vector2(526,824)
	barra.size = Vector2(620,15)
	barra.show_percentage = false
	tela.hide()

func _rotulo(pai: Node, l: Label, pos: Vector2, tamanho: Vector2, fonte: int) -> Label:
	l.theme = TEMA
	l.position = pos
	l.size = tamanho
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",fonte)
	l.add_theme_constant_override("outline_size",7)
	l.add_theme_color_override("font_color",Rota.OURO)
	l.add_theme_color_override("font_outline_color",Color("140d24"))
	pai.add_child(l)
	return l

func adicionar_jogador(jogador: Besouro, pets) -> void:
	var indice := equipe.get_child_count()
	if indice >= 4:
		return
	if jogador!=b:
		var cfg := ConfigFile.new()
		if not jogador.remoto:
			cfg.load(lab.arquivo)
		if pets==lab.pets:
			pets = preload("res://mundo/pets.gd").new()
		jogador.feira.iniciar(lab,jogador,pets,indice,cfg)
		jogador.combate.em_expedicao = true
		if not jogador.som.is_connected(som.tocar):
			jogador.som.connect(som.tocar)
	var placa := Medalhao.new()
	equipe.add_child(placa)
	placa.iniciar(jogador,pets,indice)
	if lab.painel.mostrar_direcional or DisplayServer.is_touchscreen_available():
		equipe.position = Vector2(374,875) if indice < 2 else Vector2(20,243)

func _barra_chefe() -> void:
	var chefe := hordas.chefe
	if not chefe:
		return
	var fonte := TEMA.default_font
	var nome := "Goliat Furioso" if chefe.furioso else "Goliat   •   Besouro-gigante"
	vida_chefe.draw_string_outline(fonte,Vector2(0,31),nome,HORIZONTAL_ALIGNMENT_CENTER,740,28,9,Color("1c1025"))
	vida_chefe.draw_string(fonte,Vector2(0,31),nome,HORIZONTAL_ALIGNMENT_CENTER,740,28,Color("ff8760" if chefe.furioso else "ffe1a4"))
	for i in 3:
		vida_chefe.draw_rect(Rect2(18+i*3,42+i*3,704-i*6,32-i*6),[Color("180d22"),Color("da9f61"),Color("35162e")][i])
	var largura := 688.*chefe.vida/chefe.VIDA
	vida_chefe.draw_rect(Rect2(26,50,largura,16),Color("c83045"))
	vida_chefe.draw_rect(Rect2(26,50,largura,5),Color("ff805c"))
	for i in range(1,10):
		vida_chefe.draw_rect(Rect2(25+68.8*i,50,2,16),Color("421128aa"))
	for x in [19,721]:
		vida_chefe.draw_set_transform(Vector2(x,58),PI/4)
		vida_chefe.draw_rect(Rect2(-13,-13,26,26),Color("311733"))
		vida_chefe.draw_rect(Rect2(-10,-10,20,20),Rota.OURO)
		vida_chefe.draw_rect(Rect2(-7,-7,14,14),Color("973344"))

func marcar() -> void:
	if visitante:
		lab._fechar()
		return
	marcada = not marcada
	lab._fechar()
	if marcada:
		aviso.text = "Terrário Contaminado    •    Atravesse a porta ao sul"
	aviso.visible = marcada

func _process(delta: float) -> void:
	if carregando:
		return
	tempo += delta
	if sala>=0:
		if sala==Rota.CHEFE:
			vida_chefe.visible = hordas.ativa and hordas.chefe.mostrar_vida()
			vida_chefe.queue_redraw()
			estado.visible = not hordas.ativa or hordas.chefe.estado==hordas.Goliat.AUSENTE
		var fase := "Horda %d/%d"%[maxi(1,hordas.atual),hordas.total] if hordas.ativa else "Passagem livre"
		if not hordas.ativa and vivos>1:
			fase = "Reúnam-se na saída"
		estado.text = fase
		_ambiente()
		_acompanhar(1.0-exp(-9.0*delta))
		queue_redraw()
		return
	var antes := abertura
	abertura = move_toward(abertura,1.0 if marcada else 0.0,delta*1.3)
	if antes!=abertura:
		mapa.material.set_shader_parameter("abertura",smoothstep(0,1,abertura))
		if abertura==1.0 or antes==1.0:
			porta.disabled = abertura==1.0
	if marcada and equipe.get_child_count()>1:
		aviso.text = "Porta sul   •   %d/%d na entrada"%[_na_porta(),equipe.get_child_count()]
	aviso.visible = marcada and (b.position.y<683 or equipe.get_child_count()>1) and not lab.fundo.visible

func _ambiente() -> void:
	terreno.animar(fundo,tempo)
	brilhos.atualizar(sala,fundo.texture==Clareira.ESTUFA,tempo)

func _unhandled_key_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo and sala>=0 and not carregando and not get_tree().paused and b.is_physics_processing():
		if evento.keycode in [KEY_1,KEY_2] and not visitante:
			b.feira.usar(evento.keycode-KEY_1)
			get_viewport().set_input_as_handled()
			return
	if visitante or equipe.get_child_count()>1 or not OS.is_debug_build() or carregando or sala<0 or sala==Rota.CHEFE or lider().vida<=0 or get_tree().paused:
		return
	if not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	match evento.get_keycode_with_modifiers():
		KEY_B:
			get_viewport().set_input_as_handled()
			_entrar(Rota.CHEFE,Vector2.DOWN)
		KEY_N:
			if sala!=Rota.ESPECIAL:
				get_viewport().set_input_as_handled()
				origem_teste = sala
				posicao_teste = lider().position
				_entrar(Rota.ESPECIAL,Vector2.UP)

func lider() -> Besouro:
	if b.vida<=0:
		for placa in equipe.get_children():
			if placa.jogador.vida>0:
				return placa.jogador
	return b

func _na_porta() -> int:
	var n := 0
	for placa in equipe.get_children():
		var p: Vector2 = placa.jogador.position
		if absf(p.x-1408)<54 and p.y>979:
			n += 1
	return n

func _reuniao() -> int:
	reunidos.clear()
	vivos = 0
	for placa in equipe.get_children():
		if placa.jogador.vida<=0:
			continue
		vivos += 1
		var ponto := to_local(placa.jogador.global_position)
		for id in destinos():
			var dir := Rota.direcao(sala,id)
			var d := ponto-_portal(dir)
			if absf(d.dot(dir.orthogonal()))<91 and d.dot(dir)>-15:
				reunidos[id] = reunidos.get(id,0)+1
				break
	for id in reunidos:
		if reunidos[id]==vivos:
			return id
	return -1

func _physics_process(_delta: float) -> void:
	if carregando:
		return
	if visitante:
		if sala>=0 and not hordas.ativa:
			_reuniao()
		return
	if jogo.get_node("Cooperativo").aguardando():
		return
	if sala<0:
		if marcada and abertura==1.0 and absf(b.position.x-1408)<54 and b.position.y>979 and _na_porta()==equipe.get_child_count():
			_carregar()
		return
	if resgate.atualizar(_delta):
		return
	for inimigo in hordas.get_children():
		if inimigo!=hordas.chefe and (not is_instance_valid(inimigo.jogador) or inimigo.jogador.vida<=0):
			inimigo.jogador = lider()
	if hordas.ativa:
		return
	var destino := _reuniao()
	if destino==Rota.FIM:
		voltar()
	elif destino>=0:
		_entrar(destino,Rota.direcao(sala,destino))

func destinos() -> Array:
	if sala==Rota.ESPECIAL and origem_teste>=0:
		return [origem_teste]
	return [Rota.FIM] if sala==Rota.CHEFE else Rota.SAIDAS[sala]

func _portal(dir: Vector2) -> Vector2:
	if dir.x!=0:
		return Vector2(2840 if dir.x>0 else 232,Clareira.CENTRO.y)
	return Vector2(Clareira.CENTRO.x,1762 if dir.y>0 else 412)

func _acompanhar(peso: float) -> void:
	var metade: Vector2 = get_viewport_rect().size*0.5/camera.zoom
	var foco := 50.
	if hordas.chefe:
		foco += 144.*smoothstep(0.,160.,hordas.chefe.altura)
	var alvo := to_local(lider().global_position)-Vector2(0,foco)
	if hordas.chefe:
		alvo = alvo.lerp(Clareira.CENTRO-Vector2(0,115),hordas.chefe.foco)
	alvo = alvo.clamp(metade,Clareira.TAMANHO-metade)
	camera.position = camera.position.lerp(to_global(alvo),peso)
	terreno.profundidade(b,lab.seguidores.values())
	for placa in equipe.get_children():
		if placa.jogador!=b:
			terreno.profundidade(placa.jogador,[])

func _carregar() -> void:
	carregando = true
	aviso.hide()
	jogo.get_node("Treino").limpar()
	jogo.get_node("Treino").set_physics_process(false)
	lab.painel.process_mode = Node.PROCESS_MODE_DISABLED
	lab.painel.hide()
	b.set_physics_process(false)
	b.direcao_toque = Vector2.ZERO
	tela.show()
	barra.value = 0
	var erro := ResourceLoader.load_threaded_request(ARTE)
	var duracao := 0.0
	while erro==OK:
		await get_tree().process_frame
		duracao += get_process_delta_time()
		var status := ResourceLoader.load_threaded_get_status(ARTE)
		if status==ResourceLoader.THREAD_LOAD_FAILED or status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			break
		barra.value = minf(98,duracao*100)
		if duracao>=1.0 and status==ResourceLoader.THREAD_LOAD_LOADED:
			mata = ResourceLoader.load_threaded_get(ARTE)
			break
	tela.hide()
	lab.painel.show()
	lab.painel.process_mode = Node.PROCESS_MODE_ALWAYS
	b.set_physics_process(true)
	carregando = false
	if not mata:
		voltar()
		push_error("Falha ao carregar o Terrário Contaminado")
		return
	camera.limit_right = int(position.x+Clareira.TAMANHO.x)
	camera.limit_left = int(position.x)
	camera.limit_bottom = int(Clareira.TAMANHO.y)
	mini.visitadas.clear()
	hordas.concluidas.clear()
	lab.painel.habilitar_treino(false)
	b.combate.em_expedicao = true
	b.combate.energia = 0
	if equipe.get_child_count()==0:
		adicionar_jogador(b,lab.pets)
	for placa in equipe.get_children():
		placa.jogador.combate.em_expedicao = true
	equipe.show()
	_entrar(0,Vector2.RIGHT)

func _entrar(id: int, dir: Vector2) -> void:
	reunidos.clear()
	vivos = 0
	if id==Rota.CHEFE:
		som.trocar_trilha(null)
	elif id==Rota.ESPECIAL:
		som.trocar_trilha(som.ESPECIAL)
	else:
		som.trocar_trilha(som.TERRARIO)
	sala = id
	if id not in mini.visitadas:
		mini.visitadas.append(id)
	mini.atual = id
	mini.queue_redraw()
	mini.show()
	titulo.text = "Terrário Contaminado    •    "+Clareira.NOMES[id]
	titulo.add_theme_color_override("font_color",Rota.cor(id))
	titulo.show()
	terreno.montar(id,fundo,mata)
	_ambiente()
	_posicionar(posicao_teste if id==origem_teste else to_global(_portal(-dir)+dir*210))
	resgate.entrar(id==Rota.ESPECIAL)
	if id!=Rota.ESPECIAL:
		origem_teste = -1
	hordas.iniciar(id)
	if visitante:
		hordas.set_physics_process(false)
		if hordas.chefe:
			hordas.chefe.set_physics_process(false)
			hordas.chefe.liberar_jogadores()
	titulo.visible = id!=Rota.CHEFE
	estado.visible = id!=Rota.CHEFE
	vida_chefe.hide()
	_acompanhar(1.0)
	camera.force_update_scroll()
	queue_redraw()

func _posicionar(p: Vector2) -> void:
	jogo._limpar_solo()
	b.combate.limpar()
	b.position = p
	b.velocity = Vector2.ZERO
	for pet in lab.seguidores.values():
		pet._posicionar(b)
		pet.rastro.clear()

func voltar() -> void:
	resgate.limpar()
	if terreno.mercado:
		terreno.remove_child(terreno.mercado)
		terreno.mercado.queue_free()
		terreno.mercado = null
	origem_teste = -1
	som.trocar_trilha(som.TRILHA)
	hordas.limpar()
	vida_chefe.hide()
	estado.hide()
	equipe.hide()
	for placa in equipe.get_children():
		placa.jogador.feira.efeitos.limpar()
		placa.jogador.vida = placa.jogador.VIDA_MAX
		placa.jogador.combate.em_expedicao = false
	b.combate.em_expedicao = false
	b.combate.energia = 0
	b.vida = b.VIDA_MAX
	var estava_no_terrario := sala>=0
	sala = -1
	marcada = false
	abertura = 0.0
	porta.disabled = false
	mapa.material.set_shader_parameter("abertura",0.0)
	mini.hide()
	titulo.hide()
	aviso.hide()
	fundo.texture = null
	brilhos.atualizar(-1,false,tempo)
	mata = null
	b.z_index = 0
	b.elevacao = 0
	for pet in lab.seguidores.values():
		pet.z_index = 0
		pet.elevacao = 0
	camera.limit_left = 0
	camera.limit_right = 2823
	camera.limit_bottom = 1088
	camera.position = Vector2(1412,544)
	camera.force_update_scroll()
	jogo.get_node("Treino").set_physics_process(true)
	lab.painel.habilitar_treino(true)
	_posicionar(Vector2(1408,736))
	for placa in equipe.get_children():
		if placa.jogador!=b:
			placa.jogador.position = b.position+Vector2.RIGHT*72*placa.indice
			placa.jogador.combate.limpar()
			placa.jogador.z_index = 0
			placa.jogador.elevacao = 0
	if estava_no_terrario:
		mapa.get_node("Terrario").fim_de_missao()
	queue_redraw()

func _draw() -> void:
	if sala<0:
		return
	for j in 68:
		var p := Vector2(fposmod(j*267.2+22*sin(tempo+j),3072),2048-fposmod(tempo*(12+j%7)+j*137,2048))
		var luz := Color("ffdf89" if fundo.texture==Clareira.ESTUFA else "ffa1dc",0.4+0.3*sin(tempo*1.8+j))
		draw_circle(p,8,Color(luz,luz.a*0.12),true,-1,true)
		draw_circle(p,1+j%3,luz,true,-1,true)
	if hordas.ativa:
		return
	for id in destinos():
		var dir := Rota.direcao(sala,id)
		var p := _portal(dir)
		var tom := Rota.cor(id) if id in [Rota.CHEFE,Rota.ESPECIAL,Rota.FIM] else Rota.VERDE
		var texto := "Avançar"
		if id==Rota.ESPECIAL:
			texto = "Sala especial"
		elif sala==Rota.ESPECIAL:
			texto = "Voltar"
		elif id==Rota.CHEFE:
			texto = "Chefe"
		elif id==Rota.FIM:
			texto = "Laboratório"
		if vivos>1:
			texto += "  %d/%d"%[reunidos.get(id,0),vivos]
		draw_set_transform(p,dir.angle())
		for j in 18:
			draw_rect(Rect2(-j*2,-84,38+j*2,168),Color(tom,0.024))
		for lado in [-1,1]:
			draw_line(Vector2(-26,lado*84),Vector2(36,lado*84),tom,4,true)
		for j in 3:
			var x := 22-j*20+6*sin(tempo*3)
			draw_polyline(PackedVector2Array([Vector2(x-16,-31),Vector2(x,0),Vector2(x-16,31)]),Color(tom,1-j*0.23),7,true)
		draw_set_transform(Vector2.ZERO)
		var legenda := p+Vector2(-110,-97 if dir.y>=0 else 112)
		draw_string_outline(TEMA.default_font,legenda,texto,HORIZONTAL_ALIGNMENT_CENTER,220,24,7,Color("1a1029"))
		draw_string(TEMA.default_font,legenda,texto,HORIZONTAL_ALIGNMENT_CENTER,220,24,tom)
