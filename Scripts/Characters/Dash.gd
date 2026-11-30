extends RefCounted

const VELOCIDADE := 850.0
const DURACAO := 0.14
const RECARGA := 0.65

var direcao := 1.0
var tempo_ativo := 0.0
var tempo_recarga := 0.0


func atualizar(delta: float) -> void:
	tempo_ativo = maxf(tempo_ativo - delta, 0.0)
	tempo_recarga = maxf(tempo_recarga - delta, 0.0)


func iniciar(sentido: float) -> bool:
	if tempo_recarga > 0.0 or is_zero_approx(sentido):
		return false
	direcao = signf(sentido)
	tempo_ativo = DURACAO
	tempo_recarga = RECARGA
	return true


func cancelar() -> void:
	tempo_ativo = 0.0
