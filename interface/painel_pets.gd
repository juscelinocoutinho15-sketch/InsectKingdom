extends VBoxContainer

const OURO := Color("ffcd76")
const VERDE := Color("8af3dc")
const CLARO := Color("e4d7f6")
var lab
var pets
var aba := 0
var retrato: TextureRect
# A base central da casca de gel está na linha 462 de cada quadro de 512 px.
const BASE_RETRATO := 462.0/512.0
var tempo_retrato := 0.0
func iniciar(origem: Node) -> void:
	lab = origem
	pets = lab.pets
	custom_minimum_size.x = 1160
	add_theme_constant_override("separation",16)

func _linha(pai: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation",16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	pai.add_child(h)
	return h

func _texto(pai: Control, texto: String, cor := CLARO, tamanho := 23) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",tamanho)
	l.add_theme_color_override("font_color",cor)
	pai.add_child(l)
	return l

func _botao(pai: Control, texto: String, acao: Callable, destaque := false, travado := false) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size.y = 58
	b.disabled = travado
	b.add_theme_color_override("font_disabled_color",Color("baaccb"))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if destaque and not travado:
		b.theme_type_variation = "Principal"
	if acao.is_valid():
		b.pressed.connect(acao)
	pai.add_child(b)
	return b

func _cartao(pai: Control, cor: Color, largura: int) -> VBoxContainer:
	var painel := PanelContainer.new()
	painel.custom_minimum_size.x = largura
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("1a102d").lerp(cor,0.065)
	estilo.border_color = Color(cor,0.52)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(24)
	estilo.set_content_margin_all(17)
	painel.add_theme_stylebox_override("panel",estilo)
	pai.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",11)
	painel.add_child(v)
	return v


func _imagem_pet(pai: Control, id: int, lado: int) -> TextureRect:
	var tela := _imagem(pai,pets.cores[id],pets.humores[id],lado)
	pets.Acessorios.aplicar(tela,pets.visual(id),pets.humores[id],lado)
	return tela

func _imagem(pai: Control, cor: int, humor: int, lado: int) -> TextureRect:
	var tela := TextureRect.new()
	tela.custom_minimum_size = Vector2(lado,lado)
	tela.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tela.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pets.pintar(tela,cor,humor)
	pai.add_child(tela)
	return tela

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if retrato:
		tempo_retrato += delta
		var t := tempo_retrato
		var ciclo := fposmod(t,6.7)
		var piscar := 1.0-smoothstep(0.025,0.125,minf(absf(ciclo-2.1),absf(ciclo-5.8)))
		var mat := retrato.material as ShaderMaterial
		mat.set_shader_parameter("piscar",piscar)
		mat.set_shader_parameter("olhar",Vector2(10*tanh(3*sin(t*1.5)),4*sin(t*2.2)))
		mat.set_shader_parameter("sorriso",6*sin(t*2.6))
		retrato.pivot_offset = retrato.size*Vector2(0.5,BASE_RETRATO)
		var visual: int = retrato.get_meta("visual",0)
		var tamanho := 0.88 if (visual&7) in [2,3,4] else 1.0
		if visual&8:
			tamanho = minf(tamanho,0.93)
		retrato.scale = tamanho*(Vector2.ONE+Vector2(-0.007,0.013)*sin(t*2.6))
