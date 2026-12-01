extends CanvasLayer

const Controles = preload("res://Scripts/Controles.gd")
const Configuracoes = preload("res://menu/configuracoes.gd")

const CAMINHO_MENU := "res://Scenes/menu_principal.tscn"

var _continuar: Button
var _config := Configuracoes.new()
var _saindo := false


func _ready() -> void:
	Controles.carregar()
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
	var botao_config := _criar_botao(coluna, "Configurações", _config.abrir)
	_criar_botao(coluna, "Menu principal", _voltar_ao_menu)
	_config.dificuldade_alterada.connect(_atualizar_bot)
	_config.treino_alterado.connect(get_node("../GerenciadorRespawn").aplicar_modo_treino)
	_config.vidas_alteradas.connect(get_node("../GerenciadorRespawn").aplicar_limite_vidas)
	_config.popup_hide.connect(func() -> void:
		if visible and not _saindo and botao_config.is_inside_tree():
			botao_config.grab_focus())
	add_child(_config)


func _atualizar_bot() -> void:
	var bot := get_tree().get_first_node_in_group("bot")
	if is_instance_valid(bot):
		bot.get_node("IA").aplicar_dificuldade()


func _criar_botao(coluna: VBoxContainer, texto: String, acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size.y = 48
	botao.add_theme_font_size_override("font_size", 22)
	botao.pressed.connect(acao)
	coluna.add_child(botao)
	return botao


func _input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("pausar_partida"):
		return

	var arvore := get_tree()
	if _saindo:
		get_viewport().set_input_as_handled()
		return
	elif _config.visible:
		return
	elif visible:
		# No menu aberto, Enter confirma o botão que está com foco.
		if evento is InputEventKey and (evento.physical_keycode == KEY_ENTER or evento.keycode == KEY_ENTER):
			return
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
	if _saindo or _config.visible:
		return
	hide()
	get_tree().paused = false


func _voltar_ao_menu() -> void:
	if _saindo or _config.visible:
		return

	_saindo = true
	var transicao := TransicaoCena.new()
	get_tree().root.add_child(transicao)
	transicao.iniciar(CAMINHO_MENU, "VOLTANDO AO MENU")
