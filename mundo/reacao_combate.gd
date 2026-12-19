extends RefCounted
## Reação física curta compartilhada pelos inimigos comuns.

const CHAVE := "reacao_combate"

static func aplicar(alvo: Node2D, direcao: Vector2, distancia: float, tempo: float) -> void:
	if not alvo is CharacterBody2D or not "vida" in alvo or int(alvo.get("vida"))<=0:
		return
	# O Goliat mantém seus estados de combate e transição.
	if alvo.has_method("_escolher_alvo") or (alvo.has_method("alvo_travado") and alvo.alvo_travado()):
		return
	var atual: Dictionary = alvo.get_meta(CHAVE,{"tempo":0.,"movimento":Vector2.ZERO})
	atual.tempo = maxf(float(atual.tempo),tempo)
	atual.movimento = direcao.normalized()*distancia
	alvo.set_meta(CHAVE,atual)

static func avancar(alvo: CharacterBody2D, delta: float) -> bool:
	if not alvo.has_meta(CHAVE):
		return false
	var reacao: Dictionary = alvo.get_meta(CHAVE)
	if int(alvo.get("vida"))<=0 or reacao.tempo<=0:
		alvo.remove_meta(CHAVE)
		return false
	var passo: float = minf(delta,reacao.tempo)
	var movimento: Vector2 = reacao.movimento
	var fracao := passo/maxf(float(reacao.tempo),0.001)
	if alvo.move_and_collide(movimento*fracao):
		movimento = Vector2.ZERO
	else:
		movimento *= 1.-fracao
	reacao.movimento = movimento
	reacao.tempo = maxf(0.,float(reacao.tempo)-delta)
	if "brilho" in alvo:
		alvo.set("brilho",maxf(float(alvo.get("brilho")),0.05))
	return true

static func ponto_na_forma(alvo: Node2D, origem: Vector2) -> Vector2:
	for filho in alvo.get_children():
		if not filho is CollisionShape2D or filho.disabled or not filho.shape:
			continue
		var local: Vector2 = filho.to_local(origem)
		var forma: Shape2D = filho.shape
		if forma is CircleShape2D:
			return filho.to_global(local.limit_length(forma.radius))
		if forma is CapsuleShape2D:
			var eixo := maxf(0.,forma.height*.5-forma.radius)
			var centro := Geometry2D.get_closest_point_to_segment(local,Vector2(0,-eixo),Vector2(0,eixo)) if eixo>0 else Vector2.ZERO
			return filho.to_global(centro+(local-centro).limit_length(forma.radius))
		if forma is RectangleShape2D:
			return filho.to_global(local.clamp(-forma.size*.5,forma.size*.5))
	var desvio := origem-alvo.global_position
	return alvo.global_position+desvio.limit_length(28.)

## Contacto de uma área circular com o collider real do jogador.
static func dentro_do_raio(alvo: Node2D, origem: Vector2, raio: float) -> bool:
	return origem.distance_to(ponto_na_forma(alvo,origem))<=raio

## Verifica um golpe linear contra a cápsula do jogador, considerando a largura do golpe.
static func cruza_segmento(alvo: Node2D, inicio: Vector2, fim: Vector2, meia_largura: float) -> bool:
	for filho in alvo.get_children():
		if not filho is CollisionShape2D or filho.disabled or not filho.shape:
			continue
		var forma: Shape2D = filho.shape
		if forma is CapsuleShape2D:
			var capsula := forma as CapsuleShape2D
			var metade_eixo: float = maxf(0.,capsula.height*.5-capsula.radius)
			var eixo: Vector2 = filho.global_transform.y.normalized()*metade_eixo*maxf(filho.global_scale.y,filho.global_scale.x)
			var a: Vector2 = filho.global_position-eixo
			var b: Vector2 = filho.global_position+eixo
			var pontos := Geometry2D.get_closest_points_between_segments(inicio,fim,a,b)
			return pontos[0].distance_to(pontos[1])<=capsula.radius*maxf(filho.global_scale.x,filho.global_scale.y)+meia_largura
		if forma is CircleShape2D:
			var circulo := forma as CircleShape2D
			var mais_perto := Geometry2D.get_closest_point_to_segment(filho.global_position,inicio,fim)
			return mais_perto.distance_to(filho.global_position)<=circulo.radius*maxf(filho.global_scale.x,filho.global_scale.y)+meia_largura
	return ponto_na_forma(alvo,Geometry2D.get_closest_point_to_segment(alvo.global_position,inicio,fim)).distance_to(
		Geometry2D.get_closest_point_to_segment(alvo.global_position,inicio,fim))<=meia_largura

## Confere obstrução entre a origem do ataque e a borda do collider atingido.
static func caminho_livre(alvo: Node2D, origem: Vector2) -> bool:
	var ponto := ponto_na_forma(alvo,origem)
	if origem.distance_squared_to(ponto)<=.01:
		return true
	var raio := PhysicsRayQueryParameters2D.create(origem,ponto,1)
	return alvo.get_world_2d().direct_space_state.intersect_ray(raio).is_empty()
