extends PanelContainer

signal voltar
signal alterado
var video

func iniciar(configuracao) -> void:
	video = configuracao
	%Modo.item_selected.connect(_modo)
	%Resolucao.item_selected.connect(_resolucao)
	%Voltar.pressed.connect(voltar.emit)
	_atualizar()

func _atualizar() -> void:
	%Modo.select(0 if video.tela_cheia else 1)
	%Resolucao.clear()
	for opcao in video.resolucoes():
		%Resolucao.add_item("%d × %d" % [opcao.x,opcao.y])
		var i: int = %Resolucao.item_count-1
		%Resolucao.set_item_metadata(i,opcao)
		if opcao == video.tamanho:
			%Resolucao.select(i)
	%Resolucao.disabled = video.tela_cheia
	%Dica.text = "A tela cheia usa a resolução do monitor." if video.tela_cheia else "A janela é centralizada no monitor."

func _modo(indice: int) -> void:
	video.tela_cheia = indice == 0
	video.aplicar()
	_atualizar()
	alterado.emit()

func _resolucao(indice: int) -> void:
	video.tamanho = %Resolucao.get_item_metadata(indice)
	video.aplicar()
	alterado.emit()
