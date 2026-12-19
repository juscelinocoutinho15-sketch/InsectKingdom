extends RefCounted
## Envia registros alterados e renova o estado completo periodicamente.

const RENOVACAO := 10
var anteriores := {}
var recebidos := {}
var bases := {}
var novos := {}
var ciclo := 0
var epoca_envio := -1
var epoca_recebida := -1

func codificar(pacote: Array) -> PackedByteArray:
	var bruto := var_to_bytes(pacote)
	var comprimido := bruto.compress(FileAccess.COMPRESSION_FASTLZ)
	var usar_compressao := comprimido.size()<bruto.size()
	var saida := PackedByteArray()
	saida.resize(5)
	saida.encode_u8(0,1 if usar_compressao else 0)
	saida.encode_u32(1,bruto.size())
	saida.append_array(comprimido if usar_compressao else bruto)
	return saida

func decodificar(dados: PackedByteArray) -> Array:
	if dados.size()<5:
		return []
	var corpo := dados.slice(5)
	if dados.decode_u8(0)==1:
		corpo = corpo.decompress(dados.decode_u32(1),FileAccess.COMPRESSION_FASTLZ)
	var pacote = bytes_to_var(corpo)
	return pacote if pacote is Array else []

func limpar() -> void:
	anteriores.clear()
	recebidos.clear()
	bases.clear()
	novos.clear()
	ciclo = 0
	epoca_envio = -1
	epoca_recebida = -1

func compactar(registros: Array) -> Array:
	var ids := []
	var alterados := []
	var marco := ciclo%RENOVACAO==0
	var repetir_base := ciclo%RENOVACAO==1
	if marco:
		epoca_envio += 1
		anteriores.clear()
		novos.clear()
	for registro in registros:
		var id = registro[0]
		ids.append(id)
		if not anteriores.has(id) or anteriores[id].size()!=registro.size():
			anteriores[id] = registro.duplicate(true)
			if not marco:
				novos[id] = true
		if marco or novos.has(id):
			alterados.append([id,-1,registro])
		else:
			if repetir_base:
				alterados.append([id,-1,anteriores[id]])
			if anteriores[id]!=registro:
				var delta := _diferenca(anteriores[id],registro)
				alterados.append([id,delta[0],delta[1]])
	for id in anteriores.keys():
		if id not in ids:
			anteriores.erase(id)
			novos.erase(id)
	ciclo += 1
	return [ids,alterados,epoca_envio]

func expandir(pacote: Array) -> Array:
	if pacote.size()!=3:
		return []
	var ids: Array = pacote[0]
	if epoca_recebida!=pacote[2]:
		epoca_recebida = pacote[2]
		bases.clear()
	for id in ids:
		if bases.has(id):
			recebidos[id] = bases[id].duplicate(true)
	for alteracao in pacote[1]:
		var id = alteracao[0]
		if alteracao[1]==-1:
			bases[id] = alteracao[2].duplicate(true)
			recebidos[id] = bases[id].duplicate(true)
		elif bases.has(id):
			recebidos[id] = _aplicar_delta(bases[id],alteracao[1],alteracao[2])
	for id in recebidos.keys():
		if id not in ids:
			recebidos.erase(id)
			bases.erase(id)
	var resultado := []
	for id in ids:
		if recebidos.has(id):
			resultado.append(recebidos[id].duplicate(true))
	return resultado

func _diferenca(antes: Array, atual: Array) -> Array:
	var mascara := 0
	var valores := []
	for i in range(1,atual.size()):
		if antes[i]==atual[i]:
			continue
		mascara |= 1<<i
		if i==6 and antes[i] is Array and atual[i] is Array:
			var anterior: Array = antes[i]
			var novo: Array = atual[i]
			if anterior.size()!=novo.size():
				valores.append([-1,novo])
			else:
				var bits := 0
				var campos := []
				for j in novo.size():
					if anterior[j]!=novo[j]:
						bits |= 1<<j
						campos.append(novo[j])
				valores.append([bits,campos])
		else:
			valores.append(atual[i])
	return [mascara,valores]

func _aplicar_delta(anterior: Array, mascara: int, valores: Array) -> Array:
	var atual := anterior.duplicate(true)
	var cursor := 0
	for i in range(1,atual.size()):
		if not mascara & (1<<i):
			continue
		var valor = valores[cursor]
		cursor += 1
		if i==6 and valor is Array:
			if valor[0]==-1:
				atual[i] = valor[1].duplicate(true)
			else:
				var campos: Array = atual[i]
				var indice := 0
				for j in campos.size():
					if valor[0] & (1<<j):
						campos[j] = valor[1][indice]
						indice += 1
		else:
			atual[i] = valor
	return atual
