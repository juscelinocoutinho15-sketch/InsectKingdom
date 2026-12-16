extends SceneTree

const DT := 1.0 / 60.0
const TOLERANCIA := 0.002
var maior := 0.0
var saltos := 0
var passos := 0
var relato := ""


func _initialize() -> void:
	_executar.call_deferred()


func _trecho(b: Besouro, direcao: Vector2, duracao: int) -> void:
	for i in duracao:
		var antes := b.position
		b.avancar(direcao, DT)
		var distancia := antes.distance_to(b.position)
		passos += 1
		if distancia > maior:
			maior = distancia
			relato = "%s -> %s, entrada %s" % [antes, b.position, direcao]
		var limite := 0.0 if direcao == Vector2.ZERO else b.velocidade * DT
		if distancia > limite + TOLERANCIA:
			saltos += 1


func _executar() -> void:
	var cena := preload("res://principal.tscn").instantiate()
	root.add_child(cena)
	var b: Besouro = cena.get_node("Besouro")
	b.set_physics_process(false)
	await physics_frame
	var mapa: Sprite2D = cena.get_node("Laboratorio/Mapa")
	# Partir do corredor livre nos dois sentidos, pressionar, deslizar e inverter.
	for x in range(110, 2070, 35):
		for sentido in [-1, 1]:
			b.reiniciar()
			b.position = mapa.to_global(Vector2(x, 362))
			var rumo := Vector2(0, sentido)
			_trecho(b, rumo, 135)
			_trecho(b, Vector2(1, sentido), 70)
			_trecho(b, Vector2(-1, sentido), 90)
			_trecho(b, -rumo, 30)
			_trecho(b, Vector2.ZERO, 3)
	print("%d passos, %d saltos. Maior deslocamento %.5f px: %s" % [passos, saltos, maior, relato])
	cena.queue_free()
	await create_timer(0.5).timeout
	quit(int(saltos > 0))
