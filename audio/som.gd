extends Node
## Um canal contínuo para a música, um para a carga e vozes curtas sobrepostas.
const TRILHA := preload("res://audio/luz_de_ambar.wav")
const TERRARIO := preload("res://audio/pulso_da_colonia.wav")
const ESPECIAL := preload("res://audio/sob_as_raizes.wav")
const GOLIAT := preload("res://audio/coroa_de_ferro.wav")
const NIVEIS := {
	"minhoca_tunel": -12, "minhoca_romper": -7, "minhoca_enrolar": -10,
	"minhoca_aperto": -14, "minhoca_enterrar": -10, "minhoca_queda": -8,
	"item_seiva": -12, "item_cura": -9, "item_ultimate": -9, "item_veneno": -9,
	"item_agilidade": -10, "item_lentidao": -9, "item_vigor": -9, "item_forca": -9, "item_compra": -9,
	"asas": -8, "urro": -4,
	"passo0": -10, "passo1": -10, "passo2": -10, "chifre": -15,
	"golpe": -5, "varrida": -5, "estocada": -4, "investida": -4, "esquiva": -7,
	"fechar": -9, "abrir": -12, "bloqueio": -6, "acerto": -5, "impacto": -3,
	"carga": -11, "pronto": -12, "mel": -16, "bolha": -20, "painel": -19,
}
var arquivo_config := "user://audio.cfg"
var musica := AudioStreamPlayer.new()
var carga := AudioStreamPlayer.new()
var amostra := AudioStreamPlayer.new()
var espera := Timer.new()
var intervalo_seiva := Timer.new()
var gotas_pendentes := 0
var vozes: Array[AudioStreamPlayer] = []
var sons := {}
var proxima := 0
var passo := 0
var aleatorio := RandomNumberGenerator.new()
var entrada: Tween
@onready var besouro: Besouro = $"../Besouro"
@onready var nivel_musica: HSlider = $"../Painel".get_node("%VolumeMusica")
@onready var nivel_efeitos: HSlider = $"../Painel".get_node("%VolumeEfeitos")


func _ready() -> void:
	intervalo_seiva.one_shot = true
	intervalo_seiva.wait_time = .12
	intervalo_seiva.timeout.connect(_proxima_gota)
	add_child(intervalo_seiva)
	var preferencias := ConfigFile.new()
	if preferencias.load(arquivo_config) == OK:
		nivel_musica.value = preferencias.get_value("som","musica",55)
		nivel_efeitos.value = preferencias.get_value("som","efeitos",75)
	nivel_musica.value_changed.connect(_ajustar)
	nivel_efeitos.value_changed.connect(_ajustar)
	for nome in NIVEIS:
		sons[nome] = load("res://audio/%s.wav" % nome)
	for i in 10:
		var voz := AudioStreamPlayer.new()
		add_child(voz)
		vozes.append(voz)
	add_child(carga)
	add_child(amostra)
	amostra.process_mode = Node.PROCESS_MODE_ALWAYS
	amostra.stream = sons["painel"]
	add_child(espera)
	espera.process_mode = Node.PROCESS_MODE_ALWAYS
	espera.one_shot = true
	espera.wait_time = 0.16
	espera.timeout.connect(_ouvir_ajuste)
	nivel_efeitos.value_changed.connect(_agendar_amostra)
	add_child(musica)
	musica.process_mode = Node.PROCESS_MODE_ALWAYS
	trocar_trilha(TRILHA)
	besouro.som.connect(tocar)
	besouro.combate.som.connect(tocar)
	$"../Laboratorio/Mapa/Ambiente".som.connect(_ambiente)


func trocar_trilha(faixa: AudioStream) -> void:
	if musica.stream == faixa and musica.playing:
		return
	if entrada:
		entrada.kill()
	musica.stop()
	musica.stream = faixa
	if not faixa:
		return
	musica.volume_db = -80
	musica.play()
	entrada = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	entrada.tween_property(
		musica,"volume_db",_db_musica(),.7 if faixa==TRILHA else .32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _agendar_amostra(valor: float) -> void:
	amostra.stop()
	espera.stop()
	if valor > 0 and get_tree().paused:
		espera.start()


func _ouvir_ajuste() -> void:
	if get_tree().paused and nivel_efeitos.value > 0:
		amostra.volume_db = -9 + linear_to_db(nivel_efeitos.value/100)
		amostra.play()


func _db_musica() -> float:
	return linear_to_db(maxf(0.00001, nivel_musica.value * 0.006))


func _ajustar(_valor: float) -> void:
	entrada.kill()
	musica.volume_db = _db_musica()
	for voz in vozes + [carga]:
		if voz.has_meta("ganho"):
			voz.volume_db = voz.get_meta("ganho") + linear_to_db(maxf(0.00001,nivel_efeitos.value/100))
	var preferencias := ConfigFile.new()
	preferencias.set_value("som","musica",nivel_musica.value)
	preferencias.set_value("som","efeitos",nivel_efeitos.value)
	preferencias.save(arquivo_config)


func _ambiente(evento: String, origem: Vector2) -> void:
	var intensidade := proximidade(origem)
	if intensidade > 0.04:
		tocar(evento, linear_to_db(intensidade))


func proximidade(origem: Vector2) -> float:
	return 1.0 - smoothstep(110.0,720.0,besouro.global_position.distance_to(origem))


func _proxima_gota() -> void:
	if gotas_pendentes>0:
		gotas_pendentes -= 1
		tocar("item_seiva")


func tocar(evento: String, ajuste := 0.0) -> void:
	if evento == "cancelar":
		intervalo_seiva.stop()
		gotas_pendentes = 0
		for voz in vozes:
			voz.stop()
		carga.stop()
		return
	if evento == "soltar":
		carga.stop()
		return
	if nivel_efeitos.value == 0:
		gotas_pendentes = 0
		return
	if evento=="item_seiva":
		# Se várias gotas encostarem no mesmo quadro, separar os ataques sonoros.
		if not intervalo_seiva.is_stopped():
			gotas_pendentes += 1
			return
		intervalo_seiva.start()
	var tom := 1.0
	if evento == "goliat":
		evento = "impacto"
		tom = .64
	if evento == "corrida":
		ajuste += 2.0
		tom = 1.12
		evento = "passo%d" % passo
		passo = (passo+aleatorio.randi_range(1,2))%3
	if evento != "carga" and evento != "pronto" and evento != "painel":
		tom *= aleatorio.randf_range(0.94,1.06)
	if evento == "bolha":
		tom *= aleatorio.randf_range(0.7,1.4)
	var canal := carga
	if evento != "carga":
		canal = vozes[proxima]
		proxima = (proxima+1)%vozes.size()
	var ganho := float(NIVEIS[evento])+ajuste
	canal.stream = sons[evento]
	canal.process_mode = Node.PROCESS_MODE_ALWAYS if evento=="item_compra" else Node.PROCESS_MODE_INHERIT
	canal.pitch_scale = tom
	canal.set_meta("ganho",ganho)
	canal.volume_db = ganho + linear_to_db(nivel_efeitos.value/100)
	canal.play()


func _exit_tree() -> void:
	amostra.stop()
	musica.stop()
	carga.stop()
	for voz in vozes:
		voz.stop()
