extends SceneTree

# Mantém dois pixels transparentes em cada lado de cada quadro.
func _initialize() -> void:
	var origem := Image.load_from_file("res://arte/slimes_salto.png")
	if not origem or origem.get_size() != Vector2i(1536,1024):
		printerr("O atlas de salto deve medir 1536×1024.")
		quit(1)
		return
	var destino := Image.create_empty(1548,1032,false,Image.FORMAT_RGBA8)
	destino.fill(Color.TRANSPARENT)
	for y in 2:
		for x in 3:
			destino.blit_rect(origem,Rect2i(x*512,y*512,512,512),Vector2i(x*516+2,y*516+2))
	var erro := destino.save_png("res://arte/slimes_salto_padded.png")
	quit(0 if erro == OK else 1)
