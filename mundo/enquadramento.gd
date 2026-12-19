extends RefCounted
## Mantém a área visível da câmera dentro do cenário em qualquer proporção.

# A arte do laboratório ocupa a faixa entre as barras da interface.
const LIMITES_LAB := Rect2(0,84,2823,941)

static func ajustar(camera: Camera2D, tela: Vector2, limites: Rect2) -> Vector2:
	var zoom := maxf(1.0, maxf(tela.x / limites.size.x, tela.y / limites.size.y))
	if not is_equal_approx(camera.zoom.x,zoom):
		camera.zoom = Vector2.ONE * zoom
	return tela * 0.5 / zoom

static func centro(alvo: Vector2, metade: Vector2, limites: Rect2) -> Vector2:
	return alvo.clamp(limites.position + metade, limites.end - metade)
