class_name Besouro
extends CharacterBody2D

signal som(evento: String)

## Velocidade de corrida em pixels por segundo.
@export_range(0.0, 1000.0, 1.0, "or_greater", "suffix:px/s") var velocidade := 367.5

# A barra de ritmo altera apenas a cadência das patas.
var ritmo := 1.0
var direcao_toque := Vector2.ZERO
var remoto := false
var menu_rede := false
var menu_local := false
var replica := false
var comando_rede := ""
var botoes_rede := 0
var ultimo_pacote := 0

func interagindo() -> bool:
	return bool(botoes_rede & 4) if remoto else Input.is_action_pressed("interagir")

enum Acao { REPOUSO, CORRIDA, APOIO, CHIFRE }
enum Rumo { LESTE, SUDESTE, SUL, SUDOESTE, OESTE, NOROESTE, NORTE, NORDESTE }

# A tela tem Y positivo para baixo. Os rumos avançam no sentido horário.
const NOMES := ["Leste", "Sudeste", "Sul", "Sudoeste", "Oeste", "Noroeste", "Norte", "Nordeste"]
const VISTAS := ["lateral", "diagonal", "frente", "diagonal", "lateral", "costas_diagonal", "costas", "costas_diagonal"]
const INVERTIDAS := [Rumo.SUDOESTE, Rumo.OESTE, Rumo.NOROESTE]
const RAIOS_SOMBRA := [32.31, 34.63, 38.46, 34.63, 32.31, 34.89, 35.65, 34.89]

const INTERVALO_CHIFRE := 6.0
const CICLO_CORRIDA := 0.8
const VELOCIDADE_BASE := 367.5
const QUADROS_CORRIDA := 16
const CICLO_REPOUSO := 2.0
const DURACAO_CHIFRE := 1.4
const QUADROS_REPOUSO := 32
const QUADROS_CHIFRE := 24
const APOIO := 0.14

var _acao := Acao.REPOUSO
var _rumo: int = Rumo.SUDESTE
var _quadro := 0
var _fracao := Vector2.ZERO
var _tempo_passo := 0.0
var _tempo_repouso := 0.0
var _tempo_apoio := 0.0
var _origem_apoio := 0
var _destino_apoio := 0


@onready var _origem := position
@onready var _sprite: AnimatedSprite2D = $Animacao
var elevacao := 0.0:
	set(valor):
		if elevacao!=valor:
			elevacao = valor
			_sprite.position.y = -valor
			queue_redraw()


@onready var combate = $Combate
const VIDA_MAX := 100
var vida := VIDA_MAX
var captor: Node
var tempo_atordoado := 0.0
var impulso_impacto := Vector2.ZERO
var brilho_impacto := 0.0
var nivel := 1
const ESPACOS_RAPIDOS := 2
var itens_rapidos: Array[Dictionary] = [{},{}]
var feira := preload("res://mundo/feira.gd").new()

func vida_maxima() -> int:
	return VIDA_MAX + (100 if tem_efeito("vigor") else 0)

func tem_efeito(tipo: String) -> bool:
	return feira.efeitos!=null and feira.efeitos.ativos.has(tipo)

func equipar_item(espaco: int, id: StringName, icone: Texture2D, quantidade := 1) -> bool:
	if espaco<0 or espaco>=ESPACOS_RAPIDOS or id.is_empty() or not icone or quantidade<=0:
		return false
	itens_rapidos[espaco] = {"id":id,"icone":icone,"quantidade":quantidade}
	return true

func retirar_item(espaco: int) -> void:
	if espaco>=0 and espaco<ESPACOS_RAPIDOS:
		itens_rapidos[espaco] = {}


func receber_dano(valor: int, simulado := false, origem: Node2D = null) -> int:
	if vida<=0:
		return 0
	var recebido: int = (0 if combate.protegido() else maxi(valor,0)) if simulado else combate.absorver_dano(valor,origem)
	var defesa: String = combate.resultado_defesa
	if not simulado and recebido>0 and feira.efeitos and feira.efeitos.escudo>0:
		feira.efeitos.escudo -= 1
		recebido = 0
	if not simulado:
		vida = maxi(0, vida - recebido)
	combate.feedback(recebido)
	if not simulado and valor>0 and (recebido>0 or defesa in ["BLOQUEIO","PERFEITO"]):
		reagir_ao_impacto(origem,recebido>0)
	return recebido


func reagir_ao_impacto(origem: Node2D = null, atordoar := true) -> void:
	brilho_impacto = .18
	_sprite.modulate = Color("ff8c7b") if atordoar else Color("8cf4e5")
	var efeito := preload("res://mundo/efeito_acerto.gd").new()
	get_parent().add_child(efeito)
	efeito.iniciar_contato(global_position+Vector2(0,-48),not atordoar)
	if not atordoar or vida<=0 or captor or replica:
		return
	var direcao := global_position-origem.global_position if is_instance_valid(origem) else Vector2.ZERO
	if direcao.length_squared()<.01 and is_instance_valid(origem) and "velocity" in origem:
		direcao = -origem.velocity
	if direcao.length_squared()<.01:
		direcao = -Vector2.from_angle(angulo_direcao())
	impulso_impacto = direcao.normalized()*255.
	tempo_atordoado = maxf(tempo_atordoado,.22)
	combate.interromper_por_impacto()


func _ready() -> void:
	reiniciar()


func reiniciar() -> void:
	captor = null
	tempo_atordoado = 0.
	impulso_impacto = Vector2.ZERO
	brilho_impacto = 0.
	if feira.efeitos:
		feira.efeitos.limpar()
	combate.limpar()
	vida = VIDA_MAX
	position = _origem
	_fracao = Vector2.ZERO
	velocity = Vector2.ZERO
	direcao_toque = Vector2.ZERO
	_rumo = Rumo.SUDESTE
	_acao = Acao.REPOUSO
	_quadro = 0
	_tempo_passo = 0.0
	_tempo_repouso = 0.0
	_tempo_apoio = 0.0
	_atualizar_sprite()
	_sprite.modulate = Color.WHITE
	queue_redraw()


func _physics_process(delta: float) -> void:
	brilho_impacto = maxf(0.,brilho_impacto-delta)
	if brilho_impacto<=0.:
		_sprite.modulate = Color.WHITE
	if vida<=0 or replica or menu_rede:
		return
	if tempo_atordoado>0.:
		var colisao := move_and_collide(impulso_impacto*delta)
		if colisao:
			impulso_impacto = impulso_impacto.slide(colisao.get_normal())
		impulso_impacto = impulso_impacto.move_toward(Vector2.ZERO,1100.*delta)
		velocity = impulso_impacto
		tempo_atordoado = maxf(0.,tempo_atordoado-delta)
		_acao = Acao.REPOUSO
		_tempo_passo = 0.
		_tempo_repouso = 0.
		_quadro = 0
		_atualizar_sprite()
		return
	var teclado := Input.get_vector("esquerda", "direita", "cima", "baixo") if not menu_local else Vector2.ZERO
	var entrada := teclado + (direcao_toque if not menu_local else Vector2.ZERO)
	var pedido := ""
	if not menu_local:
		for comando in ["esquivar", "golpear", "investir", "defender", "impacto"]:
			if Input.is_action_just_pressed(comando):
				pedido = comando
				break
	var defesa := not menu_local and Input.is_action_pressed("defender")
	var carga := not menu_local and Input.is_action_pressed("impacto")
	if remoto:
		if Time.get_ticks_msec()-ultimo_pacote>350:
			direcao_toque = Vector2.ZERO
			botoes_rede = 0
			comando_rede = ""
		entrada = direcao_toque
		pedido = comando_rede
		comando_rede = ""
		defesa = bool(botoes_rede & 1)
		carga = bool(botoes_rede & 2)
	if not combate.ativo() and pedido != "" and not entrada.is_zero_approx():
		_rumo = posmod(roundi(entrada.angle() / (PI / 4.0)), 8)
		queue_redraw()
	if combate.atualizar(delta, pedido, defesa, carga):
		_acao = Acao.REPOUSO
		_tempo_repouso = 0
		_tempo_passo = 0
		_fracao = Vector2.ZERO
		_quadro = combate.quadro
		_sprite.animation = combate.animacao + "_" + VISTAS[_rumo]
		_sprite.frame = _quadro
		_sprite.flip_h = _rumo in INVERTIDAS
	else:
		avancar(entrada, delta)


func avancar(entrada: Vector2, delta: float) -> void:
	if captor:
		entrada = Vector2.ZERO
	var anterior := _rumo
	var posicao_anterior := global_position

	if not entrada.is_zero_approx():
		_rumo = posmod(roundi(entrada.angle() / (PI / 4.0)), 8)
		var fator := 2. if tem_efeito("agilidade") else (.5 if tem_efeito("lentidao") else 1.)
		var passo := entrada.normalized() * velocidade * delta * fator
		_fracao.x = _mover_eixo(Vector2.AXIS_X, passo.x)
		_fracao.y = _mover_eixo(Vector2.AXIS_Y, passo.y)
	else:
		_fracao = Vector2.ZERO

	var deslocamento := global_position - posicao_anterior
	velocity = deslocamento / delta if delta > 0.0 and deslocamento.length() > 0.01 else Vector2.ZERO
	if anterior != _rumo:
		queue_redraw()
		_tempo_repouso = 0.0
	if deslocamento.length() > 0.01:
		_acao = Acao.CORRIDA
		_tempo_repouso = 0.0
		# A fase acompanha o deslocamento real, inclusive ao deslizar por uma parede.
		var distancia_ciclo := VELOCIDADE_BASE * CICLO_CORRIDA
		var fase := _tempo_passo + deslocamento.length() * ritmo / distancia_ciclo
		# Contato no quadro 6 e no quadro 6 da outra metade do ciclo.
		var contato := 6.0 / QUADROS_CORRIDA
		if floori((fase - contato)*2) > floori((_tempo_passo - contato)*2):
			som.emit("corrida")
		_tempo_passo = fmod(fase, 1.0)
		_quadro = _indice(_tempo_passo, 1.0, QUADROS_CORRIDA)
	else:
		_descansar(delta)
	_atualizar_sprite()


func _mover_eixo(eixo: int, distancia: float) -> float:
	if is_zero_approx(distancia):
		return 0.0
	var inicio := global_position[eixo]
	var passo := Vector2.ZERO
	passo[eixo] = distancia + _fracao[eixo]
	# Uma colisão parcial também bloqueia o restante. Nunca repassar ao próximo passo.
	# Consultar antes de mover para que a recuperação de contato do motor
	# não empurre o personagem para outro eixo nem além da distância pedida.
	var contato := move_and_collide(passo, true, 0.01)
	if contato != null:
		var sentido := signf(distancia)
		var livre := clampf(contato.get_travel()[eixo] * sentido, 0.0, absf(distancia))
		global_position[eixo] = inicio + sentido * livre
		return 0.0
	global_position += passo
	# Compensar somente o arredondamento do Vector2 em deslocamentos livres.
	var erro := passo[eixo] - (global_position[eixo] - inicio)
	return erro if absf(erro) < 0.0005 else 0.0

func _indice(tempo: float, duracao: float, quantidade: int) -> int:
	return mini(quantidade - 1, floori(tempo * quantidade / duracao + 0.000001))


func _descansar(delta: float) -> void:
	if _acao == Acao.CORRIDA:
		_acao = Acao.APOIO
		_tempo_apoio = 0.0
		_origem_apoio = _quadro
		# Terminar no sentido da passada. Não puxar o pé de volta nem
		# comprimir uma meia passada inteira no intervalo de parada.
		var metade := QUADROS_CORRIDA >> 1
		var fase_atual := _quadro % metade
		# Quadros 2 a 5 estão no ar. Prosseguir até o contato no 6.
		_destino_apoio = _quadro
		if fase_atual >= 6:
			_destino_apoio += metade - fase_atual
		elif fase_atual >= 2:
			_destino_apoio += 6 - fase_atual
	if _acao == Acao.APOIO:
		_tempo_apoio += delta
		if _tempo_apoio < APOIO:
			var fase := smoothstep(0.0, APOIO, _tempo_apoio)
			_quadro = roundi(lerpf(_origem_apoio, _destino_apoio, fase)) % QUADROS_CORRIDA
			_tempo_passo = float(_quadro) / QUADROS_CORRIDA
			return
	_tempo_passo = 0.0
	_tempo_repouso = fmod(_tempo_repouso + delta, INTERVALO_CHIFRE + DURACAO_CHIFRE)
	var gesto := _tempo_repouso - INTERVALO_CHIFRE
	if gesto >= 0:
		_acao = Acao.CHIFRE
		if gesto >= 0.52 and gesto - delta < 0.52:
			som.emit("chifre")
		_quadro = _indice(gesto, DURACAO_CHIFRE, QUADROS_CHIFRE)
	else:
		_acao = Acao.REPOUSO
		_quadro = _indice(fmod(_tempo_repouso, CICLO_REPOUSO), CICLO_REPOUSO, QUADROS_REPOUSO)


func _atualizar_sprite() -> void:
	var prefixo: String = ["repouso_", "corrida_", "corrida_", "chifre_"][_acao]
	_sprite.animation = prefixo + VISTAS[_rumo]
	_sprite.frame = _quadro
	_sprite.flip_h = _rumo in INVERTIDAS

func _draw() -> void:
	draw_set_transform(Vector2(0, 1-elevacao), 0.0, Vector2(RAIOS_SOMBRA[_rumo] / 11.0, 1.0))
	draw_circle(Vector2.ZERO, 11.0, Color(0.09, 0.055, 0.141, 0.42), true, -1.0, true)


func nome_direcao() -> String:
	return NOMES[_rumo]


func estado() -> String:
	if combate.ativo():
		return combate.rotulo()
	return ["Repouso", "Corrida", "Ajustando apoio", "Chifre"][_acao]


func quadro_atual() -> int:
	return _quadro + 1


func total_quadros() -> int:
	return _sprite.sprite_frames.get_frame_count(_sprite.animation)


func angulo_direcao() -> float:
	return _rumo * PI / 4.0
