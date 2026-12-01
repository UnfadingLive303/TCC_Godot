
extends Node

const Dash = preload("res://Scripts/Characters/Dash.gd")
const DificuldadePartida = preload("res://Scripts/DificuldadePartida.gd")
const OpcoesPartida = preload("res://Scripts/OpcoesPartida.gd")

enum Estado {
	PERSEGUIR,
	COMBATER,
	ESQUIVAR,
	REPOSICIONAR
}

@export_group("Alvo")
@export var alvo: CharacterBody2D

@export_group("Distâncias")
@export var distancia_ataque: float = 110.0
@export var distancia_minima: float = 40.0
@export var distancia_esquiva: float = 150.0
@export var distancia_pulo: float = 75.0

@export_group("Plataforma")
@export var margem_borda: float = 8.0
@export var alcance_descida_respawn: float = 240.0

@export_group("Decisões")
@export var intervalo_decisao_minimo: float = 0.05
@export var intervalo_decisao_maximo: float = 0.10
@export_range(0.0, 1.0) var chance_esquivar: float = 0.75
@export_range(0.0, 1.0) var chance_atacar: float = 0.95

@export_group("Pulos")
@export var intervalo_pulo_minimo: float = 0.5
@export var intervalo_pulo_maximo: float = 0.9
@export_range(0.0, 1.0) var chance_pulo_esquiva: float = 0.40

@export_group("Ataques")
@export var alcance_vertical: float = 90.0

var personagem: CharacterBody2D
var sistema_ataque: Node2D
var ataque_jogador: Node2D

var estado: Estado = Estado.PERSEGUIR
var modo_treino: OpcoesPartida.Treino = OpcoesPartida.Treino.DESLIGADO

var tempo_decisao: float = 0.0
var tempo_pulo: float = 0.0
var tempo_busca: float = 0.0
var reagiu_ao_golpe: bool = false
var _ajustes_base: Dictionary
var _velocidade_base: float
var _intervalo_ataque_base: float
var _intervalo_forte_base: float


func _ready() -> void:
	randomize()

	personagem = get_parent() as CharacterBody2D

	if personagem == null:
		push_error("BOT IA: IA precisa ser filha de Bot!")
		return

	sistema_ataque = personagem.get_node_or_null("AtaqueBot")

	if sistema_ataque == null:
		push_error("BOT IA: AtaqueBot não encontrado!")
		return

	buscar_jogador()
	_ajustes_base = {
		"intervalo_decisao_minimo": intervalo_decisao_minimo,
		"intervalo_decisao_maximo": intervalo_decisao_maximo,
		"chance_esquivar": chance_esquivar,
		"chance_atacar": chance_atacar,
		"chance_pulo_esquiva": chance_pulo_esquiva,
		"intervalo_pulo_minimo": intervalo_pulo_minimo,
		"intervalo_pulo_maximo": intervalo_pulo_maximo,
	}
	_velocidade_base = personagem.velocidade
	_intervalo_ataque_base = sistema_ataque.intervalo_ataque
	_intervalo_forte_base = sistema_ataque.intervalo_ataque_forte
	aplicar_dificuldade()


func aplicar_dificuldade() -> void:
	if _ajustes_base.is_empty():
		return

	for propriedade in _ajustes_base:
		set(propriedade, _ajustes_base[propriedade])
	personagem.velocidade = _velocidade_base
	sistema_ataque.intervalo_ataque = _intervalo_ataque_base
	sistema_ataque.intervalo_ataque_forte = _intervalo_forte_base
	tempo_decisao = 0.0

	match DificuldadePartida.nivel:
		DificuldadePartida.Nivel.FACIL:
			intervalo_decisao_minimo = 0.23
			intervalo_decisao_maximo = 0.40
			chance_esquivar = 0.25
			chance_atacar = 0.60
			chance_pulo_esquiva = 0.15
		DificuldadePartida.Nivel.DIFICIL:
			intervalo_decisao_minimo = 0.015
			intervalo_decisao_maximo = 0.035
			chance_esquivar = 0.97
			chance_atacar = 1.0
			intervalo_pulo_minimo = 0.30
			intervalo_pulo_maximo = 0.60
			personagem.velocidade *= 1.12
			sistema_ataque.intervalo_ataque *= 0.76
			sistema_ataque.intervalo_ataque_forte *= 0.85


func definir_modo_treino(modo: OpcoesPartida.Treino) -> void:
	if modo == modo_treino:
		return
	modo_treino = modo
	tempo_decisao = 0.0
	reagiu_ao_golpe = false
	if not is_instance_valid(personagem):
		return
	if modo == OpcoesPartida.Treino.BOT_PARADO or modo == OpcoesPartida.Treino.BOT_ESQUIVA:
		personagem.definir_direcao(0.0)
		personagem.pulo_solicitado = false
		personagem.dash.cancelar()
		if is_instance_valid(sistema_ataque):
			sistema_ataque.cancelar_ataque()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(personagem) or not is_instance_valid(sistema_ataque):
		return

	tempo_decisao = maxf(tempo_decisao - delta, 0.0)
	tempo_pulo = maxf(tempo_pulo - delta, 0.0)
	tempo_busca = maxf(tempo_busca - delta, 0.0)

	if personagem.tempo_knockback > 0.0:
		return

	if modo_treino == OpcoesPartida.Treino.BOT_PARADO:
		personagem.definir_direcao(0.0)
		return

	if sistema_ataque.preparando_ataque_forte:
		personagem.definir_direcao(0.0)
		return

	if personagem.dash.tempo_ativo > 0.0:
		if not tem_chao_adiante(personagem.dash.direcao, Dash.VELOCIDADE * delta):
			personagem.dash.cancelar()
		return

	if Input.is_action_just_pressed("bot_dash"):
		var direcao: float = personagem.direcao_movimento
		if is_zero_approx(direcao):
			var sprite := personagem.get_node_or_null("Sprite2D") as Sprite2D
			direcao = -1.0 if sprite != null and sprite.flip_h else 1.0
		if tentar_dash(direcao):
			return

	if not is_instance_valid(alvo):
		if tempo_busca <= 0.0:
			buscar_jogador()
			tempo_busca = 0.35

		personagem.definir_direcao(0.0)
		return

	atualizar_direcao()

	var jogador_atacando := verificar_ataque_jogador()
	if not jogador_atacando:
		if reagiu_ao_golpe:
			tempo_decisao = 0.0
		reagiu_ao_golpe = false

	if tempo_decisao <= 0.0:
		analisar_situacao(jogador_atacando)

	frear_na_borda(delta)


func frear_na_borda(delta: float) -> void:
	var direcao: float = personagem.direcao_movimento
	if is_zero_approx(direcao):
		return

	if not tem_chao_adiante(direcao, personagem.velocidade * delta):
		personagem.definir_direcao(0.0)
		personagem.pulo_solicitado = false


func tentar_dash(direcao: float) -> bool:
	if is_zero_approx(direcao) or personagem.dash.tempo_recarga > 0.0:
		return false
	if not tem_chao_adiante(direcao, Dash.VELOCIDADE * Dash.DURACAO):
		return false

	personagem.dash.iniciar(direcao)
	personagem.definir_direcao(0.0)
	personagem.pulo_solicitado = false
	tempo_decisao = 0.0
	return true


func tem_chao_adiante(direcao: float, deslocamento: float) -> bool:
	# Sonda além do pé, na direção do próximo passo.
	var limites := limites_colisao(personagem)
	var alcance := limites.size.x * 0.5 + margem_borda + deslocamento
	var inicio := Vector2(limites.get_center().x + direcao * alcance, limites.end.y - 4.0)
	var profundidade := 18.0
	if esta_na_plataforma_respawn():
		profundidade = alcance_descida_respawn
	elif not personagem.is_on_floor():
		var gravidade: float = maxf(personagem.gravidade, 1.0)
		profundidade += personagem.forca_pulo * personagem.forca_pulo / (2.0 * gravidade)

	return not sondar_chao(inicio, profundidade).is_empty()


func esta_na_plataforma_respawn() -> bool:
	if not is_instance_valid(personagem) or not personagem.is_on_floor():
		return false

	for i in personagem.get_slide_collision_count():
		var contato := personagem.get_slide_collision(i)
		if contato.get_normal().dot(personagem.up_direction) >= cos(personagem.floor_max_angle):
			var apoio_contato := contato.get_collider() as Node
			return is_instance_valid(apoio_contato) and apoio_contato.is_in_group("plataforma_respawn")

	var limites := limites_colisao(personagem)
	# Com o encaixe no chão, o corpo pode ter apoio só em um dos pés.
	for x in [limites.get_center().x, limites.position.x + 1.0, limites.end.x - 1.0]:
		var chao := sondar_chao(Vector2(x, limites.end.y - 4.0), 10.0)
		var apoio := chao.get("collider") as Node
		if is_instance_valid(apoio):
			return apoio.is_in_group("plataforma_respawn")
	return false


func sondar_chao(inicio: Vector2, profundidade: float) -> Dictionary:
	var ignorar: Array[RID] = [personagem.get_rid()]
	if is_instance_valid(alvo):
		ignorar.append(alvo.get_rid())
	var sonda := PhysicsRayQueryParameters2D.create(
		inicio, inicio + Vector2.DOWN * profundidade,
		personagem.collision_mask, ignorar
	)
	return personagem.get_world_2d().direct_space_state.intersect_ray(sonda)


func buscar_jogador() -> void:
	var encontrado = get_tree().get_first_node_in_group("jogador")

	if encontrado is CharacterBody2D:
		alvo = encontrado
		print("BOT IA: Jogador encontrado!")


func atualizar_direcao() -> void:
	var sprite = personagem.get_node_or_null("Sprite2D")

	if sprite == null:
		return

	sprite.flip_h = (
		alvo.global_position.x < personagem.global_position.x
	)


func analisar_situacao(jogador_atacando: bool) -> void:
	var diferenca_x: float = (
		alvo.global_position.x - personagem.global_position.x
	)

	var diferenca_y: float = (
		personagem.global_position.y - alvo.global_position.y
	)

	var distancia_x: float = absf(diferenca_x)
	var distancia_y: float = absf(diferenca_y)

	var direcao: float = signf(diferenca_x)

	# Reage uma vez por golpe e só quando a hitbox ameaça o bot.
	if (
		jogador_atacando
		and not reagiu_ao_golpe
		and distancia_x <= distancia_esquiva
		and distancia_y <= alcance_vertical
		and limites_colisao(ataque_jogador.hitbox).intersects(
			limites_colisao(personagem).grow(8.0)
		)
	):
		reagiu_ao_golpe = true
		if modo_treino == OpcoesPartida.Treino.BOT_ESQUIVA or randf() <= chance_esquivar:
			esquivar(direcao)
			return

	if modo_treino == OpcoesPartida.Treino.BOT_ESQUIVA:
		personagem.definir_direcao(0.0)
		return

	# Persegue o jogador quando ele está em uma plataforma superior.
	if diferenca_y > distancia_pulo:
		perseguir(direcao)
		tentar_pular()
		return

	var deslocamento := Vector2(sistema_ataque.distancia_hitbox, 0.0)
	if direcao < 0.0:
		deslocamento.x *= -1.0
	var limites_golpe := limites_colisao(sistema_ataque.hitbox)
	limites_golpe.position += personagem.to_global(deslocamento) - sistema_ataque.hitbox.global_position
	if distancia_x > distancia_ataque or not limites_golpe.intersects(limites_colisao(alvo)):
		if DificuldadePartida.nivel == DificuldadePartida.Nivel.DIFICIL \
				and distancia_x > 175.0 and distancia_y < 30.0 and personagem.is_on_floor() \
				and not jogador_atacando and not sistema_ataque.atacando and tentar_dash(direcao):
			return
		perseguir(direcao)
		return

	var em_recarga: bool = sistema_ataque.tempo_restante > 0.0
	if em_recarga and not sistema_ataque.atacando and distancia_x < distancia_minima:
		reposicionar(direcao)
		return

	var contra_ataque: bool = DificuldadePartida.nivel != DificuldadePartida.Nivel.FACIL \
		and not jogador_atacando and is_instance_valid(ataque_jogador) and ataque_jogador.tempo_restante > 0.0
	combater(not em_recarga and not sistema_ataque.atacando, contra_ataque)


func limites_colisao(corpo: Node2D) -> Rect2:
	for filho in corpo.get_children():
		if filho is CollisionShape2D and filho.shape != null:
			return filho.global_transform * filho.shape.get_rect()
	return Rect2()


func verificar_ataque_jogador() -> bool:
	if not is_instance_valid(alvo):
		return false

	ataque_jogador = alvo.get_node_or_null("AtaquePlayer")

	if ataque_jogador == null:
		return false

	return ataque_jogador.atacando


func perseguir(direcao: float) -> void:
	estado = Estado.PERSEGUIR

	personagem.definir_direcao(direcao)

	tempo_decisao = randf_range(
		intervalo_decisao_minimo,
		intervalo_decisao_maximo
	)


func combater(pode_atacar: bool, contra_ataque: bool) -> void:
	estado = Estado.COMBATER

	personagem.definir_direcao(0.0)

	if pode_atacar and (contra_ataque or randf() <= chance_atacar):
		iniciar_ataque(contra_ataque)

	tempo_decisao = randf_range(intervalo_decisao_minimo, intervalo_decisao_maximo)


func esquivar(direcao: float) -> void:
	estado = Estado.ESQUIVAR

	if DificuldadePartida.nivel != DificuldadePartida.Nivel.FACIL and tentar_dash(-direcao):
		return

	personagem.definir_direcao(-direcao)

	if (
		personagem.is_on_floor()
		and randf() <= chance_pulo_esquiva
	):
		tentar_pular()

	tempo_decisao = randf_range(0.10, 0.16)

	print("BOT IA: Esquivando do ataque!")


func reposicionar(direcao: float) -> void:
	estado = Estado.REPOSICIONAR

	personagem.definir_direcao(-direcao)

	tempo_decisao = randf_range(intervalo_decisao_minimo, intervalo_decisao_maximo)


func tentar_pular() -> void:
	if tempo_pulo > 0.0:
		return

	if not personagem.is_on_floor():
		return

	personagem.solicitar_pulo()

	tempo_pulo = randf_range(
		intervalo_pulo_minimo,
		intervalo_pulo_maximo
	)


func iniciar_ataque(contra_ataque: bool) -> void:
	var sorteio: int = randi_range(1, 100)
	var tipo: int

	if contra_ataque:
		tipo = 3
		# Usa o golpe imediato se a recarga do jogador terminar antes da preparação.
		if DificuldadePartida.nivel == DificuldadePartida.Nivel.DIFICIL \
				and ataque_jogador.tempo_restante < sistema_ataque.preparacao_ataque_forte:
			tipo = 2
	elif sorteio <= (75 if DificuldadePartida.nivel == DificuldadePartida.Nivel.FACIL else 45):
		tipo = 1
	elif sorteio <= (95 if DificuldadePartida.nivel == DificuldadePartida.Nivel.FACIL else 85):
		tipo = 2
	else:
		tipo = 3

	sistema_ataque.executar_ataque(tipo)

	print("BOT IA: Executando ataque ", tipo)
