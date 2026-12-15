class_name Besouro
extends CharacterBody2D

## Velocidade em pixels por segundo. O valor padrão do HTML é 210.
@export_range(0.0, 1000.0, 1.0, "or_greater", "suffix:px/s") var velocidade := 210.0

# A barra de ritmo altera apenas a cadência das patas.
var ritmo := 1.0
var direcao_toque := Vector2.ZERO

enum Acao { REPOUSO, CAMINHADA, APOIO, CHIFRE }
enum Rumo { LESTE, SUDESTE, SUL, SUDOESTE, OESTE, NOROESTE, NORTE, NORDESTE }

# A tela tem Y positivo para baixo. Os rumos avançam no sentido horário.
const NOMES := ["Leste", "Sudeste", "Sul", "Sudoeste", "Oeste", "Noroeste", "Norte", "Nordeste"]
const VISTAS := ["lateral", "diagonal", "frente", "diagonal", "lateral", "costas", "costas", "costas"]
const INVERTIDAS := [Rumo.SUDOESTE, Rumo.OESTE, Rumo.NORDESTE]
const RAIOS_SOMBRA := [32.31, 34.63, 38.46, 34.63, 32.31, 34.89, 35.65, 34.89]

const INTERVALO_CHIFRE := 6.0
const PASSO := 0.125  # Oito quadros por segundo, dois passos por ciclo.
var _consulta := PhysicsShapeQueryParameters2D.new()
var _acao := Acao.REPOUSO
var _rumo: int = Rumo.SUDESTE
var _quadro := 0
var _fracao := Vector2.ZERO
var _tempo_passo := 0.0
var _tempo_repouso := 0.0
var _tempo_apoio := 0.0



@onready var _origem := position
@onready var _sprite: AnimatedSprite2D = $Animacao


func _ready() -> void:
	_consulta.shape = $Colisao.shape
	_consulta.collision_mask = collision_mask
	_consulta.exclude = [get_rid()]
	_consulta.margin = -0.0001  # Tolerância para encostar sem sobrepor.
	reiniciar()


func reiniciar() -> void:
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
	queue_redraw()


func _physics_process(delta: float) -> void:
	var teclado := Input.get_vector("esquerda", "direita", "cima", "baixo")
	avancar(teclado + direcao_toque, delta)


func avancar(entrada: Vector2, delta: float) -> void:
	var anterior := _rumo
	var posicao_anterior := global_position
	var passo := Vector2.ZERO
	if not entrada.is_zero_approx():
		_rumo = posmod(roundi(entrada.angle() / (PI / 4.0)), 8)
		passo = entrada.normalized() * velocidade * delta + _fracao
		# Testar X e Y separadamente permite deslizar junto a um obstáculo.
		_tentar_mover(Vector2(passo.x, 0.0))
		_tentar_mover(Vector2(0.0, passo.y))

	var deslocamento := global_position - posicao_anterior
	# Guardar a fração de pixel perdida pelo Vector2 evita desvio em diagonais
	# longas. Em cada eixo bloqueado, descarte o passo em vez de acumulá-lo.
	_fracao.x = passo.x - deslocamento.x if deslocamento.x != 0.0 else 0.0
	_fracao.y = passo.y - deslocamento.y if deslocamento.y != 0.0 else 0.0
	velocity = deslocamento / delta if delta > 0.0 else Vector2.ZERO
	if anterior != _rumo:
		queue_redraw()
		_tempo_repouso = 0.0
	if deslocamento.length() > 0.01:
		_acao = Acao.CAMINHADA
		_tempo_repouso = 0.0
		_tempo_passo = fmod(_tempo_passo + delta * ritmo, PASSO * 8)
		_quadro = floori(_tempo_passo / PASSO)
	else:
		_descansar(delta)
	_atualizar_sprite()

func _tentar_mover(passo: Vector2) -> void:
	if passo.is_zero_approx():
		return
	# O HTML verifica a posição de chegada e permite encostar sem penetrar.
	_consulta.transform = $Colisao.global_transform.translated(passo)
	if get_world_2d().direct_space_state.intersect_shape(_consulta, 1).is_empty():
		global_position += passo


func _descansar(delta: float) -> void:
	if _acao == Acao.CAMINHADA:
		_acao = Acao.APOIO
		_tempo_apoio = 0.1
	_tempo_passo = 0.0
	if _acao == Acao.APOIO:
		_tempo_apoio -= delta
		if _tempo_apoio > 0:
			if _quadro % 4 != 0 and _tempo_apoio > 0.045:
				_quadro = 3 if _quadro < 4 else 7
			else:
				_quadro = 0
			return
	_tempo_repouso = fmod(_tempo_repouso + delta, INTERVALO_CHIFRE + 1.4)
	var gesto := _tempo_repouso - INTERVALO_CHIFRE
	if gesto >= 0:
		_acao = Acao.CHIFRE
		_quadro = int(gesto >= 0.06) + int(gesto >= 0.17) + int(gesto >= 0.30)
		_quadro += int(gesto >= 1.06) + int(gesto >= 1.18) + int(gesto >= 1.30)
	else:
		_acao = Acao.REPOUSO
		var fase := fmod(_tempo_repouso, 2.0)
		_quadro = int(fase > 1.36 and fase < 1.68)


func _atualizar_sprite() -> void:
	var prefixo: String = ["repouso_", "caminhada_", "caminhada_", "chifre_"][_acao]
	_sprite.animation = prefixo + VISTAS[_rumo]
	_sprite.frame = _quadro
	var passo := _acao in [Acao.CAMINHADA, Acao.APOIO]
	var meio := (passo and _quadro % 2 == 1) or (_acao == Acao.CHIFRE and _quadro in [1, 2, 4, 5])
	_sprite.flip_h = _rumo in INVERTIDAS
	if _rumo == Rumo.SUL and ((passo and _quadro in [5, 7]) or (_acao == Acao.CHIFRE and _quadro in [1, 5])):
		_sprite.flip_h = true
	# Ajuste uniforme pela altura desenhada, com origem na sola.
	_sprite.scale = Vector2.ONE * (0.434 if meio else 0.46)
	_sprite.offset.y = -134
	if meio:
		_sprite.offset.y = -136 if _rumo == Rumo.SUL else -138
	_sprite.position = Vector2.ZERO
	_sprite.rotation = 0.0
	if _acao == Acao.CAMINHADA:
		var fase := TAU * _tempo_passo / (8 * PASSO)
		_sprite.position.y = -2.1 * pow(sin(fase), 2)
		_sprite.position.x = 0.85 * sin(fase)
	elif _acao == Acao.REPOUSO:
		_sprite.rotation = 0.009 * sin(PI * _tempo_repouso)
	elif _acao == Acao.CHIFRE and _quadro == 3:
		var t := (_tempo_repouso - INTERVALO_CHIFRE - 0.30) / 0.76
		_sprite.rotation = 0.016 * sin(PI * t) * sin(TAU * 2 * t)

func _draw() -> void:
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(RAIOS_SOMBRA[_rumo] / 11.0, 1.0))
	draw_circle(Vector2.ZERO, 11.0, Color(0.09, 0.055, 0.141, 0.42), true, -1.0, true)


func nome_direcao() -> String:
	return NOMES[_rumo]


func estado() -> String:
	return ["Repouso", "Caminhada", "Ajustando apoio", "Chifre"][_acao]


func quadro_atual() -> int:
	return _quadro + 1


func total_quadros() -> int:
	return _sprite.sprite_frames.get_frame_count(_sprite.animation)


func angulo_direcao() -> float:
	return _rumo * PI / 4.0



