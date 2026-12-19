extends SceneTree

# Executar com --script res://ferramentas/qualidade/ampliar_fundos.gd -- --aplicar.
# As pinturas originais ficam em _arquivo/arte/fase5.
const ORIGEM := "res://_arquivo/arte/fase5/"
const ARQUIVOS := {
	"clareira_pintada.png": "res://arte/clareira_pintada.png",
	"estufa_pintada.png": "res://arte/estufa_pintada.png",
	"terrario_livre.png": "res://arte/terrario_livre_2x.png",
}

func _initialize() -> void:
	if not "--aplicar" in OS.get_cmdline_user_args():
		printerr("Use -- --aplicar para gerar os fundos a partir dos originais arquivados.")
		quit(1)
		return
	for nome: String in ARQUIVOS:
		var imagem := Image.load_from_file(ORIGEM + nome)
		if imagem == null or imagem.is_empty():
			printerr("Não foi possível ler ", nome)
			quit(1)
			return
		imagem.resize(imagem.get_width() * 2, imagem.get_height() * 2, Image.INTERPOLATE_LANCZOS)
		var erro := imagem.save_png(ARQUIVOS[nome])
		if erro != OK:
			printerr("Não foi possível gravar ", nome, " ", erro)
			quit(1)
			return
		print(nome, " ", imagem.get_size(), " → ", ARQUIVOS[nome])
	quit()
