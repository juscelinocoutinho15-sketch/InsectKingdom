extends Node2D
signal som(evento: String)
signal batida(posicao: Vector2, forca: float)
signal limpar_solo
signal alvo_vencido
signal tremer_camera(forca: float)

const Kit := preload("res://personagem/kit_combate.gd")
const Habilidade := preload("res://personagem/habilidade.gd")
const Pose := preload("res://personagem/pose_combate.gd")
const Reacao := preload("res://mundo/reacao_combate.gd")
const EfeitoAcerto := preload("res://mundo/efeito_acerto.gd")
const ConsultaAlvos := preload("res://mundo/consulta_alvos.gd")
const ACERTOS_ULT := 8
const DURACAO_AVISO := .62
const GOLPES := ["golpe", "varrida", "estocada"]
const ACOES := {"esquivar":"esquiva", "golpear":"golpe", "investir":"investida", "defender":"casco", "impacto":"impacto"}
@export var kit: Kit = preload("res://personagem/habilidades/kit_besouro.tres")
var pesquisa := [0,0,0]
var em_expedicao := false
var energia := 0
var proximo_golpe := 0
var golpe_pendente := false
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
var guarda := 100.0
var atraso_guarda := 0.0
var guarda_travada := false
var perfeita_restante := 0.0
var pausa_impacto := 0.0
var pedido_em_pausa := ""
var resultado_defesa := ""
@onready var jogador: CharacterBody2D = get_parent()

func ativo() -> bool:
	return animacao != ""

func bloqueando() -> bool:
	return animacao == "casco" and tempo >= kit.casco.contato_inicio and guarda > 0 and not guarda_travada

func esquivando() -> bool:
	return animacao == "esquiva" and tempo >= kit.esquiva.contato_inicio and tempo < kit.esquiva.contato_fim

func protegido() -> bool:
	return bloqueando() or esquivando()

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
	guarda = kit.casco.guarda_max
	atraso_guarda = 0
	guarda_travada = false
	perfeita_restante = 0
	pausa_impacto = 0
	pedido_em_pausa = ""
	resultado_defesa = ""
	acertados.clear()
	queue_redraw()

func interromper_por_impacto() -> void:
	animacao = ""
	tempo = 0.
	carga = 0.
	soltou = false
	golpe_pendente = false
	acertados.clear()
	queue_redraw()

func rotulo() -> String:
	if animacao == "impacto" and not soltou:
		return "Carga %d%%" % roundi(carga * 100)
	return animacao.capitalize()

## Retorna o dano efetivamente recebido depois da defesa.
func absorver_dano(valor: int, origem: Node2D = null) -> int:
	resultado_defesa = ""
	if esquivando():
		resultado_defesa = "ESQUIVA"
		return 0
	if not bloqueando():
		return maxi(0,valor)
	if perfeita_restante > 0:
		resultado_defesa = "PERFEITO"
		perfeita_restante = 0
		guarda = minf(kit.casco.guarda_max,guarda+12)
		if em_expedicao:
			energia = mini(ACERTOS_ULT,energia+1)
		if is_instance_valid(origem):
			Reacao.aplicar(origem,(origem.global_position-jogador.global_position).normalized(),45,.2)
		return 0
	var custo := kit.casco.custo_guarda * maxf(1.,valor/20.)
	var fracao := minf(1.,guarda/maxf(custo,.01))
	guarda = maxf(0.,guarda-custo)
	atraso_guarda = 1.2
	if guarda <= 0:
		guarda_travada = true
	resultado_defesa = "BLOQUEIO"
	return maxi(0,roundi(valor*(1.-kit.casco.reducao_bloqueio*fracao)))

func feedback(dano: int) -> void:
	som.emit("bloqueio" if dano == 0 or resultado_defesa=="BLOQUEIO" else "acerto")
	aviso = resultado_defesa if resultado_defesa != "" else ("BLOQUEIO" if dano == 0 else "-%d" % dano)
	aviso_tempo = DURACAO_AVISO
	resultado_defesa = ""
	queue_redraw()

func atualizar(dt: float, pedido: String, defesa: bool, carregar: bool) -> bool:
	if jogador.captor and pedido in ["investir","esquivar"]:
		pedido = ""
	var tinha_aviso := aviso_tempo>0
	poeira = maxf(0,poeira-dt)
	aviso_tempo = maxf(0,aviso_tempo-dt)
	espera_esquiva = maxf(0,espera_esquiva-dt)
	recarga = maxf(0,recarga-dt)
	atraso_guarda = maxf(0,atraso_guarda-dt)
	perfeita_restante = maxf(0,perfeita_restante-dt)
	if not bloqueando() and atraso_guarda <= 0:
		guarda = minf(kit.casco.guarda_max,guarda+kit.casco.recuperacao_guarda*dt)
	if not defesa and guarda >= 25:
		guarda_travada = false
	if ativo() or tinha_aviso:
		queue_redraw()
	if pausa_impacto>0:
		if pedido in ["golpear","esquivar","defender"]:
			pedido_em_pausa = pedido
		pausa_impacto = maxf(0,pausa_impacto-dt)
		jogador.velocity = Vector2.ZERO
		return true
	if pedido.is_empty() and not pedido_em_pausa.is_empty():
		pedido = pedido_em_pausa
	pedido_em_pausa = ""
	if jogador.captor and pedido in ["investir","esquivar"]:
		pedido = ""
	var atual: Habilidade = kit.obter(animacao)
	# Esquiva e defesa podem interromper a recuperação de um ataque.
	if atual and animacao in ["golpe","varrida","estocada","investida"]:
		var pode_cancelar := (pedido=="esquivar" and espera_esquiva<=0) or (pedido=="defender" and guarda>0 and not guarda_travada)
		if pode_cancelar and tempo >= atual.cancelar_desde:
			animacao = ""
			golpe_pendente = false
		elif animacao in GOLPES and pedido=="golpear" and tempo>=atual.duracao-.15:
			golpe_pendente = true
	if not ativo():
		if golpe_pendente and pedido.is_empty() and not defesa:
			pedido = "golpear"
		golpe_pendente = false
		if pedido.is_empty() and defesa and not guarda_travada:
			pedido = "defender"
		if not ACOES.has(pedido) or (pedido=="investir" and recarga>0):
			return false
		if pedido=="impacto" and em_expedicao and energia<ACERTOS_ULT:
			return false
		if pedido=="esquivar" and espera_esquiva>0:
			return false
		if pedido=="defender" and (guarda<=0 or guarda_travada):
			return false
		animacao = ACOES[pedido]
		if pedido=="golpear":
			animacao = GOLPES[proximo_golpe]
			proximo_golpe = (proximo_golpe+1)%GOLPES.size()
		atual = kit.obter(animacao)
		direcao = Vector2.from_angle(jogador.angulo_direcao())
		tempo = 0
		carga = 0
		soltou = false
		acertados.clear()
		if animacao=="impacto":
			som.emit("carga")
		elif animacao=="esquiva":
			espera_esquiva = atual.recarga
			som.emit("esquiva")
		elif animacao=="investida":
			recarga = maxf(.1,atual.recarga-.15*pesquisa[1])
	atual = kit.obter(animacao)
	jogador.velocity = Vector2.ZERO
	var antes := tempo
	tempo += dt*(1.5 if animacao in GOLPES and jogador.tem_efeito("po") else 1.)
	match animacao:
		"esquiva":
			_mover(atual,antes,tempo,dt)
		"casco":
			tempo = minf(tempo,atual.duracao) if defesa and not guarda_travada else maxf(0,antes-dt*1.6)
			if antes<atual.contato_inicio and tempo>=atual.contato_inicio:
				perfeita_restante = maxf(0.,atual.janela_perfeita-(tempo-atual.contato_inicio))
				som.emit("fechar")
			elif antes>=atual.contato_inicio and tempo<atual.contato_inicio:
				perfeita_restante = 0
				som.emit("abrir")
			if bloqueando():
				guarda = maxf(0,guarda-atual.custo_guarda*dt)
				atraso_guarda = .8
				if guarda<=0:
					guarda_travada = true
					perfeita_restante = 0
			if tempo<=0:
				animacao = ""
		"golpe","varrida","estocada":
			if antes<.09 and tempo>=.09:
				som.emit(animacao)
			if atual.deslocamento>0 and not jogador.captor:
				_mover(atual,antes,tempo,dt)
			if tempo>=atual.contato_inicio and antes<atual.contato_fim:
				_atingir(atual,atual.alcance,atual.dano,atual.meia_abertura)
		"investida":
			if antes<atual.movimento_inicio and tempo>=atual.movimento_inicio:
				som.emit("investida")
			var trecho := minf(tempo,atual.movimento_fim)-maxf(antes,atual.movimento_inicio)
			if trecho>0 and not jogador.captor:
				var distancia := atual.deslocamento*trecho/(atual.movimento_fim-atual.movimento_inicio)
				var passos := maxi(1,ceili(distancia/12))
				var inicio := global_position
				for i in passos:
					var colisao := jogador.move_and_collide(direcao*distancia/passos,false,.01)
					_atingir(atual,atual.alcance,atual.dano,atual.meia_abertura)
					if colisao:
						tempo = maxf(tempo,atual.movimento_fim)
						break
				jogador.velocity = (global_position-inicio)/dt
		"impacto":
			if not soltou:
				if antes<atual.carga_max and tempo>=atual.carga_max and carregar:
					som.emit("pronto")
				carga = minf(1.,tempo/atual.carga_max)
				if carregar:
					quadro = Pose.quadro(animacao,tempo,atual.duracao,carga,false,atual.contato_inicio)
					return true
				soltou = true
				som.emit("soltar")
				tempo = 0
				antes = 0
			if antes<atual.contato_inicio and tempo>=atual.contato_inicio:
				energia = 0
				if jogador.feira.efeitos and jogador.feira.efeitos.ultimates>0:
					jogador.feira.efeitos.ultimates -= 1
					if jogador.feira.efeitos.ultimates>0:
						energia = ACERTOS_ULT
				som.emit("impacto")
				centro = global_position
				raio = lerpf(atual.alcance,atual.alcance_max,carga)
				poeira = .85
				batida.emit(centro,carga)
				_atingir(atual,raio,roundi(lerpf(atual.dano,atual.dano_max,carga)),180.)
	if animacao!="" and animacao!="casco" and tempo>=atual.duracao+(atual.recuperacao_erro if acertados.is_empty() else 0.):
		animacao = ""
	if animacao!="":
		quadro = Pose.quadro(animacao,tempo,atual.duracao,carga,soltou,atual.contato_inicio)
	return ativo()

func _mover(h: Habilidade, antes: float, depois: float, dt: float) -> void:
	if jogador.captor:
		return
	var fase := smoothstep(h.movimento_inicio,h.movimento_fim,depois)-smoothstep(h.movimento_inicio,h.movimento_fim,antes)
	if fase<=0:
		return
	var inicio := global_position
	# A estocada verifica o contato ao longo do avanço.
	if animacao=="estocada":
		_atingir(h,h.alcance,h.dano,h.meia_abertura)
	jogador.move_and_collide(direcao*h.deslocamento*fase,false,.01)
	jogador.velocity = (global_position-inicio)/dt

func _atingir(h: Habilidade, alcance: float, dano: int, abertura: float) -> void:
	for alvo in ConsultaAlvos.listar(get_tree()):
		if not is_instance_valid(alvo) or not alvo.is_in_group("alvos"):
			continue
		if alvo==jogador or acertados.has(alvo) or not alvo.has_method("receber_dano"):
			continue
		var ponto: Vector2 = Reacao.ponto_na_forma(alvo,global_position)
		if global_position.distance_to(ponto)>alcance:
			continue
		var vetor: Vector2 = alvo.global_position-global_position
		var raio_alvo: float = alvo.global_position.distance_to(ponto)
		var margem := asin(clampf(raio_alvo/maxf(vetor.length(),.001),0.,1.))
		if alvo!=jogador.captor and abertura<180 and absf(direcao.angle_to(vetor))>deg_to_rad(abertura)+margem:
			continue
		if global_position.distance_squared_to(ponto)>.01:
			var linha := PhysicsRayQueryParameters2D.create(global_position,ponto,jogador.collision_mask,[jogador.get_rid()])
			if not get_world_2d().direct_space_state.intersect_ray(linha).is_empty():
				continue
		acertados[alvo] = true
		var bonus: int = 4*pesquisa[0] if animacao in GOLPES else (10*pesquisa[2] if animacao=="impacto" else 0)
		var fator := (2. if jogador.tem_efeito("forca") else 1.)*(1.3 if jogador.tem_efeito("furioso") else 1.)
		var vida_anterior: int = alvo.get("vida") if "vida" in alvo else 0
		var venceu = alvo.receber_dano(roundi((dano+bonus)*fator))
		var recebido: int = vida_anterior-int(alvo.get("vida")) if "vida" in alvo else 0
		if recebido>0:
			if em_expedicao and animacao!="impacto":
				energia = mini(energia+1,ACERTOS_ULT)
			Reacao.aplicar(alvo,vetor.normalized(),h.empurrao,h.atordoamento)
			var efeito := EfeitoAcerto.new()
			jogador.get_parent().add_child(efeito)
			efeito.iniciar(alvo.global_position,recebido)
			pausa_impacto = .05
			tremer_camera.emit(.8 if animacao=="impacto" else .45)
			if animacao!="impacto":
				som.emit("acerto")
		if venceu==true:
			alvo_vencido.emit()

func _draw() -> void:
	var ouro := Color("ffcd66")
	var h: Habilidade = kit.obter(animacao)
	if h and animacao in GOLPES and tempo>=h.contato_inicio-.04 and tempo<=h.contato_fim+.03:
		var f := clampf((tempo-h.contato_inicio+.04)/(h.contato_fim-h.contato_inicio+.07),0.,1.)
		if animacao=="estocada":
			for lado in [-1,1]:
				var ponta: Vector2 = Vector2(0,-40)+direcao*(70+f*71)+direcao.orthogonal()*lado*15
				draw_line(ponta-direcao*36,ponta,Color(ouro,1-f),4,true)
		else:
			var arco := 2.9 if animacao=="varrida" else 2.2
			var a := direcao.angle()+(f-.5)*(arco-.63)-.315
			for i in 6:
				draw_arc(Vector2(0,-40),lerpf(75,h.alcance,f)-i*2,a-i*.15,a+.63,24,Color(ouro,(1-f)*(1-i/6.)),4,true)
	if animacao=="investida" and tempo>.09 and tempo<.39:
		for i in 7:
			var inicio := Vector2(0,-46)+direcao.orthogonal()*(i-3)*11
			draw_line(inicio-direcao*24,inicio-direcao*(65+32*sin(tempo*51+i)),Color(ouro,.65),3,true)
	if esquivando():
		for i in 5:
			var linha := Vector2(0,-42)+direcao.orthogonal()*(i-2)*12
			draw_line(linha-direcao*23,linha-direcao*(67+13*sin(i*2+tempo*36)),Color("99eeffbb"),3,true)
	if aviso_tempo>0:
		var f := clampf(1.-aviso_tempo/DURACAO_AVISO,0.,1.)
		var alpha := 1.-smoothstep(.35,1.,f)
		var eh_numero := aviso.begins_with("-")
		var texto := aviso.substr(1) if eh_numero else aviso
		var tamanho := 26 if eh_numero else 22
		var contorno := 4 if eh_numero else 3
		var pos := Vector2(-92,-150-30*f)
		var cor := Color("8cf4e5") if aviso in ["BLOQUEIO","ESQUIVA","PERFEITO"] else Color("ff817b")
		cor.a = alpha
		var cor_contorno := Color("241229e8")
		cor_contorno.a *= alpha
		draw_string_outline(ThemeDB.fallback_font,pos,texto,HORIZONTAL_ALIGNMENT_CENTER,184,tamanho,contorno,cor_contorno)
		draw_string(ThemeDB.fallback_font,pos,texto,HORIZONTAL_ALIGNMENT_CENTER,184,tamanho,cor)
