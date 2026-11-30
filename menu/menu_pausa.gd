extends CanvasLayer

const CAMINHO_MENU := "res://Scenes/menu_principal.tscn"

var _continuar: Button
var _saindo := false


func _ready() -> void:
	hide()

	var sombra := ColorRect.new()
	sombra.color = Color(0.035, 0.018, 0.085, 0.68)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sombra)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sombra.add_child(centro)

	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("160830")
	estilo.border_color = Color("a768ff")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.set_content_margin_all(26.0)
	painel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.custom_minimum_size.x = 280
	coluna.add_theme_constant_override("separation", 18)
	painel.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "JOGO PAUSADO"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", Color("ffc420"))
	coluna.add_child(titulo)

	_continuar = _criar_botao(coluna, "Continuar", _retomar)
	_criar_botao(coluna, "Menu principal", _voltar_ao_menu)


func _criar_botao(coluna: VBoxContainer, texto: String, acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size.y = 48
	botao.add_theme_font_size_override("font_size", 22)
	botao.pressed.connect(acao)
	coluna.add_child(botao)
	return botao


func _input(evento: InputEvent) -> void:
	if not evento is InputEventKey or not evento.pressed or evento.echo or evento.keycode != KEY_ESCAPE:
		return

	var arvore := get_tree()
	if _saindo:
		get_viewport().set_input_as_handled()
		return
	elif visible:
		_retomar()
	elif not arvore.paused and not get_node("../GerenciadorRespawn").partida_encerrada \
			and not get_node("../GerenciadorPartida").encerrada:
		arvore.paused = true
		show()
		_continuar.grab_focus()
	else:
		return
	get_viewport().set_input_as_handled()


func _retomar() -> void:
	if _saindo:
		return
	hide()
	get_tree().paused = false


func _voltar_ao_menu() -> void:
	if _saindo:
		return

	_saindo = true
	var transicao := TransicaoCena.new()
	get_tree().root.add_child(transicao)
	transicao.iniciar(CAMINHO_MENU, "VOLTANDO AO MENU")
