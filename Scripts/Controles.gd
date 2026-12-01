extends RefCounted

const ACOES := {
	"p1_esquerda": "Mover para a esquerda",
	"p1_direita": "Mover para a direita",
	"p1_pulo": "Pular",
	"p1_dash": "Dash",
	"ataque_1": "Ataque normal",
	"ataque_3": "Ataque forte",
	"bot_dash": "Acionar dash do bot",
	"pausar_partida": "Pausar / continuar",
}
const ARQUIVO := "user://controles.cfg"

static var _carregado := false


static func carregar() -> void:
	if _carregado:
		return
	_carregado = true
	var config := ConfigFile.new()
	if config.load(ARQUIVO) != OK:
		return
	for acao in ACOES:
		var codigo := int(config.get_value("teclado", acao, 0))
		if codigo > 0:
			atribuir(acao, codigo)


static func tecla(acao: String) -> int:
	for evento in InputMap.action_get_events(acao):
		if evento is InputEventKey:
			return evento.physical_keycode if evento.physical_keycode != 0 else evento.keycode
	return 0


static func atribuir(acao: String, codigo: int) -> void:
	for evento in InputMap.action_get_events(acao):
		if evento is InputEventKey:
			InputMap.action_erase_event(acao, evento)
	var nova := InputEventKey.new()
	nova.physical_keycode = codigo
	InputMap.action_add_event(acao, nova)
	if acao == "pausar_partida" and codigo != KEY_ENTER:
		var alternativa := InputEventKey.new()
		alternativa.physical_keycode = KEY_ENTER
		InputMap.action_add_event(acao, alternativa)


static func salvar() -> Error:
	var config := ConfigFile.new()
	for acao in ACOES:
		config.set_value("teclado", acao, tecla(acao))
	return config.save(ARQUIVO)


static func restaurar() -> Error:
	for acao in ACOES:
		for evento in InputMap.action_get_events(acao):
			if evento is InputEventKey:
				InputMap.action_erase_event(acao, evento)
		for evento in ProjectSettings.get_setting("input/" + acao)["events"]:
			if evento is InputEventKey:
				InputMap.action_add_event(acao, evento)
	return salvar()
