extends SceneTree

# Compara a imagem original com a compressão disponível nesta instalação.
# O primeiro argumento opcional define a pasta para as prévias PNG.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var arquivos := ["res://arte/sprites/repouso_frente.png", "res://arte/slimes.png", "res://arte/clareira_pintada.png", "res://arte/terrario_livre_2x.png"]
	for caminho: String in arquivos:
		var original := Image.load_from_file(caminho)
		if not original or original.is_empty():
			printerr("Imagem indisponível ", caminho)
			continue
		var webp := original.save_webp_to_buffer(true, 0.95)
		print("WEBP ", JSON.stringify({"arquivo": caminho, "lossy": true, "qualidade": 0.95, "bytes": webp.size()}))
		for modo: int in [Image.COMPRESS_S3TC, Image.COMPRESS_BPTC]:
			var copia := original.duplicate() as Image
			var erro := copia.compress(modo)
			if erro != OK:
				print("COMPRESSAO ", JSON.stringify({"arquivo": caminho, "modo": modo, "erro": erro}))
				continue
			var bytes := copia.get_data().size()
			if copia.decompress() != OK:
				continue
			# Compara um quadro na escala de exibição e um recorte do cenário.
			var regiao := Rect2i(0,0,384,320) if "sprites" in caminho else (Rect2i(0,0,512,512) if "slimes" in caminho else Rect2i(500,300,512,512))
			var a := original.get_region(regiao)
			var b := copia.get_region(regiao)
			var decodificada := Image.new()
			var webp_erro := decodificada.load_webp_from_buffer(webp)
			if webp_erro != OK:
				continue
			var imagem_webp: Image = decodificada.get_region(regiao)
			var largura := 188 if "sprites" in caminho else (160 if "slimes" in caminho else 512)
			var altura := roundi(float(a.get_height()) * largura / a.get_width())
			a.resize(largura, altura, Image.INTERPOLATE_LANCZOS)
			b.resize(largura, altura, Image.INTERPOLATE_LANCZOS)
			imagem_webp.resize(largura, altura, Image.INTERPOLATE_LANCZOS)
			var soma := 0.0
			var soma_webp := 0.0
			var n := 0
			for y in altura:
				for x in largura:
					var p := a.get_pixel(x,y)
					var q := b.get_pixel(x,y)
					if maxf(p.a,q.a) < 0.05:
						continue
					soma += pow(p.r-q.r,2)+pow(p.g-q.g,2)+pow(p.b-q.b,2)+pow(p.a-q.a,2)
					var w := imagem_webp.get_pixel(x,y)
					soma_webp += pow(p.r-w.r,2)+pow(p.g-w.g,2)+pow(p.b-w.b,2)+pow(p.a-w.a,2)
					n += 4
			print("COMPRESSAO ", JSON.stringify({"arquivo": caminho, "modo": modo,
				"original_bytes": original.get_data().size(), "comprimido_bytes": bytes,
				"rmse_escala_uso": snappedf(sqrt(soma/maxi(n,1)),0.0001),
				"webp_rmse": snappedf(sqrt(soma_webp/maxi(n,1)),0.0001)}))
			if not args.is_empty() and modo == Image.COMPRESS_BPTC:
				a.convert(Image.FORMAT_RGBA8)
				b.convert(Image.FORMAT_RGBA8)
				imagem_webp.convert(Image.FORMAT_RGBA8)
				var faixa_total := largura*3
				var previa := Image.create_empty(faixa_total,altura,false,Image.FORMAT_RGBA8)
				previa.fill(Color("302438"))
				previa.blend_rect(a,Rect2i(0,0,largura,altura),Vector2i.ZERO)
				previa.blend_rect(b,Rect2i(0,0,largura,altura),Vector2i(largura,0))
				previa.blend_rect(imagem_webp,Rect2i(0,0,largura,altura),Vector2i(largura*2,0))
				previa.save_png(args[0].path_join(caminho.get_file().get_basename()+"_comparacao.png"))
	quit()
