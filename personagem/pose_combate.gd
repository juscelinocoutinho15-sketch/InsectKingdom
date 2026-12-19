extends RefCounted
## Converte o tempo da ação em quadro visual. Não altera a simulação.

static func quadro(id: String, tempo: float, duracao: float, carga: float, soltou: bool, contato := .17) -> int:
	match id:
		"esquiva", "golpe", "varrida", "estocada", "investida":
			return clampi(floori(tempo*16./duracao),0,15)
		"casco":
			return clampi(roundi(15.*tempo/duracao),0,15)
		"impacto":
			if not soltou:
				return floori(carga*7.)
			if tempo<contato:
				return floori(lerpf(floorf(carga*7.),10.,tempo/contato))
			return clampi(10+floori((tempo-contato)*6./maxf(.001,duracao-contato)),0,15)
	return 0
