extends SceneTree

const VISTAS := ["frente", "diagonal", "lateral", "costas_diagonal", "costas"]
const CONTAGEM := {"repouso": 32, "chifre": 24, "golpe": 16, "varrida": 16, "estocada": 16, "casco": 16, "impacto": 16, "investida": 16, "corrida": 16, "esquiva": 16}
const TAMANHO := Vector2i(384, 320)
var falhas := 0


func verificar(ok: bool, mensagem: String) -> void:
	if not ok:
		falhas += 1
		if falhas <= 8:
			push_error(mensagem)


func _initialize() -> void:
	var recurso := preload("res://personagem/animacoes.tres")
	var hashes := {}
	var margem := 400
	var total := 0
	verificar(recurso.get_animation_names().size() == 50, "Total de sequências incorreto")
	for vista in VISTAS:
		for acao in CONTAGEM:
			var nome: String = acao + "_" + vista
			var quantidade := recurso.get_frame_count(nome)
			verificar(quantidade == CONTAGEM[acao], nome)
			var atlas: Image
			for i in quantidade:
				var recorte := recurso.get_frame_texture(nome, i) as AtlasTexture
				verificar(recorte.atlas.resource_path == "res://arte/sprites/" + nome + ".png", nome)
				if i == 0:
					atlas = recorte.atlas.get_image()
					if atlas.is_compressed():
						atlas.decompress()
				var area := Rect2i(recorte.region)
				verificar(area.size == TAMANHO and Rect2i(Vector2i.ZERO, atlas.get_size()).encloses(area), nome)
				var imagem := atlas.get_region(area)
				if nome in ["corrida_frente", "corrida_costas"]:
					verificar(sem_halo(imagem), "Contorno claro em %s %d" % [nome, i])
				var caixa := imagem.get_used_rect()
				var borda := mini(mini(caixa.position.x, caixa.position.y), mini(TAMANHO.x - caixa.end.x, TAMANHO.y - caixa.end.y))
				margem = mini(margem, borda)
				verificar(borda >= 6 and caixa.size.y > (95 if acao == "casco" else 118) and caixa.size.x > 70, "%s %d: %s" % [nome, i, caixa])
				var salto: int = [0,0,4,10,14,7,0,0][i % 8] if acao == "corrida" else 0
				verificar(absi(caixa.end.y - (294 - salto)) <= 3, "Alinhamento dos pés em %s %d" % [nome, i])
				var sha := HashingContext.new()
				sha.start(HashingContext.HASH_SHA256)
				sha.update(imagem.get_data())
				hashes[sha.finish().hex_encode()] = true
				total += 1
	print("%d quadros, %d distintos, margem mínima %d px." % [total, hashes.size(), margem])
	verificar(total == 920 and hashes.size() == 920, "Quadros ausentes ou repetidos")
	quit(int(falhas > 0))


func sem_halo(imagem: Image) -> bool:
	var area := imagem.get_used_rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var cor := imagem.get_pixel(x,y)
			if cor.a < 0.25 or cor.g < 0.72 or cor.b < 0.62:
				continue
			for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var vizinho: Vector2i = Vector2i(x,y) + dir * 3
				if not area.has_point(vizinho) or imagem.get_pixelv(vizinho).a < 0.1:
					return false
	return true
