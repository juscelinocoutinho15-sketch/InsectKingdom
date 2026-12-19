extends RefCounted
## Suaviza posições recebidas usando uma pequena reserva de amostras.

const ATRASO := 0.10
const SALTO := 180.0
const MAX_AMOSTRAS := 8
var trilhas := {}

func limpar() -> void:
	trilhas.clear()

func registrar(posicoes: Dictionary, agora: float) -> void:
	for id in trilhas.keys():
		if not posicoes.has(id):
			trilhas.erase(id)
	for id in posicoes:
		var ponto: Vector2 = posicoes[id]
		var amostras: Array = trilhas.get(id, [])
		if not amostras.is_empty() and Vector2(amostras.back()[1]).distance_to(ponto)>SALTO:
			amostras.clear()
		if not amostras.is_empty() and agora<=float(amostras.back()[0]):
			amostras.back()[1] = ponto
		else:
			amostras.append([agora,ponto])
		while amostras.size()>MAX_AMOSTRAS:
			amostras.pop_front()
		trilhas[id] = amostras

func posicoes(agora: float) -> Dictionary:
	var resultado := {}
	var instante := agora-ATRASO
	for id in trilhas:
		var amostras: Array = trilhas[id]
		while amostras.size()>2 and float(amostras[1][0])<=instante:
			amostras.pop_front()
		var ponto: Vector2 = amostras[0][1]
		if amostras.size()>1:
			var inicio: float = amostras[0][0]
			var fim: float = amostras[1][0]
			var peso := clampf((instante-inicio)/maxf(fim-inicio,0.000001),0.,1.)
			ponto = ponto.lerp(amostras[1][1],peso)
		resultado[id] = ponto
	return resultado
