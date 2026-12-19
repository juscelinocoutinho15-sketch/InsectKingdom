extends SceneTree

const Pets := preload("res://mundo/pets.gd")
const Consulta := preload("res://mundo/consulta_alvos.gd")
const Hordas := preload("res://mundo/hordas.gd")
var erros := 0

func conferir(condicao: bool, mensagem: String) -> void:
	if not condicao:
		erros += 1
		push_error(mensagem)

func _initialize() -> void:
	executar.call_deferred()

func executar() -> void:
	for caminho: String in ["res://arte/clareira_pintada.png", "res://arte/estufa_pintada.png"]:
		var fundo := load(caminho) as Texture2D
		conferir(fundo != null and fundo.get_size() == Vector2(3072,2048), "Dimensão de " + caminho)
	var lab := preload("res://mundo/laboratorio.tscn").instantiate()
	root.add_child(lab)
	var mapa := lab.get_node("Mapa") as Sprite2D
	var material := mapa.material as ShaderMaterial
	var detalhado := material.get_shader_parameter("fundo_detalhado") as Texture2D
	conferir(detalhado != null and detalhado.get_size() == Vector2(4344,1448), "Fundo do laboratório")
	conferir(mapa.texture.get_size() == Vector2(2172,724), "Coordenadas do laboratório")
	var pets := Pets.new()
	for humor in 6:
		var recorte := pets.textura(humor,true)
		conferir(recorte.region.position == Vector2(516*(humor%3)+2,516*(humor/3)+2), "Recorte do salto")
		conferir(recorte.region.size == Vector2(512,512) and recorte.filter_clip, "Margem do salto")
	var atlas := Image.load_from_file("res://arte/slimes_salto_padded.png")
	for y in 2:
		for x in 3:
			var canto := Vector2i(x*516,y*516)
			conferir(atlas.get_pixelv(canto).a == 0 and atlas.get_pixelv(canto+Vector2i(515,515)).a == 0, "Borda transparente")
	var a := Node.new()
	root.add_child(a)
	Consulta.registrar(a)
	conferir(a in Consulta.listar(self), "Primeiro alvo")
	var b := Node.new()
	root.add_child(b)
	Consulta.registrar(b)
	conferir(b in Consulta.listar(self), "Novo alvo invalida a consulta")
	a.queue_free()
	b.queue_free()
	var hordas := Hordas.new()
	hordas._registrar_vaga(Vector2(-10,-10))
	conferir(hordas._vaga_ocupada(Vector2(100,0)), "Vaga em célula vizinha")
	conferir(not hordas._vaga_ocupada(Vector2(300,300)), "Vaga livre")
	hordas.free()
	lab.queue_free()
	await process_frame
	print("QUALIDADE FASE 5: ", "OK" if erros == 0 else "FALHOU", " (", erros, ")")
	quit(0 if erros == 0 else 1)
