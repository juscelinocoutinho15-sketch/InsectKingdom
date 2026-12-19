extends RefCounted

# Somente o servidor executa física e dano. As cópias usam os mesmos desenhos locais.
const TIPOS := [preload("res://mundo/tatuzinho.gd"),preload("res://mundo/larva.gd"),
	preload("res://mundo/minhoca.gd"),preload("res://mundo/goliat.gd"),preload("res://mundo/gosma.gd"),
	preload("res://mundo/fissura.gd"),preload("res://mundo/gota_seiva.gd")]
const CAMPOS := [
	["estado","vida","t","altura","rumo","giro"],
	["estado","vida","t","altura","rumo"],
	["estado","vida","t","pose","rastro","instantes","tempo_rastro","terra_base","terra_opacidade"],
	["estado","vida","t","altura","rumo","alcance","foco","destino","raio","esquerda","segunda","pose_rede"],
	["boca","destino","duracao","pico","t","atingiu"],
	["comprimento","frente","idade","rotation","pontos"],
	["altura","tempo","saltos","impacto","piso","marca","subida"]
]
const EfeitoAcerto := preload("res://mundo/efeito_acerto.gd")
var copias := {}
var reserva := {}
const LIMITE_RESERVA := 8

func limpar() -> void:
	for m in copias.values():
		_recolher(m)
	copias.clear()

func liberar_reserva() -> void:
	for grupo in reserva.values():
		for m in grupo:
			if is_instance_valid(m):
				m.free()
	reserva.clear()

func _recolher(m) -> void:
	if not is_instance_valid(m) or m.is_queued_for_deletion():
		return
	var tipo := TIPOS.find(m.get_script())
	if tipo<0 or tipo>=3:
		if tipo!=3:
			m.queue_free()
		return
	var grupo: Array = reserva.get(tipo,[])
	if grupo.size()>=LIMITE_RESERVA:
		m.queue_free()
		return
	if m.get_parent():
		m.get_parent().remove_child(m)
	grupo.append(m)
	reserva[tipo] = grupo

func _obter(tipo: int):
	var grupo: Array = reserva.get(tipo,[])
	if not grupo.is_empty():
		var m = grupo.pop_back()
		m.estado = -1
		return m
	return TIPOS[tipo].new()

func capturar(exp,jogadores: Dictionary) -> Array:
	var dados := []
	for grupo in [exp.hordas,exp.projeteis,exp.gotas_seiva]:
		for m in grupo.get_children():
			var tipo := TIPOS.find(m.get_script())
			if tipo<0 or m.is_queued_for_deletion():
				continue
			var info := [m.get_instance_id(),tipo,m.position,m.z_index,m.modulate,m.visible]
			var valores := []
			for campo in CAMPOS[tipo]:
				valores.append(m.get(campo))
			info.append(valores)
			if tipo<4:
				info.append([m.sprite.frame,m.sprite.flip_h,m.sprite.visible,m.sprite.modulate,m.sprite.self_modulate])
			match tipo:
				1: info.append(m.sprite.texture==m.PASSOS)
				2: info.append(jogadores.find_key(m.presa) if m.presa else 0)
				3: info.append([m.furioso,m.silhueta.visible,m.silhueta.region_rect,m.silhueta.modulate,exp.som.musica.stream==exp.som.GOLIAT])
			dados.append(info)
	return dados

func aplicar(exp,jogadores: Dictionary,dados: Array,posicoes := {}) -> void:
	var anteriores := copias.duplicate()
	for info in dados:
		var id: int = info[0]
		var tipo: int = info[1]
		anteriores.erase(id)
		var m = copias.get(id)
		var ja_existia := is_instance_valid(m)
		if not is_instance_valid(m):
			if tipo==3:
				m = exp.hordas.chefe
			else:
				m = _obter(tipo) if tipo<3 else TIPOS[tipo].new()
				m.position = info[2]
				if tipo<3:
					m.jogador = exp.b
					m.terreno = exp.terreno
					exp.hordas.add_child(m)
				elif tipo==6:
					m.dono = exp.b
					m.terreno = exp.terreno
					exp.gotas_seiva.add_child(m)
				else:
					if tipo==4:
						m.jogador = exp.b
						m.destino = info[6][1]
					exp.projeteis.add_child(m)
				m.set_physics_process(false)
			copias[id] = m
		m.position = posicoes.get(id,info[2])
		m.z_index = info[3]
		m.z_as_relative = false
		m.modulate = info[4]
		m.visible = info[5]
		var anterior: int = m.estado if tipo<4 else -1
		var vida_anterior: int = m.vida if tipo<4 else -1
		for i in CAMPOS[tipo].size():
			m.set(CAMPOS[tipo][i],info[6][i])
		if tipo<4:
			if ja_existia and anterior>=0 and m.vida<vida_anterior:
				var efeito := EfeitoAcerto.new()
				exp.jogo.add_child(efeito)
				efeito.iniciar(m.global_position,vida_anterior-m.vida)
			m.sprite.flip_h = info[7][1]
			m.sprite.visible = info[7][2]
			m.sprite.modulate = info[7][3]
			m.sprite.self_modulate = info[7][4]
		match tipo:
			0: m._pose(info[7][0])
			1:
				m._pose(info[7][0],m.PASSOS if info[8] else m.ACOES)
				if m.estado==m.MORTA:
					if anterior!=m.MORTA:
						m.explosao.iniciar(true)
					m.explosao.animar(m.t)
			2:
				m.solo.position = -m.position
				m.solo.queue_redraw()
				if m.estado in [m.ESCAVAR,m.AVISO]:
					m._atualizar_tunel()
				else:
					m.escavacao.stop()
				if m.estado==m.PRENDER and jogadores.has(info[8]):
					m.presa = jogadores[info[8]]
					m._envolver()
				else:
					if m.presa:
						m._soltar()
					if m.pose<0:
						m._terra(info[7][0])
					else:
						m._pose(m.pose)
			3:
				if info[8][0] and not m.furioso:
					m.furioso = true
					m.sprite.material = ShaderMaterial.new()
					m.sprite.material.shader = preload("res://mundo/furia.gdshader")
				m._pose(m.pose_rede)
				m.silhueta.visible = info[8][1]
				m.silhueta.region_rect = info[8][2]
				m.silhueta.modulate = info[8][3]
				m.sombra.queue_redraw()
				if info[8][4] and exp.som.musica.stream!=exp.som.GOLIAT:
					exp.som.trocar_trilha(exp.som.GOLIAT)
				elif m.vida<=0:
					exp.som.trocar_trilha(exp.som.TERRARIO)
			4:
				if m.atingiu:
					if not m.impacto.is_inside_tree():
						m.add_child(m.impacto)
						m.impacto.position = m.destino
						m.impacto.iniciar(false)
					m.sombra.hide()
					m.sprite.hide()
					m.impacto.animar(m.t)
				else:
					m._voar(m.t/m.duracao)
		m.queue_redraw()
	for id in anteriores:
		_recolher(anteriores[id])
		copias.erase(id)

func mover_copias(posicoes: Dictionary) -> void:
	for id in posicoes:
		var m = copias.get(id)
		if not is_instance_valid(m):
			continue
		m.position = posicoes[id]
		if m.has_method("_atualizar_tunel"):
			m.solo.position = -m.position
			m.solo.queue_redraw()
