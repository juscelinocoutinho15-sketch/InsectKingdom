extends Node2D
signal som(evento: String)
signal batida(posicao: Vector2, forca: float)
signal limpar_solo
signal alvo_vencido
var pesquisa := [0,0,0]

## Controla a duração e os contatos independentemente da taxa de desenho.
const CARGA_MAX := 1.2
const ACERTOS_ULT := 8
var em_expedicao := false
var energia := 0
const DURACAO := 0.5
const GOLPES := ["golpe", "varrida", "estocada"]
const AVANCO_ESTOCADA := 72.0
var proximo_golpe := 0
var golpe_pendente := false
const ACOES := {"esquivar":"esquiva", "golpear":"golpe", "investir":"investida", "defender":"casco", "impacto":"impacto"}
var animacao := ""
var quadro := 0
var tempo := 0.0
var carga := 0.0
var soltou := false
var acertados := {}
var direcao := Vector2.RIGHT
var espera_esquiva := 0.0
var recarga := 0.0
var poeira := 0.0
var centro := Vector2.ZERO
var raio := 0.0
var aviso := ""
var aviso_tempo := 0.0
@onready var jogador: CharacterBody2D = get_parent()


func ativo() -> bool:
	return animacao != ""


func protegido() -> bool:
	return (animacao == "casco" and quadro >= 8) or esquivando()


func esquivando() -> bool:
	return animacao == "esquiva" and tempo >= 0.04 and tempo < 0.27


func limpar() -> void:
	limpar_solo.emit()
	som.emit("cancelar")
	proximo_golpe = 0
	golpe_pendente = false
	animacao = ""
	tempo = 0
	quadro = 0
	carga = 0
	espera_esquiva = 0
	recarga = 0
	poeira = 0
	aviso_tempo = 0
	soltou = false
	acertados.clear()
	queue_redraw()


func rotulo() -> String:
	if animacao == "impacto" and not soltou:
		return "Carga %d%%" % roundi(carga * 100)
	return animacao.capitalize()


func feedback(dano: int) -> void:
	som.emit("bloqueio" if dano == 0 else "acerto")
	aviso = "BLOQUEIO" if dano == 0 else "-%d" % dano
	if esquivando() and dano == 0:
		aviso = "ESQUIVA"
	aviso_tempo = 0.65


func atualizar(dt: float, pedido: String, defesa: bool, carregar: bool) -> bool:
	if jogador.captor and pedido in ["investir","esquivar"]:
		pedido = ""
	var redesenhar := ativo() or aviso_tempo > 0
	poeira = maxf(0, poeira - dt)
	aviso_tempo = maxf(0, aviso_tempo - dt)
	espera_esquiva = maxf(0, espera_esquiva - dt)
	recarga = maxf(0, recarga - dt)
	if redesenhar:
		queue_redraw()
	# Aceita um toque antecipado durante os últimos 150 ms de recuperação.
	if animacao in GOLPES and pedido == "golpear" and tempo >= DURACAO - 0.15:
		golpe_pendente = true
	if not ativo():
		if golpe_pendente and pedido.is_empty() and not defesa:
			pedido = "golpear"
		golpe_pendente = false
		if pedido.is_empty() and defesa:
			pedido = "defender"
		if not ACOES.has(pedido) or (pedido == "investir" and recarga > 0):
			return false
		if pedido == "impacto" and em_expedicao and energia < ACERTOS_ULT:
			return false
		if pedido == "esquivar":
			if espera_esquiva > 0:
				return false
			espera_esquiva = 0.8
		animacao = ACOES[pedido]
		if pedido == "golpear":
			animacao = GOLPES[proximo_golpe]
			proximo_golpe = (proximo_golpe + 1) % GOLPES.size()
		direcao = Vector2.from_angle(jogador.angulo_direcao())
		tempo = 0
		carga = 0
		soltou = false
		acertados.clear()
		if animacao == "impacto":
			som.emit("carga")
		elif animacao == "esquiva":
			som.emit("esquiva")
		if animacao == "investida":
			recarga = 1.25 - 0.15 * pesquisa[1]
	jogador.velocity = Vector2.ZERO
	queue_redraw()
	var antes := tempo
	tempo += dt*(1.5 if animacao in GOLPES and jogador.tem_efeito("po") else 1.)
	match animacao:
		"esquiva":
			quadro = mini(15, floori(tempo * 16 / 0.36))
			var fase_a := smoothstep(0.0, 0.29, antes)
			var fase_b := smoothstep(0.0, 0.29, tempo)
			if fase_b > fase_a and not jogador.captor:
				var partida := global_position
				jogador.move_and_collide(direcao * 145 * (fase_b - fase_a), false, 0.01)
				jogador.velocity = (global_position - partida) / dt
			if tempo >= 0.36:
				animacao = ""
		"casco":
			tempo = minf(tempo, 0.24) if defesa else maxf(0, antes - dt * 1.6)
			if antes < 0.12 and tempo >= 0.12:
				som.emit("fechar")
			elif antes >= 0.12 and tempo < 0.12:
				som.emit("abrir")
			quadro = roundi(15 * tempo / 0.24)
			if not defesa and tempo <= 0:
				animacao = ""
		"golpe", "varrida", "estocada":
			if antes < 0.09 and tempo >= 0.09:
				som.emit(animacao)
			quadro = mini(15, floori(tempo * 16 / DURACAO))
			if animacao == "estocada" and not jogador.captor:
				var fase := smoothstep(0.14, 0.28, tempo) - smoothstep(0.14, 0.28, antes)
				if fase > 0.0:
					# Verificar também alvos próximos antes de avançar sobre eles.
					_atingir(141, 20, 0.78)
					var inicio := global_position
					jogador.move_and_collide(direcao * AVANCO_ESTOCADA * fase, false, 0.01)
					jogador.velocity = (global_position - inicio) / dt
			if tempo >= 0.14 and antes < 0.29:
				match animacao:
					"varrida": _atingir(106, 20, 0.12)
					"estocada": _atingir(141, 20, 0.78)
					_: _atingir(117, 20, 0.45)
		"investida":
			if antes < 0.09 and tempo >= 0.09:
				som.emit("investida")
			quadro = mini(15, floori(tempo * 16 / DURACAO))
			var trecho := minf(tempo, 0.38) - maxf(antes, 0.09)
			if trecho > 0 and not jogador.captor:
				# Subpassos mantêm os alvos no caminho mesmo em atualizações longas.
				var passos := ceili(trecho * 900 / 12)
				var inicio := global_position
				for i in passos:
					var colisao := jogador.move_and_collide(direcao * 900 * trecho / passos, false, 0.01)
					_atingir(78, 35, 0.0)
					if colisao:
						tempo = 0.38
						break
				jogador.velocity = (global_position - inicio) / dt
		"impacto":
			if not soltou:
				if antes < CARGA_MAX and tempo >= CARGA_MAX and carregar:
					som.emit("pronto")
				carga = minf(1.0, tempo / CARGA_MAX)
				quadro = floori(carga * 7)
				if carregar:
					return true
				soltou = true
				som.emit("soltar")
				tempo = 0
				antes = 0
			# A soltura parte da pose atual, mesmo num toque rápido.
			const CONTATO := 0.17
			if tempo < CONTATO:
				quadro = floori(lerpf(floorf(carga * 7), 10.0, tempo / CONTATO))
			else:
				quadro = mini(15, 10 + floori((tempo - CONTATO) * 6 / (DURACAO - CONTATO)))
			if antes < CONTATO and tempo >= CONTATO:
				energia = 0
				if jogador.feira.efeitos and jogador.feira.efeitos.ultimates>0:
					jogador.feira.efeitos.ultimates -= 1
					if jogador.feira.efeitos.ultimates>0:
						energia = ACERTOS_ULT
				som.emit("impacto")
				centro = global_position
				raio = 100 + carga * 125
				poeira = 0.85
				batida.emit(centro, carga)
				_atingir(raio, roundi(20 + carga * 60), -1.0)
	if animacao != "casco" and tempo >= DURACAO:
		animacao = ""
	return ativo()


func _atingir(alcance: float, dano: int, limite: float) -> void:
	for alvo in get_tree().get_nodes_in_group("alvos"):
		if alvo == jogador or alvo in acertados or not alvo.has_method("receber_dano"):
			continue
		var vetor: Vector2 = alvo.global_position - global_position
		if vetor.length() > alcance or (alvo!=jogador.captor and vetor.normalized().dot(direcao) < limite):
			continue
		var raio_teste := PhysicsRayQueryParameters2D.create(global_position, alvo.global_position, jogador.collision_mask, [jogador.get_rid()])
		if not get_world_2d().direct_space_state.intersect_ray(raio_teste).is_empty():
			continue
		if acertados.is_empty() and animacao != "impacto":
			som.emit("acerto")
		acertados[alvo] = true
		var bonus := 0
		if animacao in GOLPES:
			bonus = 4 * pesquisa[0]
		elif animacao == "impacto":
			bonus = 10 * pesquisa[2]

		var vida_anterior: int = alvo.vida if em_expedicao and "vida" in alvo else 0
		var fator := (2. if jogador.tem_efeito("forca") else 1.)*(1.3 if jogador.tem_efeito("furioso") else 1.)
		var venceu = alvo.receber_dano(roundi((dano + bonus)*fator))
		if vida_anterior > 0 and alvo.vida < vida_anterior and animacao != "impacto":
			energia = mini(energia + 1, ACERTOS_ULT)
		if venceu == true:
			alvo_vencido.emit()


func _draw() -> void:
	var ouro := Color("ffcd66")
	if animacao in GOLPES and tempo >= 0.1 and tempo <= 0.32:
		var f := (tempo - 0.1) / 0.22
		if animacao == "estocada":
			for lado in [-1, 1]:
				var ponta: Vector2 = Vector2(0,-40) + direcao * (70 + f*71) + direcao.orthogonal()*lado*15
				draw_line(ponta-direcao*36, ponta, Color(ouro,1-f), 4, true)
		else:
			var arco := 2.9 if animacao == "varrida" else 2.2
			var a := direcao.angle() + (f - 0.5) * (arco - 0.63) - 0.315
			var alcance := 106 if animacao == "varrida" else 117
			for i in 6:
				draw_arc(Vector2(0,-40), lerpf(75, alcance, f) - i * 2, a - i * 0.15, a + 0.63, 24, Color(ouro, (1-f)*(1-i/6.0)), 4, true)
	if animacao == "investida" and tempo > 0.09 and tempo < 0.39:
		for i in 7:
			var inicio := Vector2(0,-46) + direcao.orthogonal() * (i-3)*11
			draw_line(inicio - direcao*24, inicio-direcao*(65+32*sin(tempo*51+i)), Color(ouro,0.65), 3,true)
	if esquivando():
		for i in 5:
			var linha := Vector2(0, -42) + direcao.orthogonal() * (i-2)*12
			draw_line(linha-direcao*23, linha-direcao*(67+13*sin(i*2+tempo*36)), Color("99eeffbb"), 3, true)
	if aviso_tempo > 0:
		draw_string(ThemeDB.fallback_font, Vector2(-90,-145+aviso_tempo*30), aviso, HORIZONTAL_ALIGNMENT_CENTER,180,21,Color.CYAN if aviso in ["BLOQUEIO", "ESQUIVA"] else Color.SALMON)
