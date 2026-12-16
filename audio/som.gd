extends Node
## Um canal contínuo para a música, um para a carga e vozes curtas sobrepostas.
const TRILHA := preload("res://audio/luz_de_ambar.wav")
const NIVEIS := {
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
	musica.stream = TRILHA
	musica.volume_db = -80
	musica.play()
	entrada = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	entrada.tween_property(
		musica,"volume_db",_db_musica(),0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	besouro.som.connect(tocar)
	besouro.combate.som.connect(tocar)
	$"../Laboratorio/Mapa/Ambiente".som.connect(_ambiente)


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
	var intensidade := 1.0 - smoothstep(110.0,720.0,besouro.global_position.distance_to(origem))
	if intensidade > 0.04:
		tocar(evento, linear_to_db(intensidade))


func tocar(evento: String, ajuste := 0.0) -> void:
	if evento == "cancelar":
		for voz in vozes:
			voz.stop()
		carga.stop()
		return
	if evento == "soltar":
		carga.stop()
		return
	if nivel_efeitos.value == 0:
		return
	var tom := 1.0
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
