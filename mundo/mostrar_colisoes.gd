extends Node2D
## Desenha as formas da cena, para que F2 acompanhe edições feitas no mapa.

@export var obstaculos: StaticBody2D
@export var pes: CollisionShape2D


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var exp := $"../Expedicao"
	var area: StaticBody2D = exp.terreno if exp.sala>=0 else obstaculos
	for forma in area.get_children():
		if forma is CollisionPolygon2D and not forma.disabled:
			var pontos: PackedVector2Array = (global_transform.affine_inverse() * forma.global_transform) * forma.polygon
			if pontos.size() < 3:
				continue
			if forma.build_mode==CollisionPolygon2D.BUILD_SOLIDS:
				draw_colored_polygon(pontos, Color("ff315a35"))
			pontos.append(pontos[0])
			draw_polyline(pontos, Color("ff7392"), 2.0, true)
	draw_set_transform_matrix(global_transform.affine_inverse() * pes.global_transform)
	pes.shape.draw(get_canvas_item(), Color("5dffcb99"))
