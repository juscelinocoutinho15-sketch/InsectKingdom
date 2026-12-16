extends Node2D
## Cada batida guarda sua posição no mundo e desaparece independentemente.
static var pedra := PackedVector2Array([Vector2(-1,0),Vector2(-0.42,-0.92),
	Vector2(0.72,-0.57),Vector2(1,0.25),Vector2(-0.23,0.75)])
static var fumaca: Texture2D
var idade := 0.0
var carga := 0.0
var fendas: Array[PackedVector2Array] = []
var jatos: Array[Vector2] = []
var sorte := RandomNumberGenerator.new()


func iniciar(ponto: Vector2, forca: float, mascara: int, jogador: RID) -> void:
	global_position = ponto
	carga = forca
	if not fumaca:
		fumaca = _textura_poeira()
	var total := 6 + roundi(4*carga)
	var giro := sorte.randf_range(0,TAU)
	for i in total:
		var angulo := giro + TAU*i/total + sorte.randf_range(-0.19,0.19)
		var dir := Vector2.from_angle(angulo) * Vector2(1,0.63)
		var ponta := dir * (74+98*carga) * sorte.randf_range(0.63,1.09)
		var consulta := PhysicsRayQueryParameters2D.create(ponto,ponto+ponta,mascara,[jogador])
		var obstaculo := get_world_2d().direct_space_state.intersect_ray(consulta)
		if not obstaculo.is_empty():
			ponta = (obstaculo.position-ponto)*0.82
		if ponta.length() < 22:
			continue
		jatos.append(ponta)
		var linha := PackedVector2Array([ponta*0.035])
		var lateral := 0.0
		for k in range(1,8):
			var t := (k+sorte.randf_range(-0.32,0.32))/7.35
			lateral = clampf(lateral*0.58+sorte.randf_range(-0.083,0.083),-0.12,0.12)
			linha.append(ponta*t+ponta.orthogonal()*lateral)
		fendas.append(linha)


func _textura_poeira() -> Texture2D:
	# A textura é calculada uma vez e compartilhada entre todas as nuvens.
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.068
	ruido.fractal_octaves = 4
	var imagem := Image.create_empty(96,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var grao := ruido.get_noise_2d(x,y)
			var r := Vector2(x-48,y-48).length()/48.0
			var opacidade := (1.0-smoothstep(0.04,0.95,r+grao*0.31))*(0.68+0.44*grao)
			imagem.set_pixel(x,y,Color(1,1,1,clampf(opacidade,0,1)))
	return ImageTexture.create_from_image(imagem)


func _process(delta: float) -> void:
	idade += delta
	if idade >= 1.45+carga*0.85:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var fim := 1.45+carga*0.85
	var opacidade := 1.0-smoothstep(fim-0.72,fim,idade)
	var calor := 1.0-smoothstep(0.04,0.39,idade)
	var sombra := Vector2(85,46)*(0.8+carga)
	draw_texture_rect(fumaca,Rect2(-sombra*0.5,sombra),false,Color("250f20",opacidade*0.95))
	for i in fendas.size():
		var linha := fendas[i]
		for k in range(1,linha.size()):
			var passo := clampf((idade*56+1)-k,0,1)
			if passo <= 0:
				break
			var a := linha[k-1]
			var b := a.lerp(linha[k],passo)
			var largura := (3.6+4.0*carga)*(1.0-k*0.12)*(0.9+0.22*sin(i*8+k*3))
			var normal := (b-a).normalized().orthogonal()*largura
			draw_line(a+Vector2.DOWN*1.8,b+Vector2.DOWN*1.8,Color("e28c72",opacidade*0.5),largura,true)
			draw_line(a,b,Color("240e23",opacidade),largura*0.72,true)
			draw_colored_polygon(PackedVector2Array([a-normal*0.58,a+normal*0.65,b+normal*0.22,b-normal*0.31]),Color("230e20",opacidade))
			if calor>0:
				draw_line(a,b,Color("ff9c48",calor*(1.0-k/8.0)),largura*0.48,true)
			if k==3+i%3 or (k==2 and i%2==0):
				var ramo := (linha[k]-a).rotated(0.85 if i%2==0 else -0.78)
				var quina := a+ramo*0.71*passo
				draw_line(a,quina,Color("240e23",opacidade),largura*0.45,true)
				draw_line(quina,quina+ramo.rotated(0.61)*passo,Color("240e23",opacidade),1,true)
	if idade >= 0.85:
		return
	for i in jatos.size():
		var vetor := jatos[i]
		for j in 4:
			var f := clampf((idade-j*0.025)/(0.54+0.07*((i+j)%4)),0,1)
			var trajeto := vetor.rotated(0.15*sin(i*5+j*8))*(0.53+j*0.21)
			var pos := trajeto*(0.12+0.93*(1-pow(1-f,3))) - Vector2.DOWN*f*(22+9*j)
			var tamanho := Vector2(1.3,0.86)*(22+f*56)*(0.68+carga*0.54)
			var cor := Color("a55751").lerp(Color("ffd89b"),0.34+0.66*calor)
			var alfa := smoothstep(0,0.09,f)*(1-smoothstep(0.16,1,f))
			draw_texture_rect(fumaca,Rect2(pos-tamanho*0.5,tamanho),false,Color(cor,alfa))
	for i in jatos.size()*3:
		var f := idade/(0.32+(i%6)*0.071)
		if f>=1:
			continue
		var pos := jatos[i%jatos.size()].rotated(sin(i*9)*0.18)*(0.16+f*(0.58+i%4*0.19))
		pos.y -= 4*f*(1-f)*(24+i%7*6)*(0.6+0.6*carga)
		draw_set_transform(pos, i+f*6,Vector2.ONE*(2+i%5)*(1-f*f))
		draw_colored_polygon(pedra,Color("452036"))
		draw_line(pedra[1],pedra[2],Color("f5ad74"),0.36,true)
	draw_set_transform(Vector2.ZERO)
