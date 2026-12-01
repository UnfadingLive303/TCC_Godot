extends RefCounted

enum Treino { DESLIGADO, BOT_PARADO, BOT_ESQUIVA, BOT_NORMAL }

static var treino: Treino = Treino.DESLIGADO
static var vidas_por_partida: int = 3
