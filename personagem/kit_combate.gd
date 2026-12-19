class_name KitCombate
extends Resource

const Habilidade := preload("res://personagem/habilidade.gd")
@export var golpe: Habilidade
@export var varrida: Habilidade
@export var estocada: Habilidade
@export var investida: Habilidade
@export var esquiva: Habilidade
@export var casco: Habilidade
@export var impacto: Habilidade

func obter(id: String) -> Habilidade:
	match id:
		"golpe": return golpe
		"varrida": return varrida
		"estocada": return estocada
		"investida": return investida
		"esquiva": return esquiva
		"casco": return casco
		"impacto": return impacto
	return null
