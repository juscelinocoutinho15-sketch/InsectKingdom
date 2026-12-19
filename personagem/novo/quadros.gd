extends RefCounted

# Monta os quadros diretamente das folhas PNG. Cada pose de movimento vira
# uma textura independente para impedir que a filtragem mostre a pose vizinha.
const CORRIDA_FRENTE: Texture2D = preload("res://personagem/novo/corrida_frente.png")
const CORRIDA_DIREITA: Texture2D = preload("res://personagem/novo/corrida_direita.png")
const CORRIDA_ESQUERDA: Texture2D = preload("res://personagem/novo/corrida_esquerda.png")
const CORRIDA_DIAGONAL_BAIXO: Texture2D = preload("res://personagem/novo/corrida_diagonal_baixo.png")
const CORRIDA_DIAGONAL_CIMA: Texture2D = preload("res://personagem/novo/corrida_diagonal_cima.png")
const CORRIDA_COSTAS: Texture2D = preload("res://personagem/novo/corrida_costas.png")
const REPOUSO_FRENTE: Texture2D = preload("res://personagem/novo/repouso_frente_16.png")
const REPOUSO_FRENTE_GESTOS: Texture2D = preload("res://personagem/novo/repouso_frente_gestos_16.png")
const REPOUSO_GESTOS: Texture2D = preload("res://personagem/novo/repouso_gestos.png")

const LARGURA_QUADRO_PADRAO := 220
const ALTURA_QUADRO_PADRAO := 352
const BASE_PERSONAGEM_PADRAO := 326


static func criar() -> SpriteFrames:
	var quadros := SpriteFrames.new()
	if quadros.has_animation(&"default"):
		quadros.remove_animation(&"default")
	# Estas duas folhas têm 14 poses distribuídas pela largura inteira.
	# Cortá-las em 16 células juntava partes de poses vizinhas no mesmo quadro.
	_adicionar_folha(quadros,&"corrida_frente",CORRIDA_FRENTE,14,352,0,14.0,true,.938,0,352,324.0)
	_adicionar_folha(quadros,&"corrida_direita",CORRIDA_DIREITA,16,352,0,16.0,true,1.0,0,352,318.0)
	_adicionar_folha(quadros,&"corrida_esquerda",CORRIDA_ESQUERDA,16,352,0,16.0,true,1.023,0,352,312.0)
	_adicionar_folha(quadros,&"corrida_diagonal_baixo",CORRIDA_DIAGONAL_BAIXO,16,352,0,16.0,true,.957,0,352,321.0)
	_adicionar_folha(quadros,&"corrida_diagonal_cima",CORRIDA_DIAGONAL_CIMA,16,352,0,16.0,true,1.023,0,352,312.0)
	_adicionar_folha(quadros,&"corrida_costas",CORRIDA_COSTAS,14,640,0,14.0,true,1.48,206,220,204.0)
	_adicionar_repouso_frente(quadros)
	_adicionar_folha(quadros,&"repouso_gesto_1",REPOUSO_GESTOS,10,320,0,5.0,false,1.2,40,240,239.0)
	_adicionar_folha(quadros,&"repouso_gesto_2",REPOUSO_GESTOS,10,320,320,5.0,false,1.2,40,240,239.0)
	return quadros


static func _adicionar_folha(quadros: SpriteFrames, nome: StringName, folha: Texture2D, quantidade: int, altura: int, y: int, velocidade: float, repetir: bool, escala_fixa: float = 1.0, inicio_y: int = 0, altura_corte: int = -1, base_origem: float = -1.0) -> void:
	quadros.add_animation(nome)
	quadros.set_animation_speed(nome,velocidade)
	quadros.set_animation_loop(nome,repetir)
	var largura_total := folha.get_width()
	var imagem := folha.get_image()
	for i in quantidade:
		var x1 := roundi(float(i)*largura_total/quantidade)
		var x2 := roundi(float(i+1)*largura_total/quantidade)
		var corte := imagem.get_region(Rect2i(x1,y,x2-x1,altura))
		if nome in [&"repouso_gesto_1",&"repouso_gesto_2"]:
			_limpar_fragmentos_de_borda(corte)
		var quadro := _normalizar_quadro(corte,escala_fixa,inicio_y,altura_corte,base_origem)
		quadros.add_frame(nome,ImageTexture.create_from_image(quadro))


static func _limpar_fragmentos_de_borda(imagem: Image) -> void:
	# Algumas células das folhas têm lascas da pose vizinha nas bordas.
	# Remove apenas componentes pequenos que tocam a margem, preservando
	# detalhes desconectados no interior da silhueta.
	var largura := imagem.get_width()
	var altura := imagem.get_height()
	var visitados := PackedByteArray()
	visitados.resize(largura*altura)
	var fila := PackedInt32Array()
	for y in altura:
		for x in largura:
			if x>7 and x<largura-8 and y>7 and y<altura-8:
				continue
			var inicio := y*largura+x
			if visitados[inicio]!=0 or imagem.get_pixel(x,y).a<=0.05:
				continue
			fila.clear()
			fila.append(inicio)
			visitados[inicio]=1
			var indice := 0
			while indice<fila.size():
				var atual := fila[indice]
				indice+=1
				var px := atual%largura
				var py := int(atual/largura)
				for ny in range(maxi(0,py-1),mini(altura,py+2)):
					for nx in range(maxi(0,px-1),mini(largura,px+2)):
						var vizinho := ny*largura+nx
						if visitados[vizinho]!=0:
							continue
						visitados[vizinho]=1
						if imagem.get_pixel(nx,ny).a>0.05:
							fila.append(vizinho)
			if fila.size()<300:
				for pixel in fila:
					var cor := imagem.get_pixel(pixel%largura,int(pixel/largura))
					cor.a=0.0
					imagem.set_pixel(pixel%largura,int(pixel/largura),cor)


static func _normalizar_quadro(corte: Image, escala_fixa: float, inicio_y: int, altura_corte: int, base_origem: float) -> Image:
	var quadro := Image.create(LARGURA_QUADRO_PADRAO,ALTURA_QUADRO_PADRAO,false,Image.FORMAT_RGBA8)
	quadro.fill(Color.TRANSPARENT)
	var altura_faixa := corte.get_height()-inicio_y if altura_corte<0 else altura_corte
	var personagem := corte.get_region(Rect2i(0,inicio_y,corte.get_width(),altura_faixa))
	var largura := maxi(1,roundi(personagem.get_width()*escala_fixa))
	var altura := maxi(1,roundi(personagem.get_height()*escala_fixa))
	personagem.resize(largura,altura,Image.INTERPOLATE_LANCZOS)
	var base := float(altura_faixa) if base_origem<0.0 else base_origem
	var destino := Vector2i((LARGURA_QUADRO_PADRAO-largura)/2,roundi(BASE_PERSONAGEM_PADRAO-base*escala_fixa))
	quadro.blit_rect(personagem,Rect2i(0,0,largura,altura),destino)
	return quadro


static func _adicionar_repouso_frente(quadros: SpriteFrames) -> void:
	# Cada folha tem 8 colunas e 2 linhas. Primeiro vem o repouso calmo,
	# seguido pela variação com movimentos leves dos braços.
	var nome: StringName = &"repouso_frente"
	quadros.add_animation(nome)
	quadros.set_animation_speed(nome,8.0)
	quadros.set_animation_loop(nome,true)
	for textura: Texture2D in [REPOUSO_FRENTE,REPOUSO_FRENTE_GESTOS]:
		var folha: Image = textura.get_image()
		for i in 16:
			var linha := int(i/8)
			var coluna := i%8
			var x1 := roundi(float(coluna)*folha.get_width()/8.0)
			var x2 := roundi(float(coluna+1)*folha.get_width()/8.0)
			var corte: Image = folha.get_region(Rect2i(x1,linha*378,x2-x1,378))
			var inicio_y := 120 if linha==0 else 0
			var base_origem := 246.0 if linha==0 else 244.0
			_limpar_fragmentos_de_borda(corte)
			var quadro := _normalizar_quadro(corte,1.24,inicio_y,254,base_origem)
			quadros.add_frame(nome,ImageTexture.create_from_image(quadro))
