extends PopupPanel

signal dificuldade_alterada
signal treino_alterado(modo: OpcoesPartida.Treino)
signal vidas_alteradas(quantidade: int)

const Controles = preload("res://Scripts/Controles.gd")
const DificuldadePartida = preload("res://Scripts/DificuldadePartida.gd")
const OpcoesPartida = preload("res://Scripts/OpcoesPartida.gd")
const RESOLUCOES := [
	Vector2i(960, 540),
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]

var _tela_cheia: CheckButton
var _resolucao: OptionButton
var _dificuldade: OptionButton
var _treino: OptionButton
var _vidas: OptionButton
var _aviso_partida: Label
var _abas: TabContainer
var _aviso: Label
var _botoes: Dictionary[String, Button] = {}
var _capturando := ""


func _ready() -> void:
	Controles.carregar()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("160830")
	estilo.border_color = Color("a768ff")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.set_content_margin_all(24.0)
	add_theme_stylebox_override("panel", estilo)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	add_child(coluna)

	var titulo := Label.new()
	titulo.text = "CONFIGURAÇÕES"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.add_theme_color_override("font_color", Color("ffc420"))
	coluna.add_child(titulo)

	_abas = TabContainer.new()
	_abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(_abas)

	var geral := VBoxContainer.new()
	geral.name = "Geral"
	_abas.add_child(geral)
	_criar_dificuldade(geral)
	_criar_opcoes_partida(geral)
	_criar_controles()

	var video := VBoxContainer.new()
	video.name = "Vídeo"
	_abas.add_child(video)
	_tela_cheia = CheckButton.new()
	_tela_cheia.text = "Tela cheia"
	_tela_cheia.toggled.connect(_ajustar_tela_cheia)
	video.add_child(_tela_cheia)
	_criar_resolucao(video)
	_abas.tab_changed.connect(func(_aba: int) -> void: _cancelar_captura())
	popup_hide.connect(_cancelar_captura)

	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.custom_minimum_size.y = 42
	voltar.pressed.connect(hide)
	coluna.add_child(voltar)


func abrir() -> void:
	var janela := get_tree().root
	var modo := janela.mode
	_tela_cheia.set_pressed_no_signal(
		modo == Window.MODE_FULLSCREEN or modo == Window.MODE_EXCLUSIVE_FULLSCREEN
	)
	var indice := RESOLUCOES.find(janela.size)
	if modo == Window.MODE_WINDOWED and indice != -1:
		_resolucao.select(indice)
	_dificuldade.select(_dificuldade.get_item_index(DificuldadePartida.nivel))
	_treino.select(_treino.get_item_index(OpcoesPartida.treino))
	_vidas.select(_vidas.get_item_index(OpcoesPartida.vidas_por_partida))
	_aviso_partida.text = "No modo treino, as vidas são infinitas."
	_abas.current_tab = 0
	popup_centered(Vector2i(465, 505))
	_dificuldade.grab_focus()


func _criar_resolucao(video: VBoxContainer) -> void:
	var rotulo := Label.new()
	rotulo.text = "Resolução da janela"
	video.add_child(rotulo)

	_resolucao = OptionButton.new()
	_resolucao.allow_reselect = true
	for tamanho: Vector2i in RESOLUCOES:
		_resolucao.add_item("%d × %d" % [tamanho.x, tamanho.y])
	_resolucao.select(1)
	_resolucao.item_selected.connect(_ajustar_resolucao)
	video.add_child(_resolucao)

	if OS.has_feature("web"):
		_resolucao.disabled = true
		var aviso := Label.new()
		aviso.text = "No navegador, o tamanho acompanha a área do jogo."
		aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		video.add_child(aviso)


func _ajustar_resolucao(indice: int) -> void:
	var janela := get_tree().root
	janela.mode = Window.MODE_WINDOWED
	janela.size = RESOLUCOES[indice]
	_tela_cheia.set_pressed_no_signal(false)


func _criar_dificuldade(geral: VBoxContainer) -> void:
	var rotulo := Label.new()
	rotulo.text = "Dificuldade do bot"
	geral.add_child(rotulo)

	_dificuldade = OptionButton.new()
	_dificuldade.add_item("Fácil", DificuldadePartida.Nivel.FACIL)
	_dificuldade.add_item("Médio", DificuldadePartida.Nivel.MEDIO)
	_dificuldade.add_item("Difícil", DificuldadePartida.Nivel.DIFICIL)
	_dificuldade.item_selected.connect(_ajustar_dificuldade)
	geral.add_child(_dificuldade)


func _ajustar_dificuldade(indice: int) -> void:
	var nivel := _dificuldade.get_item_id(indice) as DificuldadePartida.Nivel
	if nivel != DificuldadePartida.nivel:
		DificuldadePartida.nivel = nivel
		dificuldade_alterada.emit()


func _criar_opcoes_partida(geral: VBoxContainer) -> void:
	var rotulo_treino := Label.new()
	rotulo_treino.text = "Modo treino"
	geral.add_child(rotulo_treino)
	_treino = OptionButton.new()
	_treino.add_item("Desligado", OpcoesPartida.Treino.DESLIGADO)
	_treino.add_item("Bot parado", OpcoesPartida.Treino.BOT_PARADO)
	_treino.add_item("Bot só esquiva", OpcoesPartida.Treino.BOT_ESQUIVA)
	_treino.add_item("Bot luta normalmente", OpcoesPartida.Treino.BOT_NORMAL)
	_treino.item_selected.connect(func(indice: int) -> void:
		OpcoesPartida.treino = _treino.get_item_id(indice) as OpcoesPartida.Treino
		treino_alterado.emit(OpcoesPartida.treino))
	geral.add_child(_treino)

	var rotulo_vidas := Label.new()
	rotulo_vidas.text = "Vidas por partida"
	geral.add_child(rotulo_vidas)
	_vidas = OptionButton.new()
	for quantidade in [1, 3, 5]:
		_vidas.add_item(str(quantidade), quantidade)
	_vidas.item_selected.connect(func(indice: int) -> void:
		OpcoesPartida.vidas_por_partida = _vidas.get_item_id(indice)
		vidas_alteradas.emit(OpcoesPartida.vidas_por_partida))
	geral.add_child(_vidas)

	_aviso_partida = Label.new()
	_aviso_partida.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	geral.add_child(_aviso_partida)


func _criar_controles() -> void:
	var aba := VBoxContainer.new()
	aba.name = "Controles"
	aba.add_theme_constant_override("separation", 5)
	_abas.add_child(aba)

	for acao: String in Controles.ACOES:
		var linha := HBoxContainer.new()
		aba.add_child(linha)
		var rotulo := Label.new()
		rotulo.text = Controles.ACOES[acao]
		rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(rotulo)
		var botao := Button.new()
		botao.custom_minimum_size = Vector2(145, 28)
		botao.pressed.connect(_capturar.bind(acao))
		linha.add_child(botao)
		_botoes[acao] = botao

	_aviso = Label.new()
	_aviso.custom_minimum_size.y = 34
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aba.add_child(_aviso)
	var restaurar := Button.new()
	restaurar.text = "Restaurar teclas padrão"
	restaurar.pressed.connect(_restaurar_controles)
	aba.add_child(restaurar)
	_cancelar_captura()


func _capturar(acao: String) -> void:
	_cancelar_captura()
	_capturando = acao
	_botoes[acao].text = "Pressione uma tecla"
	_aviso.text = "Esc cancela a escolha."


func _input(evento: InputEvent) -> void:
	if _capturando.is_empty() or not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	set_input_as_handled()
	var codigo: int = evento.physical_keycode if evento.physical_keycode != 0 else evento.keycode
	if codigo == KEY_ESCAPE:
		_cancelar_captura()
		return
	if codigo == 0:
		return
	if codigo == KEY_ENTER:
		_aviso.text = "Enter já é um atalho de pausa. Escolha outra tecla ou pressione Esc."
		return
	for acao: String in Controles.ACOES:
		if acao != _capturando and Controles.tecla(acao) == codigo:
			_aviso.text = "Tecla em uso por %s. Escolha outra ou pressione Esc." % Controles.ACOES[acao]
			return
	Controles.atribuir(_capturando, codigo)
	_cancelar_captura()
	_informar_resultado(Controles.salvar())


func _cancelar_captura() -> void:
	_capturando = ""
	_aviso.text = "Selecione uma ação para trocar a tecla."
	for acao: String in _botoes:
		_botoes[acao].text = OS.get_keycode_string(Controles.tecla(acao))
		if acao == "pausar_partida" and Controles.tecla(acao) != KEY_ENTER:
			_botoes[acao].text += " / Enter"


func _restaurar_controles() -> void:
	var resultado := Controles.restaurar()
	_cancelar_captura()
	_informar_resultado(resultado)


func _informar_resultado(resultado: Error) -> void:
	_aviso.text = "Controles salvos." if resultado == OK else "Controles alterados para esta sessão."


func _ajustar_tela_cheia(ativada: bool) -> void:
	get_tree().root.mode = Window.MODE_FULLSCREEN if ativada else Window.MODE_WINDOWED
