extends CanvasLayer

# O anfitrião simula o mundo. Os convidados enviam somente controles.
const PORTA := 28416
const ACOES := ["esquivar","golpear","investir","defender","impacto"]
const ATOR := preload("res://personagem/besouro.tscn")
const Espelho := preload("res://mundo/espelho.gd")
var espelho := Espelho.new()
const Interpolacao := preload("res://mundo/interpolacao.gd")
const FluxoEstado := preload("res://mundo/fluxo_estado.gd")
var pos_jogadores := Interpolacao.new()
var pos_mundo := Interpolacao.new()
var fluxo := FluxoEstado.new()
var sala_fluxo := -2
var canal: ENetMultiplayerPeer
var jogadores := {}
var ordem := {}
var personagens_jogadores := {}
var codigo := ""
var servidor := false
var painel := PanelContainer.new()
var endereco := LineEdit.new()
var senha := LineEdit.new()
var mensagem := Label.new()
var faixa := Label.new()
var centro_rede := CenterContainer.new()
var copiar_ip := Button.new()
var copiar_codigo := Button.new()
var ip_sala := ""
var tempo := 0.
var tempo_entrada := 0.0
var ultima_entrada := Vector2.ZERO
var ultimos_botoes := -1
var ultima_sala := -2
var relogio := 0
var recebido := -1
var prontos := {}
var pendentes := {}
var entrada_em_curso := false
var marcadores := {}
var mascaras_originais := {}
var pets_remotos := {}
var datos_pets := {}
@onready var jogo = get_parent()
@onready var exp = jogo.get_node("Expedicao")
@onready var b: Besouro = jogo.get_node("Besouro")

func _ready() -> void:
	layer = 14
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1
	multiplayer.peer_disconnected.connect(_saiu)
	multiplayer.peer_connected.connect(_aguardar)
	multiplayer.connected_to_server.connect(_conectado)
	multiplayer.server_disconnected.connect(_falhou)
	multiplayer.connection_failed.connect(_sem_resposta)
	_interface()

func _exit_tree() -> void:
	espelho.liberar_reserva()

func _interface() -> void:
	add_child(faixa)
	faixa.theme = exp.TEMA
	preload("res://interface/posicionamento.gd").colocar(faixa,Vector2(.5,0),Vector2(-350,92),Vector2(700,40))
	faixa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	faixa.add_theme_constant_override("outline_size",6)
	faixa.add_theme_color_override("font_outline_color",Color("1a0e23"))
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.text = "F6   •   Cooperativo"
	faixa.visible = false
	add_child(centro_rede)
	centro_rede.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro_rede.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro_rede.add_child(painel)
	painel.theme = exp.TEMA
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
	var copia := HBoxContainer.new()
	coluna.add_child(copia)
	for botao in [copiar_ip,copiar_codigo]:
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.disabled = true
		copia.add_child(botao)
	copiar_ip.text = "Copiar IP"
	copiar_codigo.text = "Copiar código"
	copiar_ip.pressed.connect(func(): DisplayServer.clipboard_set(ip_sala))
	copiar_codigo.pressed.connect(func(): DisplayServer.clipboard_set(codigo))
	var linha := HBoxContainer.new()
	coluna.add_child(linha)
	for texto in ["Criar sala","Entrar","Desconectar","Fechar"]:
		var btn := Button.new()
		btn.text = texto
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_acao.bind(texto))
		linha.add_child(btn)
	painel.hide()
	centro_rede.hide()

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
	centro_rede.visible = valor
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
	else:
		if not endereco.text.strip_edges().is_valid_ip_address():
			mensagem.text = "IP inválido ou sem resposta. Confira o endereço do anfitrião."
		elif senha.text.length()!=6 or not senha.text.is_valid_int():
			mensagem.text = "Informe o código de seis dígitos da sala."
		else:
			entrar(endereco.text.strip_edges(),senha.text)

func hospedar(ip := "*") -> void:
	canal = ENetMultiplayerPeer.new()
	canal.set_bind_ip(ip)
	if canal.create_server(PORTA,3)!=OK:
		canal = null
		mensagem.text = "Não foi possível abrir a porta UDP %d."%PORTA
		return
	multiplayer.multiplayer_peer = canal
	servidor = true
	mascaras_originais[b] = b.collision_mask
	b.collision_mask |= 2
	codigo = str(100000+Crypto.new().generate_random_bytes(4).decode_u32(0)%900000)
	ip_sala = ip if ip!="*" else ""
	copiar_ip.disabled = ip_sala.is_empty()
	copiar_codigo.disabled = false
	jogadores[1] = b
	ordem[1] = 0
	personagens_jogadores[1] = b.personagem_id
	datos_pets[1] = _dados_pets_locais()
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
		_pedir.rpc_id(1,codigo,b.personagem_id)

func _aguardar(id: int) -> void:
	if servidor:
		pendentes[id] = Time.get_ticks_msec()+12000

func _publicar_grupo() -> void:
	for id in jogadores:
		if id!=1:
			_grupo.rpc_id(id,ordem,personagens_jogadores)

@rpc("any_peer","call_remote","reliable")
func _pedir(chave: String, personagem_id: int) -> void:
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
	_adicionar(id,n,personagem_id)
	_publicar_grupo()
	_legenda()

func _adicionar(id: int, n: int, personagem_id := 0) -> void:
	if exp.equipe.get_child_count()==0:
		exp.adicionar_jogador(b,exp.lab.pets)
	var j := ATOR.instantiate() as Besouro
	j.remoto = true
	j.replica = not servidor
	j.definir_personagem(clampi(int(personagem_id),0,1))
	mascaras_originais[j] = j.collision_mask
	j.collision_mask |= 2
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
		datos_pets[id] = []
	jogadores[id] = j
	ordem[id] = n
	personagens_jogadores[id] = j.personagem_id
	prontos[id] = -1
	_identificar(j,n)

func colisao_entre_jogadores(permitida: bool) -> void:
	if not servidor:
		return
	for j in mascaras_originais:
		if not is_instance_valid(j):
			continue
		var base: int = mascaras_originais[j]
		j.collision_mask = (base | 2) if permitida else (base & ~2)

func _identificar(j: Besouro,n: int) -> void:
	for placa in exp.equipe.get_children():
		if placa.jogador==j:
			placa.indice = n
			placa.cor = placa.CORES[n]
			if not marcadores.has(j):
				var rotulo := Label.new()
				j.add_child(rotulo)
				rotulo.position = Vector2(-50,-166)
				rotulo.size = Vector2(100,34)
				rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
				exp._rotulo(rotulo,19)
				marcadores[j] = rotulo
				marcadores[j].z_as_relative = false
				marcadores[j].z_index = 290
			marcadores[j].text = "J%d"%(n+1)
			marcadores[j].add_theme_color_override("font_color",placa.cor)

@rpc("authority","call_remote","reliable")
func _grupo(ids: Dictionary, tipos: Dictionary) -> void:
	if not canal or servidor or not multiplayer.get_unique_id() in ids:
		return
	exp.visitante = true
	b.replica = true
	b.definir_personagem(clampi(int(tipos.get(multiplayer.get_unique_id(),b.personagem_id)),0,1))
	inventario()
	for id in jogadores.keys():
		if id not in ids:
			_remover(id)
	for id in ids:
		if id==multiplayer.get_unique_id():
			jogadores[id] = b
			ordem[id] = ids[id]
			personagens_jogadores[id] = b.personagem_id
		elif not id in jogadores:
			_adicionar(id,ids[id],tipos.get(id,0))
	_identificar(b,ids[multiplayer.get_unique_id()])
	_enviar_pets.rpc_id(1,_dados_pets_locais())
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
	personagens_jogadores.erase(id)
	jogadores.erase(id)
	datos_pets.erase(id)
	if j==b:
		return
	for pet in pets_remotos.get(id,[]):
		if is_instance_valid(pet):
			pet.queue_free()
	pets_remotos.erase(id)
	exp.resgate.caidos.erase(j)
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
	mascaras_originais.erase(j)
	j.queue_free()

func _falhou() -> void:
	if canal and not servidor:
		_desligar()
		mensagem.text = "Conexão encerrada. Confira IP, código e se a sala está no laboratório."
		_abrir(true)

func _sem_resposta() -> void:
	_falhou()
	mensagem.text = "IP inválido ou sem resposta. Confira se o anfitrião está na sala."

func _desligar() -> void:
	if not canal:
		return
	servidor = false
	canal.close()
	canal = null
	ip_sala = ""
	copiar_ip.disabled = true
	copiar_codigo.disabled = true
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if exp.visitante and exp.sala>=0:
		exp.voltar()
	exp.visitante = false
	exp.hordas.set_physics_process(true)
	b.replica = false
	if mascaras_originais.has(b):
		b.collision_mask = mascaras_originais[b]
		mascaras_originais.erase(b)
	for id in jogadores.keys():
		_remover(id)
	for j in mascaras_originais.keys():
		if is_instance_valid(j):
			j.collision_mask = mascaras_originais[j]
	mascaras_originais.clear()
	for dono in pets_remotos:
		for pet in pets_remotos[dono]:
			if is_instance_valid(pet):
				pet.queue_free()
	pets_remotos.clear()
	datos_pets.clear()
	personagens_jogadores.clear()
	if marcadores.has(b):
		_identificar(b,0)
		marcadores[b].queue_free()
		marcadores.erase(b)
	prontos.clear()
	pendentes.clear()
	pos_jogadores.limpar()
	pos_mundo.limpar()
	fluxo.limpar()
	tempo_entrada = 0.
	ultimos_botoes = -1
	ultima_sala = -2
	recebido = -1
	espelho.limpar()
	espelho.liberar_reserva()
	mensagem.text = "Desconectado. Você pode continuar sozinho."

	_legenda()

func _physics_process(delta: float) -> void:
	faixa.visible = false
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
		_atualizar_pets_remotos(delta)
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
				j.vida,j.combate.energia,queda.get("tempo",0.),queda.get("ajuda",0.),queda.get("morto",false),j.combate.guarda])
		var h = exp.hordas
		if sala_fluxo!=exp.sala:
			fluxo.limpar()
			sala_fluxo = exp.sala
		var mundo := fluxo.codificar(fluxo.compactar(espelho.capturar(exp,jogadores))) if exp.sala>=0 else PackedByteArray()
		for id in jogadores:
			if id!=1:
				_estado.rpc_id(id,relogio,exp.sala,exp.marcada,exp.carregando,get_tree().paused,lista,
					[h.ativa,h.atual,h.total],mundo)
	else:
		var livre: bool = not painel.visible and not exp.lab.painel.bloqueado_local() and not get_tree().paused and not exp.carregando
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
		tempo_entrada += delta
		var mudou: bool = direcao!=ultima_entrada or botoes!=ultimos_botoes or exp.sala!=ultima_sala
		if not entrada_em_curso and tempo_entrada>=1./30. and (mudou or tempo_entrada>=.10):
			_movimento.rpc_id(1,direcao,botoes,exp.sala)
			ultima_entrada = direcao
			ultimos_botoes = botoes
			ultima_sala = exp.sala
			tempo_entrada = 0.

func _process(delta: float) -> void:
	if servidor or not canal or not exp.visitante:
		return
	var agora := Time.get_ticks_usec()/1000000.0
	var posicoes := pos_jogadores.posicoes(agora)
	for id in posicoes:
		if jogadores.has(id) and is_instance_valid(jogadores[id]):
			jogadores[id].position = posicoes[id]
	espelho.mover_copias(pos_mundo.posicoes(agora))
	_atualizar_pets_remotos(delta)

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
func _estado(seq: int,sala: int,marcada: bool,carga: bool,pausa: bool,lista: Array,horda: Array,mundo: PackedByteArray) -> void:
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
		pos_jogadores.limpar()
		pos_mundo.limpar()
		fluxo.limpar()
		if sala<0:
			exp.voltar()
		else:
			exp._entrar(sala,exp.Rota.direcao(exp.sala,sala))
	if pausa:
		faixa.text = "Anfitrião em pausa"
	else:
		_legenda()
	var agora := Time.get_ticks_usec()/1000000.0
	var posicoes_jogadores := {}
	for p in lista:
		if not jogadores.has(p[0]):
			continue
		var j: Besouro = jogadores[p[0]]
		posicoes_jogadores[p[0]] = p[1]
		var vida_anterior := j.vida
		j.vida = p[5]
		j.combate.energia = p[6]
		if p.size()>10:
			j.combate.guarda = p[10]
		if j==b and j.vida<vida_anterior:
			j.combate.feedback(vida_anterior-j.vida)
			j.combate.tremer_camera.emit(.45)
			j.reagir_ao_impacto(null,true)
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
	pos_jogadores.registrar(posicoes_jogadores,agora)
	if sala>=0:
		exp.hordas.ativa = horda[0]
		exp.hordas.atual = horda[1]
		exp.hordas.total = horda[2]
		var registros := fluxo.expandir(fluxo.decodificar(mundo))
		var posicoes_mundo := {}
		for registro in registros:
			posicoes_mundo[registro[0]] = registro[2]
		pos_mundo.registrar(posicoes_mundo,agora)
		espelho.aplicar(exp,jogadores,registros,pos_mundo.posicoes(agora))

func _enviar_seiva(id: int) -> void:
	if servidor and id in jogadores:
		_seiva.rpc_id(id)

func creditar_seiva(j: Besouro) -> void:
	if not servidor:
		j.feira.coletar_seiva()
	elif j==b:
		j.feira.coletar_seiva()
	else:
		var id = jogadores.find_key(j)
		if id!=null:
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
	var estoque := _vetor_estoque(b.feira)
	_dados_feira.rpc_id(1,b.feira.seiva,b.feira.prazo,b.feira.cor,estoque)

@rpc("any_peer","call_remote","reliable")
func _dados_feira(seiva: int,prazo: int,cor: int,estoque: PackedInt32Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not servidor or not id in jogadores or exp.sala>=0 or estoque.size()!=jogadores[id].feira.IDS.size():
		return
	var feira = jogadores[id].feira
	feira.seiva = maxi(0,seiva)
	feira.prazo = maxi(0,prazo)
	feira.cor = clampi(cor,0,9)
	feira.estoque.clear()
	for quantidade in estoque:
		feira.estoque.append(quantidade)

func solicitar_compra(item_id: int) -> bool:
	if not exp.visitante or not canal or item_id not in range(b.feira.IDS.size()):
		return false
	_pedir_compra.rpc_id(1,item_id)
	return true

@rpc("any_peer","call_remote","reliable")
func _pedir_compra(item_id: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not servidor or not id in jogadores:
		return
	if exp.sala!=exp.Rota.ESPECIAL or get_tree().paused or item_id not in range(jogadores[id].feira.IDS.size()):
		push_warning("Compra cooperativa recusada: sala, pausa ou item inválido. peer=%d sala=%d item=%d"%[id,exp.sala,item_id])
		_compra_recusada.rpc_id(id,item_id)
		return
	var j: Besouro = jogadores[id]
	var vendedor = exp.terreno.mercado
	if not is_instance_valid(vendedor) or not vendedor.pode_comprar_jogador(j):
		push_warning("Compra cooperativa recusada: jogador fora do alcance do mercador. peer=%d"%id)
		_compra_recusada.rpc_id(id,item_id)
		return
	var ok: bool = j.feira.comprar_local(item_id)
	_enviar_estado_compra.rpc_id(id,ok,item_id,j.feira.seiva,_vetor_estoque(j.feira),_vetor_inventario(j),j.feira.cor)

@rpc("authority","call_remote","reliable")
func _compra_recusada(item_id: int) -> void:
	if not exp.visitante:
		return
	var vendedor = exp.terreno.mercado
	if is_instance_valid(vendedor) and is_instance_valid(vendedor.loja):
		vendedor.loja.resultado_compra(false,item_id)

func _vetor_estoque(feira) -> PackedInt32Array:
	var dados := PackedInt32Array()
	for quantidade in feira.estoque:
		dados.append(int(quantidade))
	return dados

func _vetor_inventario(j: Besouro) -> PackedInt32Array:
	var dados := PackedInt32Array()
	for item in j.itens_rapidos:
		dados.append(j.feira.IDS.find(item.get("id","")))
		dados.append(int(item.get("quantidade",0)))
		dados.append(int(item.get("temporarias",0)))
	return dados

@rpc("authority","call_remote","reliable")
func _enviar_estado_compra(ok: bool,item_id: int,saldo: int,estoque: PackedInt32Array,itens: PackedInt32Array,cor_ovo: int) -> void:
	if not exp.visitante:
		return
	if estoque.size()!=b.feira.IDS.size() or itens.size()!=6:
		push_warning("Resposta de compra inválida: estoque=%d inventário=%d"%[estoque.size(),itens.size()])
		_compra_recusada(item_id)
		return
	b.feira.seiva = saldo
	b.feira.estoque.clear()
	for quantidade in estoque:
		b.feira.estoque.append(quantidade)
	if ok and item_id==4 and cor_ovo in range(b.feira.pets.CORES.size()):
		b.feira.pets.estoque.append(cor_ovo)
	for i in 2:
		var tipo := itens[i*3]
		var quantidade := itens[i*3+1]
		var temporarias := itens[i*3+2]
		if tipo>=0 and tipo<b.feira.IDS.size() and tipo!=4 and quantidade>0:
			b.feira._equipar(i,tipo,mini(quantidade,999))
			b.itens_rapidos[i]["temporarias"] = mini(temporarias,quantidade)
		else:
			b.retirar_item(i)
	b.feira.lab._salvar(false)
	var loja = exp.terreno.mercado.loja
	if is_instance_valid(loja):
		loja.resultado_compra(ok,item_id)

func publicar_inventario(id: int) -> void:
	if not servidor or not id in jogadores:
		return
	var j: Besouro = jogadores[id]
	_enviar_estado_compra.rpc_id(id,false,-1,j.feira.seiva,_vetor_estoque(j.feira),_vetor_inventario(j),j.feira.cor)

@rpc("authority","call_remote","reliable")
func _inventario(itens: PackedInt32Array) -> void:
	if not exp.visitante or itens.size()!=6:
		return
	for i in 2:
		var tipo := itens[i*3]
		var quantidade := itens[i*3+1]
		var temporarias := itens[i*3+2]
		if tipo>=0 and tipo<b.feira.IDS.size() and tipo!=4 and quantidade>0:
			b.feira._equipar(i,tipo,mini(quantidade,999))
			b.itens_rapidos[i]["temporarias"] = mini(temporarias,quantidade)
		else:
			b.retirar_item(i)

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

func _dados_pets_locais() -> Array:
	var pets = exp.lab.pets
	var dados := []
	for id in pets.equipe:
		if id>=0 and id<pets.cores.size() and id<pets.humores.size():
			dados.append([pets.cores[id],pets.humores[id],pets.visual(id)])
	return dados

@rpc("any_peer","call_remote","reliable")
func _enviar_pets(dados: Array) -> void:
	var dono := multiplayer.get_remote_sender_id()
	if not servidor or not jogadores.has(dono) or dados.size()>2:
		return
	for p in dados:
		if not (p is Array) or p.size()!=3 or p[0] not in range(10) or p[1] not in range(6) or not exp.lab.pets.Acessorios.valido(p[2]):
			return
	datos_pets[dono] = dados
	_mostrar_pets(dono,dados)
	for cliente in jogadores:
		if cliente!=1:
			_pets_do_jogador.rpc_id(cliente,dono,dados)
	for existente in datos_pets:
		if existente!=dono and existente!=1:
			_pets_do_jogador.rpc_id(dono,existente,datos_pets[existente])
	if dono!=1:
		_pets_do_jogador.rpc_id(dono,1,datos_pets[1])

@rpc("authority","call_remote","reliable")
func _pets_do_jogador(dono: int,dados: Array) -> void:
	if dono==multiplayer.get_unique_id():
		return
	_mostrar_pets(dono,dados)

func _mostrar_pets(dono: int,dados: Array) -> void:
	for pet in pets_remotos.get(dono,[]):
		if is_instance_valid(pet):
			pet.queue_free()
	pets_remotos[dono] = []
	var jogador = jogadores.get(dono)
	if not is_instance_valid(jogador):
		return
	for i in dados.size():
		var p: Array = dados[i]
		if p.size()!=3 or p[0] not in range(10) or p[1] not in range(6):
			continue
		var colecao = preload("res://mundo/pets.gd").new()
		colecao.cores = [p[0]]
		colecao.humores = [p[1]]
		colecao.equipe = [0]
		colecao.visuais = [p[2]]
		var pet = preload("res://mundo/seguidor.gd").new()
		jogo.add_child(pet)
		pet.iniciar(colecao,0,i,jogador)
		pets_remotos[dono].append(pet)

func _atualizar_pets_remotos(delta: float) -> void:
	for dono in pets_remotos:
		var jogador = jogadores.get(dono)
		if not is_instance_valid(jogador):
			continue
		var outros := []
		for outro_dono in pets_remotos:
			if outro_dono==dono:
				continue
			for pet in pets_remotos[outro_dono]:
				if is_instance_valid(pet):
					outros.append(pet.global_position)
		for pet in pets_remotos[dono]:
			if is_instance_valid(pet):
				pet.seguir(jogador,delta,outros)
				if exp.sala>=0:
					exp.terreno.profundidade(pet,[])

func atualizar_pets() -> void:
	if not canal:
		return
	var dados := _dados_pets_locais()
	if servidor:
		datos_pets[1] = dados
		for cliente in jogadores:
			if cliente!=1:
				_pets_do_jogador.rpc_id(cliente,1,dados)
	else:
		_enviar_pets.rpc_id(1,dados)


