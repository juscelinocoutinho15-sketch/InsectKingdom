extends CanvasLayer

# O anfitrião simula o mundo. Os convidados enviam somente controles.
const PORTA := 28416
const ACOES := ["esquivar","golpear","investir","defender","impacto"]
const ATOR := preload("res://personagem/besouro.tscn")
const Espelho := preload("res://mundo/espelho.gd")
var espelho := Espelho.new()
var canal: ENetMultiplayerPeer
var jogadores := {}
var ordem := {}
var codigo := ""
var servidor := false
var painel := PanelContainer.new()
var endereco := LineEdit.new()
var senha := LineEdit.new()
var mensagem := Label.new()
var faixa := Label.new()
var tempo := 0.
var relogio := 0
var recebido := -1
var alvo := {}
var prontos := {}
var pendentes := {}
var entrada_em_curso := false
var marcadores := {}
@onready var jogo = get_parent()
@onready var exp = jogo.get_node("Expedicao")
@onready var b: Besouro = jogo.get_node("Besouro")

func _ready() -> void:
	layer = 14
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_disconnected.connect(_saiu)
	multiplayer.peer_connected.connect(_aguardar)
	multiplayer.connected_to_server.connect(_conectado)
	multiplayer.server_disconnected.connect(_falhou)
	multiplayer.connection_failed.connect(_falhou)
	_interface()

func _interface() -> void:
	add_child(faixa)
	faixa.theme = exp.TEMA
	faixa.position = Vector2(485,92)
	faixa.size = Vector2(700,40)
	faixa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	faixa.add_theme_constant_override("outline_size",6)
	faixa.add_theme_color_override("font_outline_color",Color("1a0e23"))
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.text = "F6   •   Cooperativo"
	add_child(painel)
	painel.theme = exp.TEMA
	painel.position = Vector2(531,236)
	painel.custom_minimum_size.x = 610
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("21152ffb")
	estilo.border_color = Color("da9c52")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(22)
	estilo.set_content_margin_all(28)
	painel.add_theme_stylebox_override("panel",estilo)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation",14)
	painel.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "Expedição cooperativa"
	titulo.add_theme_color_override("font_color",Color("ffce77"))
	titulo.add_theme_font_size_override("font_size",32)
	coluna.add_child(titulo)
	mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensagem.custom_minimum_size = Vector2(540,65)
	mensagem.text = "Crie uma sala ou entre com o IP e o código do anfitrião."
	coluna.add_child(mensagem)
	endereco.placeholder_text = "IP do anfitrião no Radmin VPN"
	senha.placeholder_text = "Código da sala"
	senha.max_length = 6
	coluna.add_child(endereco)
	coluna.add_child(senha)
	var linha := HBoxContainer.new()
	coluna.add_child(linha)
	for texto in ["Criar sala","Entrar","Desconectar","Fechar"]:
		var btn := Button.new()
		btn.text = texto
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_acao.bind(texto))
		linha.add_child(btn)
	painel.hide()

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if exp.visitante and exp.sala>=0 and not painel.visible and not get_tree().paused and e.keycode in [KEY_1,KEY_2]:
			_usar.rpc_id(1,e.keycode-KEY_1)
			get_viewport().set_input_as_handled()
			return
		if e.keycode==KEY_F6 and not get_tree().paused and not exp.carregando:
			_abrir(not painel.visible)
			get_viewport().set_input_as_handled()
		elif painel.visible and e.keycode==KEY_ESCAPE:
			_abrir(false)
			get_viewport().set_input_as_handled()

func _abrir(valor: bool) -> void:
	painel.visible = valor
	b.menu_rede = valor
	if not valor:
		get_viewport().gui_release_focus()

func _acao(texto: String) -> void:
	if texto=="Fechar":
		_abrir(false)
	elif texto=="Desconectar":
		_desligar()
	elif canal or exp.sala>=0 or exp.carregando:
		mensagem.text = "Para criar ou entrar, desconecte e volte ao laboratório."
	elif texto=="Criar sala":
		var local := "*"
		for ip in IP.get_local_addresses():
			if ip.begins_with("26."):
				local = ip
				break
		hospedar(local)
	elif endereco.text.strip_edges().is_valid_ip_address() and senha.text.length()==6:
		entrar(endereco.text.strip_edges(),senha.text)
	else:
		mensagem.text = "Confira o IP e o código de seis dígitos."

func hospedar(ip := "*") -> void:
	canal = ENetMultiplayerPeer.new()
	canal.set_bind_ip(ip)
	if canal.create_server(PORTA,3)!=OK:
		canal = null
		mensagem.text = "Não foi possível abrir a porta UDP %d."%PORTA
		return
	multiplayer.multiplayer_peer = canal
	servidor = true
	codigo = str(100000+Crypto.new().generate_random_bytes(4).decode_u32(0)%900000)
	jogadores[1] = b
	ordem[1] = 0
	mensagem.text = "Código %s   •   Envie também o seu IP do Radmin ao amigo. Apenas o anfitrião marca a expedição."%codigo
	if ip!="*":
		mensagem.text = "IP %s   •   "%ip+mensagem.text
	_legenda()

func entrar(ip: String, chave: String) -> void:
	canal = ENetMultiplayerPeer.new()
	if canal.create_client(ip,PORTA)!=OK:
		canal = null
		mensagem.text = "Não foi possível conectar."
		return
	codigo = chave
	multiplayer.multiplayer_peer = canal
	mensagem.text = "Conectando…"

func _conectado() -> void:
	if canal and not servidor:
		_pedir.rpc_id(1,codigo)

func _aguardar(id: int) -> void:
	if servidor:
		pendentes[id] = Time.get_ticks_msec()+12000

func _publicar_grupo() -> void:
	for id in jogadores:
		if id!=1:
			_grupo.rpc_id(id,ordem)

@rpc("any_peer","call_remote","reliable")
func _pedir(chave: String) -> void:
	if not servidor:
		return
	var id := multiplayer.get_remote_sender_id()
	if id in jogadores or not pendentes.erase(id):
		return
	if chave!=codigo or exp.sala>=0 or exp.carregando or jogadores.size()>=4:
		canal.disconnect_peer(id)
		return
	var n := 1
	while n in ordem.values():
		n += 1
	_adicionar(id,n)
	_publicar_grupo()
	_legenda()

func _adicionar(id: int, n: int) -> void:
	if exp.equipe.get_child_count()==0:
		exp.adicionar_jogador(b,exp.lab.pets)
	var j := ATOR.instantiate() as Besouro
	j.remoto = true
	j.replica = not servidor
	j.position = Vector2(1412+70*n,555)
	jogo.add_child(j)
	exp.adicionar_jogador(j,exp.lab.pets)
	j.feira.efeitos.process_mode = Node.PROCESS_MODE_INHERIT if servidor else Node.PROCESS_MODE_DISABLED
	j.combate.em_expedicao = false
	j.combate.batida.connect(jogo._marcar_solo)
	j.combate.som.connect(exp.som.tocar)
	if servidor:
		j.feira.recolheu.connect(_enviar_seiva.bind(id))
		j.feira.gastou.connect(_enviar_gasto.bind(id))
	jogadores[id] = j
	ordem[id] = n
	prontos[id] = -1
	_identificar(j,n)

func _identificar(j: Besouro,n: int) -> void:
	for placa in exp.equipe.get_children():
		if placa.jogador==j:
			placa.indice = n
			placa.cor = placa.CORES[n]
			if not marcadores.has(j):
				marcadores[j] = exp._rotulo(j,Label.new(),Vector2(-50,-166),Vector2(100,34),19)
				marcadores[j].z_as_relative = false
				marcadores[j].z_index = 290
			marcadores[j].text = "J%d"%(n+1)
			marcadores[j].add_theme_color_override("font_color",placa.cor)

@rpc("authority","call_remote","reliable")
func _grupo(ids: Dictionary) -> void:
	if not canal or servidor or not multiplayer.get_unique_id() in ids:
		return
	exp.visitante = true
	b.replica = true
	inventario()
	for id in jogadores.keys():
		if id not in ids:
			_remover(id)
	for id in ids:
		if id==multiplayer.get_unique_id():
			jogadores[id] = b
			ordem[id] = ids[id]
		elif not id in jogadores:
			_adicionar(id,ids[id])
	_identificar(b,ids[multiplayer.get_unique_id()])
	_abrir(false)
	mensagem.text = "Conectado ao anfitrião."
	_legenda()

func _legenda() -> void:
	if canal and not jogadores.is_empty():
		faixa.text = "J%d   •   %d/4   •   F6"%[ordem[multiplayer.get_unique_id()]+1,jogadores.size()]
	else:
		faixa.text = "F6   •   Cooperativo"

func aguardando() -> bool:
	if servidor:
		for sala in prontos.values():
			if sala!=exp.sala:
				return true
	return false

func _saiu(id: int) -> void:
	pendentes.erase(id)
	if servidor and jogadores.has(id):
		_remover(id)
		_publicar_grupo()
		_legenda()

func _remover(id: int) -> void:
	var j: Besouro = jogadores[id]
	prontos.erase(id)
	ordem.erase(id)
	jogadores.erase(id)
	if j==b:
		return
	exp.resgate.caidos.erase(j)
	alvo.erase(j)
	marcadores.erase(j)
	for placa in exp.equipe.get_children():
		if placa.jogador==j:
			exp.equipe.remove_child(placa)
			placa.queue_free()
	for gota in exp.gotas_seiva.get_children():
		if gota.dono==j:
			gota.queue_free()
	for grupo in [exp.hordas,exp.projeteis]:
		for ator in grupo.get_children():
			if "jogador" in ator and ator.jogador==j:
				ator.jogador = exp.lider()
	j.queue_free()

func _falhou() -> void:
	if canal and not servidor:
		_desligar()
		mensagem.text = "Conexão encerrada. Confira IP, código e se a sala está no laboratório."
		_abrir(true)

func _desligar() -> void:
	if not canal:
		return
	servidor = false
	canal.close()
	canal = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if exp.visitante and exp.sala>=0:
		exp.voltar()
	exp.visitante = false
	exp.hordas.set_physics_process(true)
	b.replica = false
	for id in jogadores.keys():
		_remover(id)
	if marcadores.has(b):
		_identificar(b,0)
		marcadores[b].queue_free()
		marcadores.erase(b)
	prontos.clear()
	pendentes.clear()
	alvo.clear()
	recebido = -1
	espelho.limpar()
	mensagem.text = "Desconectado. Você pode continuar sozinho."

	_legenda()

func _physics_process(delta: float) -> void:
	faixa.visible = not exp.carregando and exp.sala!=exp.Rota.CHEFE and not get_tree().paused and (exp.sala<0 or canal!=null)
	if not canal or jogadores.is_empty():
		return
	if servidor:
		if aguardando():
			faixa.text = "Aguardando o carregamento da equipe…"
		else:
			_legenda()
		for id in pendentes.keys():
			if Time.get_ticks_msec()>pendentes[id]:
				pendentes.erase(id)
				canal.disconnect_peer(id)
		if jogadores.size()<2:
			return
		tempo += delta
		if tempo<.05:
			return
		tempo = 0.
		relogio += 1
		var lista := []
		for id in jogadores:
			var j: Besouro = jogadores[id]
			var queda: Dictionary = exp.resgate.caidos.get(j,{})
			lista.append([id,j.position,j._sprite.animation,j._sprite.frame,j._sprite.flip_h,
				j.vida,j.combate.energia,queda.get("tempo",0.),queda.get("ajuda",0.),queda.get("morto",false)])
		var h = exp.hordas
		var mundo := espelho.capturar(exp,jogadores) if exp.sala>=0 else []
		for id in jogadores:
			if id!=1:
				_estado.rpc_id(id,relogio,exp.sala,exp.marcada,exp.carregando,get_tree().paused,lista,
					[h.ativa,h.atual,h.total],mundo)
	else:
		var livre: bool = not painel.visible and not get_tree().paused and not exp.carregando
		var direcao := Input.get_vector("esquerda","direita","cima","baixo") if livre else Vector2.ZERO
		var botoes := 0
		if livre:
			for i in ACOES.size():
				if Input.is_action_just_pressed(ACOES[i]):
					_acao_rede.rpc_id(1,i,exp.sala)
					break
			for i in 3:
				if Input.is_action_pressed(["defender","impacto","interagir"][i]):
					botoes |= 1<<i
		if not entrada_em_curso:
			_movimento.rpc_id(1,direcao,botoes,exp.sala)
		for j in alvo:
			if is_instance_valid(j):
				j.position = j.position.lerp(alvo[j],1.-pow(2.,-55.*delta))

@rpc("any_peer","call_remote","unreliable_ordered",1)
func _movimento(d: Vector2, botoes: int, sala: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not servidor or not id in jogadores or not d.is_finite() or sala!=exp.sala or exp.carregando:
		return
	var j: Besouro = jogadores[id]
	j.direcao_toque = d.limit_length()
	j.botoes_rede = botoes & 7
	j.ultimo_pacote = Time.get_ticks_msec()
	prontos[id] = sala

@rpc("any_peer","call_remote","reliable")
func _acao_rede(i: int,sala: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not servidor or not id in jogadores or sala!=exp.sala or get_tree().paused or exp.carregando:
		return
	var j: Besouro = jogadores[id]
	if i>=0 and i<ACOES.size() and j.vida>0 and j.is_physics_processing():
		j.comando_rede = ACOES[i]

@rpc("authority","call_remote","unreliable_ordered",2)
func _estado(seq: int,sala: int,marcada: bool,carga: bool,pausa: bool,lista: Array,horda: Array,mundo: Array) -> void:
	if servidor or not exp.visitante or seq<=recebido or entrada_em_curso:
		return
	recebido = seq
	exp.marcada = marcada
	if (carga or sala>=0) and exp.sala<0:
		entrada_em_curso = true
		if exp.lab.aberta>=0:
			exp.lab._fechar()
		await exp._carregar()
		entrada_em_curso = false
		if not exp.visitante:
			exp.voltar()
		return
	if carga or exp.carregando:
		return
	if sala!=exp.sala:
		espelho.limpar()
		alvo.clear()
		if sala<0:
			exp.voltar()
		else:
			exp._entrar(sala,exp.Rota.direcao(exp.sala,sala))
	if pausa:
		faixa.text = "Anfitrião em pausa"
	else:
		_legenda()
	for p in lista:
		if not jogadores.has(p[0]):
			continue
		var j: Besouro = jogadores[p[0]]
		if not alvo.has(j) or j.position.distance_to(p[1])>135:
			j.position = p[1]
		alvo[j] = p[1]
		j.vida = p[5]
		j.combate.energia = p[6]
		var r = exp.resgate
		if j.vida<=0 and sala>=0:
			if not r.caidos.has(j):
				r._cair(j)
			var e: Dictionary = r.caidos[j]
			e.tempo = p[7]
			e.ajuda = p[8]
			e.morto = p[9]
			r._pose(j,e)
		elif r.caidos.has(j):
			r.levantar(j,j.vida)
		j._sprite.animation = p[2]
		j._sprite.frame = p[3]
		j._sprite.flip_h = p[4]
	if sala>=0:
		exp.hordas.ativa = horda[0]
		exp.hordas.atual = horda[1]
		exp.hordas.total = horda[2]
		espelho.aplicar(exp,jogadores,mundo)

func _enviar_seiva(id: int) -> void:
	if servidor and id in jogadores:
		_seiva.rpc_id(id)

@rpc("authority","call_remote","reliable")
func _seiva() -> void:
	if exp.visitante:
		b.feira.coletar_seiva()

func _enviar_gasto(i: int,id: int) -> void:
	if servidor and id in jogadores:
		_gasto.rpc_id(id,i)

@rpc("authority","call_remote","reliable")
func _gasto(i: int) -> void:
	if exp.visitante and i in [0,1] and not b.itens_rapidos[i].is_empty():
		b.feira._gastar(i)

@rpc("any_peer","call_remote","reliable")
func _usar(i: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if servidor and id in jogadores and not get_tree().paused and exp.sala>=0:
		jogadores[id].feira.usar(i)

func inventario() -> void:
	if not exp.visitante:
		return
	var itens := PackedInt32Array()
	for item in b.itens_rapidos:
		itens.append(b.feira.IDS.find(item.get("id","")))
		itens.append(item.get("quantidade",0))
	_itens.rpc_id(1,itens)

@rpc("any_peer","call_remote","reliable")
func _itens(itens: PackedInt32Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not servidor or not id in jogadores or exp.sala not in [-1,exp.Rota.ESPECIAL] or itens.size()!=4:
		return
	var j: Besouro = jogadores[id]
	for i in 2:
		var tipo := itens[i*2]
		var n := itens[i*2+1]
		if tipo>=0 and tipo<j.feira.IDS.size() and tipo!=4 and n>0:
			j.feira._equipar(i,tipo,mini(n,999))
		else:
			j.retirar_item(i)


