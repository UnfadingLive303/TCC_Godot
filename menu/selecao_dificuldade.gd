extends PopupPanel

const DificuldadePartida = preload("res://Scripts/DificuldadePartida.gd")

signal selecionada(nivel: DificuldadePartida.Nivel)

var _botoes: Array[Button] = []


func _ready() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("160830")
	estilo.border_color = Color("a768ff")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.set_content_margin_all(24.0)
	add_theme_stylebox_override("panel", estilo)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	add_child(coluna)

	var titulo := Label.new()
	titulo.text = "DIFICULDADE DO BOT"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.add_theme_color_override("font_color", Color("ffc420"))
	coluna.add_child(titulo)

	_adicionar_opcao(coluna, "Fácil", DificuldadePartida.Nivel.FACIL)
	_adicionar_opcao(coluna, "Médio", DificuldadePartida.Nivel.MEDIO)
	_adicionar_opcao(coluna, "Difícil", DificuldadePartida.Nivel.DIFICIL)

	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.custom_minimum_size.y = 36
	voltar.pressed.connect(hide)
	coluna.add_child(voltar)


func abrir() -> void:
	popup_centered(Vector2i(380, 282))
	_botoes[DificuldadePartida.nivel].grab_focus()


func _adicionar_opcao(coluna: VBoxContainer, texto: String, nivel: DificuldadePartida.Nivel) -> void:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size.y = 44
	botao.add_theme_font_size_override("font_size", 21)
	botao.pressed.connect(selecionada.emit.bind(nivel))
	coluna.add_child(botao)
	_botoes.append(botao)
