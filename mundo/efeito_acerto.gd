extends Node2D
## Faíscas e número de dano com duração curta.

const DURACAO := .62
const CAMADA_INDICADOR := 1024
const TAMANHO_FONTE := 32
var tempo := 0.
var dano := 0
var direcoes: Array[Vector2] = []
var contato := false
var defendido := false

func iniciar(ponto: Vector2, valor: int) -> void:
	global_position = ponto
	z_as_relative = false
	# Dano é informação de combate: mantém-se acima dos atores, inimigos,
	# partículas e objetos de primeiro plano, mesmo quando a profundidade muda.
	z_index = CAMADA_INDICADOR
	dano = valor
	for i in 7:
		direcoes.append(Vector2.from_angle(TAU*i/7.+.27))
	queue_redraw()

func iniciar_contato(ponto: Vector2, foi_defendido := false) -> void:
	global_position = ponto
	z_as_relative = false
	z_index = CAMADA_INDICADOR
	contato = true
	defendido = foi_defendido
	for i in 9:
		direcoes.append(Vector2.from_angle(TAU*i/9.+.16))
	queue_redraw()

func _process(delta: float) -> void:
	tempo += delta
	if tempo>=DURACAO:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var f := clampf(tempo/DURACAO,0.,1.)
	var alpha := 1.-smoothstep(.35,1.,f)
	var centro := Vector2(0,-38)
	if contato:
		var cor := Color("8cf4e5") if defendido else Color("ff765f")
		var raio := 7.+24.*f
		draw_arc(centro,raio,0.,TAU,24,Color(cor,alpha*.85),2.5,true)
		for i in direcoes.size():
			var d := direcoes[i]
			var inicio := centro+d*(raio+2.)
			draw_line(inicio,inicio+d*(11.*(1.-f)),Color(cor,alpha),2.8,true)
		return
	for i in direcoes.size():
		var d := direcoes[i]
		var p := centro+d*(9+27*f)
		draw_line(p,p+d*(8*(1.-f)),Color(1.,.78,.34,alpha),2.2,true)
	var texto := str(dano)
	var pos := Vector2(-80,-76-30*f)
	draw_string_outline(ThemeDB.fallback_font,pos,texto,HORIZONTAL_ALIGNMENT_CENTER,160,TAMANHO_FONTE,4,Color(.13,.07,.16,alpha))
	draw_string(ThemeDB.fallback_font,pos,texto,HORIZONTAL_ALIGNMENT_CENTER,160,TAMANHO_FONTE,Color(1.,.91,.65,alpha))
