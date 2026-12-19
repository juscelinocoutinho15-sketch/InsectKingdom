extends RefCounted

# Compartilha a consulta de grupo entre ataques no mesmo quadro de física.
static var _quadro := -1
static var _arvore := 0
static var _alvos: Array[Node] = []

static func registrar(alvo: Node) -> void:
	alvo.add_to_group("alvos")
	_quadro = -1

static func listar(arvore: SceneTree) -> Array[Node]:
	var quadro := Engine.get_physics_frames()
	if _quadro != quadro or _arvore != arvore.get_instance_id():
		_quadro = quadro
		_arvore = arvore.get_instance_id()
		_alvos = arvore.get_nodes_in_group("alvos")
	return _alvos
