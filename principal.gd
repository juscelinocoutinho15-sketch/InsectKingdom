extends Node2D

const Impacto := preload("res://mundo/impacto.gd")
const Enquadramento := preload("res://mundo/enquadramento.gd")
const LIMITES_LAB := Enquadramento.LIMITES_LAB

@onready var camera: Camera2D = $Camera2D

## A cena principal liga os comandos da interface ao personagem e ao cenário.
@onready var besouro: Besouro = $Besouro
@onready var painel = $Painel
var tremor_combate := 0.0


@onready var recortes := $Laboratorio.find_children("*", "Polygon2D", true, false).filter(
	func(parte): return parte.is_in_group("recortes")
)


func _ready() -> void:
	get_viewport().size_changed.connect(_redimensionar_camera)
	_redimensionar_camera()
	var rede := preload("res://mundo/cooperativo.gd").new()
	rede.name = "Cooperativo"
	add_child(rede)
	besouro.combate.batida.connect(_marcar_solo)
	besouro.combate.limpar_solo.connect(_limpar_solo)
	besouro.combate.tremer_camera.connect(_tremer_camera)
	_atualizar_profundidade()
	painel.ritmo_alterado.connect(func(valor: float): besouro.ritmo = valor)
	painel.direcional_movido.connect(func(direcao: Vector2): besouro.direcao_toque = direcao)
	painel.reinicio_solicitado.connect(_reiniciar)
	painel.sair_solicitado.connect(_salvar_e_sair)
	painel.colisoes_alteradas.connect($MostrarColisoes.set_visible)
	painel.atualizar(besouro)


func _salvar_e_sair() -> void:
	if $Bancadas.aberta >= 0:
		$Bancadas._fechar()
	$Bancadas._salvar(false)
	if not $Bancadas.salvo:
		painel.informar_falha_salvamento()
		return
	var rede = get_node_or_null("Cooperativo")
	if rede and rede.canal:
		rede._desligar()
	get_tree().paused = false
	get_tree().quit()


func _marcar_solo(ponto: Vector2, forca: float) -> void:
	var marca := Impacto.new()
	$Marcas.add_child(marca)
	marca.iniciar(ponto, forca, besouro.collision_mask, besouro.get_rid())


func _limpar_solo() -> void:
	for marca in $Marcas.get_children():
		$Marcas.remove_child(marca)
		marca.queue_free()


func _reiniciar() -> void:
	if $Expedicao.visitante or $Expedicao.equipe.get_child_count()>1:
		return
	if $Expedicao.sala>=0 or $Expedicao.marcada:
		$Expedicao.voltar()
	$Treino.limpar()
	besouro.reiniciar()
	camera.position = Vector2(_alvo_camera(),LIMITES_LAB.get_center().y)
	_atualizar_profundidade()


func _alvo_camera() -> float:
	var metade := Enquadramento.ajustar(camera,get_viewport_rect().size,LIMITES_LAB)
	return Enquadramento.centro(besouro.position,metade,LIMITES_LAB).x


func _redimensionar_camera() -> void:
	if not is_node_ready():
		return
	if $Expedicao.sala >= 0:
		$Expedicao._acompanhar(1.0)
	else:
		camera.position = Vector2(_alvo_camera(),LIMITES_LAB.get_center().y)
	camera.force_update_scroll()


func _process(delta: float) -> void:
	var chefe = $Expedicao.hordas.chefe
	var tremor_chefe: float = chefe.tremor if is_instance_valid(chefe) else 0.
	var t := Time.get_ticks_msec()/1000.
	camera.offset = Vector2(sin(t*113),cos(t*91))*(tremor_chefe*28+tremor_combate*7)
	tremor_combate = maxf(0.,tremor_combate-delta*7)
	if $Expedicao.sala>=0:
		painel.atualizar(besouro)
		return
	_atualizar_profundidade()
	$Laboratorio/Mapa/Ambiente.observar(besouro.global_position, delta)
	$Laboratorio/Mapa/Cientista.observar(besouro.global_position, delta)
	camera.position = Vector2(lerpf(camera.position.x, _alvo_camera(), 1.0 - exp(-8.0 * delta)),LIMITES_LAB.get_center().y)
	painel.atualizar(besouro)

func _tremer_camera(forca: float) -> void:
	tremor_combate = maxf(tremor_combate,forca)


func _atualizar_profundidade() -> void:
	var cientista := $Laboratorio/Mapa/Cientista as Node2D
	var veterinaria := $Laboratorio/Mapa/Veterinaria as Node2D
	var coop = $Cooperativo
	if coop.canal:
		for jogador in coop.jogadores.values():
			if jogador != besouro and is_instance_valid(jogador):
				# No laboratório, ordena os avatares cooperativos pelo eixo Y.
				# Isso evita que a ordem de criação da réplica faça um jogador
				# permanecer sempre desenhado por cima do outro.
				jogador.z_index = 1 if jogador.global_position.y >= besouro.global_position.y else -1
	for npc in [cientista, veterinaria]:
		# Mantém as NPCs em +1 ou -1 no mundo, acima das marcas no chão.
		npc.z_index = (1 if besouro.global_position.y < npc.global_position.y else -1) - $Laboratorio/Mapa.z_index
	var pets_visiveis: Array = $Bancadas.seguidores.values()
	for grupo in coop.pets_remotos.values():
		pets_visiveis.append_array(grupo)
	for pet in pets_visiveis:
		var pos: Vector2 = pet.global_position
		var npc := veterinaria if pos.distance_squared_to(veterinaria.global_position) < pos.distance_squared_to(cientista.global_position) else cientista
		var camada: int = npc.z_index + $Laboratorio/Mapa.z_index
		pet.z_index = camada - 1 if pet.global_position.y < npc.global_position.y else maxi(camada,0)
	for recorte in recortes:
		recorte.atualizar_profundidade(besouro.global_position)
