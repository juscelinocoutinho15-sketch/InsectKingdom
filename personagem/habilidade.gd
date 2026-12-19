class_name HabilidadeCombate
extends Resource
## Parâmetros editáveis de uma ação de combate.

@export var id: StringName
@export_range(0, 200) var dano := 20
@export_range(0, 200) var dano_max := 80
@export_range(0, 600) var alcance := 117.0
@export_range(0, 600) var alcance_max := 225.0
@export_range(0, 180) var meia_abertura := 63.0
@export_range(0.05, 3.0, 0.01) var duracao := 0.5
@export_range(0, 3.0, 0.01) var contato_inicio := 0.14
@export_range(0, 3.0, 0.01) var contato_fim := 0.29
@export_range(0, 600) var deslocamento := 0.0
@export_range(0, 3.0, 0.01) var movimento_inicio := 0.0
@export_range(0, 3.0, 0.01) var movimento_fim := 0.29
@export_range(0.1, 3.0, 0.01) var carga_max := 1.2
@export_range(0, 4.0, 0.01) var recarga := 0.0
@export_range(0, 2.0, 0.01) var recuperacao_erro := 0.0
@export_range(0, 3.0, 0.01) var cancelar_desde := 0.35
@export_range(0, 300) var empurrao := 45.0
@export_range(0, 1.0, 0.01) var atordoamento := 0.12
@export_range(0, 100) var custo_guarda := 18.0
@export_range(0, 0.5, 0.01) var janela_perfeita := 0.08
@export_range(0, 100) var guarda_max := 100.0
@export_range(0, 100) var recuperacao_guarda := 22.0
@export_range(0, 1, 0.01) var reducao_bloqueio := 0.7
