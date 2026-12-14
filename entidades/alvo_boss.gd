extends Alvo
class_name AlvoBoss

@export var vida_maxima: int = 3
@export var ordem_tanques: PackedInt32Array = [3, 2, 1, 4]
@export var alcance_patrulha: float = 300.0
@export var alcance_sensor_max: float = 650.0
@export var distancia_ativacao: float = 450.0
@export var multiplicador_suspeita_patrulha: float = 1.0
@export var multiplicador_suspeita_parado: float = 2.0
@export var tempo_parado: float = 2.2
@export var bonus_velocidade_por_dano: float = 0.35
@export var velocidade_invulneravel: float = 520.0 # bem mais rápido que o jogador
@export var amplitude_flutuar: float = 16.0 # quantos pixels ele sobe a partir da altura normal
@export var velocidade_flutuar: float = 3.5 # rapidez da flutuação

var vida_atual: int = 3
var desmaiado: bool = false
var invulneravel: bool = false
var tempo_glitch: float = 0.0
var tempo_flutuar: float = 0.0
var sprite_y_inicial: float = 0.0
var deslocamento_flutuar: float = 0.0
var parado_olhando: bool = false
var virou_na_parada: bool = false
var direcao_antes_parada: float = 1.0
var sensor_liberado: bool = false
var sensor_grande_ativo: bool = false
var alerta_por_suspeita: bool = false
var jogador_ref: Node2D = null

var tanques_ordenados: Array[Node2D] = []
var indice_rota: int = 0
var destino_forcado_idx: int = -1


func _ready() -> void:
	super._ready()
	sprite_y_inicial = sprite_alvo.position.y
	vida_atual = vida_maxima
	e_alvo_correto = true
	lbl_distraido.visible = false
	if sprite_alvo.sprite_frames and sprite_alvo.sprite_frames.has_animation("walking"):
		sprite_alvo.play("walking")
	call_deferred("_carregar_tanques")
	queue_redraw()


func _carregar_tanques() -> void:
	tanques_ordenados.clear()
	for t in get_tree().get_nodes_in_group("armarios"):
		if t is Node2D:
			tanques_ordenados.append(t)
	tanques_ordenados.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.position.x < b.position.x
	)


func _encontrar_jogador() -> void:
	if jogador_ref:
		return
	var cena := get_tree().current_scene
	if cena:
		jogador_ref = cena.find_child("Jogador", true, false) as Node2D


func obter_velocidade_atual() -> float:
	if invulneravel:
		return velocidade_invulneravel
	var danos_levados := vida_maxima - vida_atual
	return velocidade * (1.0 + danos_levados * bonus_velocidade_por_dano)


func obter_tempo_parado_atual() -> float:
	var danos_levados := vida_maxima - vida_atual
	return maxf(1.2, tempo_parado - danos_levados * 0.35)


func esta_em_alerta() -> bool:
	return sensor_grande_ativo or alerta_por_suspeita


func obter_alcance_atual() -> float:
	return alcance_sensor_max if esta_em_alerta() else alcance_patrulha


func obter_multiplicador_suspeita() -> float:
	return multiplicador_suspeita_parado if esta_em_alerta() else multiplicador_suspeita_patrulha


func _atualizar_efeito_glitch(dt: float) -> void:
	if invulneravel:
		tempo_glitch += dt
		# Pisca rápido entre dourado/ciano/branco estourado (efeito God Mode + falha)
		var fase := int(tempo_glitch * 24.0) % 4
		match fase:
			0:
				sprite_alvo.modulate = Color(1.8, 1.6, 0.4, 1.0) # dourado brilhante
			1:
				sprite_alvo.modulate = Color(0.5, 1.8, 2.0, 0.65) # ciano glitch
			2:
				sprite_alvo.modulate = Color(2.0, 2.0, 2.0, 1.0) # flash branco
			3:
				sprite_alvo.modulate = Color(1.0, 0.4, 0.4, 0.5) # falha transparente
		# Tremida horizontal de glitch
		sprite_alvo.offset.x = randf_range(-5.0, 5.0)
	else:
		sprite_alvo.modulate = Color(1.0, 1.0, 1.0, 1.0)
		sprite_alvo.offset.x = 0.0


func atualizar(dt: float) -> void:
	if desmaiado:
		return

	_encontrar_jogador()
	_atualizar_efeito_glitch(dt)

	tempo_flutuar += dt
	deslocamento_flutuar = -(sin(tempo_flutuar * velocidade_flutuar) * 0.5 + 0.5) * amplitude_flutuar
	sprite_alvo.position.y = sprite_y_inicial + deslocamento_flutuar

	if not sensor_liberado and jogador_ref:
		if absf(jogador_ref.global_position.x - global_position.x) <= distancia_ativacao:
			sensor_liberado = true

	if tanques_ordenados.is_empty() or ordem_tanques.is_empty():
		return

	var vel_atual := obter_velocidade_atual()
	var tempo_parada_atual := obter_tempo_parado_atual()

	if parado_olhando:
		timer += dt
		lbl_distraido.visible = true
		if sprite_alvo.sprite_frames and sprite_alvo.sprite_frames.has_animation("idle"):
			if sprite_alvo.animation != "idle":
				sprite_alvo.play("idle")
		else:
			sprite_alvo.pause()
			sprite_alvo.frame = 0

		if not virou_na_parada and timer >= tempo_parada_atual * 0.5:
			virou_na_parada = true
			direcao = -direcao_antes_parada
			sprite_alvo.flip_h = direcao < 0.0

		if timer >= tempo_parada_atual:
			parado_olhando = false
			virou_na_parada = false
			sensor_grande_ativo = false
			lbl_distraido.visible = false
			timer = 0.0
			indice_rota = (indice_rota + 1) % ordem_tanques.size()
	else:
		lbl_distraido.visible = false
		if sprite_alvo.sprite_frames and sprite_alvo.sprite_frames.has_animation("walking"):
			if not sprite_alvo.is_playing() or sprite_alvo.animation != "walking":
				sprite_alvo.play("walking")

		var idx: int
		if destino_forcado_idx >= 0:
			idx = destino_forcado_idx
		else:
			var num_tanque := ordem_tanques[indice_rota]
			idx = clampi(num_tanque - 1, 0, tanques_ordenados.size() - 1)

		var destino_x := tanques_ordenados[idx].position.x
		var dx := destino_x - position.x

		if absf(dx) <= vel_atual * dt + 6.0:
			position.x = destino_x

			# Só termina a invulnerabilidade ao chegar no tanque mais distante
			if invulneravel:
				invulneravel = false
				sprite_alvo.modulate = Color(1.0, 1.0, 1.0, 1.0)
				sprite_alvo.offset.x = 0.0

			parado_olhando = true
			virou_na_parada = false
			lbl_distraido.visible = true
			timer = 0.0
			sensor_grande_ativo = sensor_liberado

			if destino_forcado_idx >= 0 and jogador_ref:
				direcao = 1.0 if jogador_ref.global_position.x >= position.x else -1.0
				sprite_alvo.flip_h = direcao < 0.0
				destino_forcado_idx = -1

			direcao_antes_parada = direcao
		else:
			direcao = 1.0 if dx > 0.0 else -1.0
			position.x += direcao * vel_atual * dt
			sprite_alvo.flip_h = direcao < 0.0

	queue_redraw()


func pode_ver(jogador_x: float, _distancia_visao: float) -> bool:
	if desmaiado:
		return false
	var alcance := obter_alcance_atual()
	var dx := jogador_x - global_position.x
	return absf(dx) < alcance and (dx * direcao > 0.0)


func esta_distraido() -> bool:
	return desmaiado


func tomar_dano() -> bool:
	if desmaiado or invulneravel:
		return false

	vida_atual -= 1
	Audio.tocar_efeito(Audio.sfx_derrota)

	if vida_atual <= 0:
		desmaiar()
		return true

	# Ativa o Modo Invulnerável (God Mode) e dispara para o tanque mais longe do jogador
	invulneravel = true
	tempo_glitch = 0.0
	parado_olhando = false
	virou_na_parada = false
	sensor_grande_ativo = false
	alerta_por_suspeita = false
	lbl_distraido.visible = false
	timer = 0.0

	if not tanques_ordenados.is_empty() and jogador_ref:
		var melhor_idx := 0
		var maior_dist := -1.0
		for i in range(tanques_ordenados.size()):
			var d := absf(tanques_ordenados[i].position.x - jogador_ref.global_position.x)
			if d > maior_dist:
				maior_dist = d
				melhor_idx = i
		destino_forcado_idx = melhor_idx

	queue_redraw()
	return false


func desmaiar() -> void:
	desmaiado = true
	invulneravel = false
	parado_olhando = false
	virou_na_parada = false
	sensor_grande_ativo = false
	alerta_por_suspeita = false
	destino_forcado_idx = -1
	lbl_distraido.visible = false
	sprite_alvo.modulate = Color(1.0, 1.0, 1.0, 1.0)
	sprite_alvo.offset.x = 0.0
	deslocamento_flutuar = 0.0
	sprite_alvo.position.y = sprite_y_inicial
	if sprite_alvo.sprite_frames and sprite_alvo.sprite_frames.has_animation("derrotado"):
		sprite_alvo.play("derrotado")
	queue_redraw()


func _desenhar_coracao(centro: Vector2, tamanho: float, cheio: bool) -> void:
	var base := [
		Vector2(0.0, -0.35),
		Vector2(0.25, -0.75),
		Vector2(0.65, -0.80),
		Vector2(0.95, -0.45),
		Vector2(0.90, 0.05),
		Vector2(0.45, 0.55),
		Vector2(0.0, 0.95),
		Vector2(-0.45, 0.55),
		Vector2(-0.90, 0.05),
		Vector2(-0.95, -0.45),
		Vector2(-0.65, -0.80),
		Vector2(-0.25, -0.75)
	]

	var pts := PackedVector2Array()
	for p in base:
		pts.append(centro + p * tamanho)

	var cor_fill := Color(0.95, 0.15, 0.2, 1.0) if cheio else Color(0.2, 0.2, 0.22, 0.75)
	var cor_borda := Color(0.15, 0.05, 0.05, 0.95) if cheio else Color(0.08, 0.08, 0.1, 0.85)

	draw_polygon(pts, PackedColorArray([cor_fill]))
	var contorno := pts.duplicate()
	contorno.append(pts[0])
	draw_polyline(contorno, cor_borda, 2.0, true)


func _draw() -> void:
	if desmaiado:
		return

	# Corações de vida acima da cabeça do chefe
	var espacamento := 28.0
	var x_inicio := -((vida_maxima - 1) * espacamento) * 0.5
	var y_coracoes := -altura - 26.0 + deslocamento_flutuar
	for i in range(vida_maxima):
		var centro_coracao := Vector2(x_inicio + i * espacamento, y_coracoes)
		_desenhar_coracao(centro_coracao, 10.0, i < vida_atual)

	# Aura / escudo visual de God Mode + linhas de glitch quando invulnerável
	if invulneravel:
		var centro := Vector2(0.0, -altura * 0.5 + deslocamento_flutuar)
		var pulso := 4.0 * sin(tempo_glitch * 22.0)
		var raio := altura * 0.58 + pulso

		draw_circle(centro, raio, Color(1.0, 0.85, 0.2, 0.22))
		draw_arc(centro, raio, 0.0, TAU, 36, Color(1.0, 0.9, 0.25, 0.95), 4.0)
		draw_arc(centro, raio + 8.0, 0.0, TAU, 36, Color(0.2, 0.95, 1.0, 0.75), 2.5)

		# Linhas horizontais de falha (glitch) atravessando o escudo
		for i in range(3):
			var y_glitch := centro.y + randf_range(-altura * 0.45, altura * 0.45)
			var larg := randf_range(35.0, 75.0)
			var desloc := randf_range(-12.0, 12.0)
			draw_line(
				Vector2(-larg + desloc, y_glitch),
				Vector2(larg + desloc, y_glitch),
				Color(0.3, 1.0, 1.0, 0.85),
				2.5
			)

	var modo_vermelho := esta_em_alerta()
	var alcance := obter_alcance_atual()
	var origem := Vector2(0.0, -altura * 0.72 + deslocamento_flutuar)
	var x_fim := alcance * direcao
	var abertura_topo := (-altura * 1.15 if modo_vermelho else -altura * 0.95) + deslocamento_flutuar

	var pontos := PackedVector2Array([
		origem + Vector2(0.0, -12.0),
		Vector2(x_fim, abertura_topo),
		Vector2(x_fim, deslocamento_flutuar),
		origem + Vector2(0.0, 12.0)
	])

	var cor_preenchimento := Color(1.0, 0.08, 0.08, 0.48) if modo_vermelho else Color(1.0, 0.85, 0.15, 0.28)
	var cor_borda := Color(1.0, 0.2, 0.2, 0.9) if modo_vermelho else Color(1.0, 0.9, 0.2, 0.6)

	draw_polygon(pontos, PackedColorArray([cor_preenchimento, cor_preenchimento, cor_preenchimento, cor_preenchimento]))
	draw_polyline(PackedVector2Array([pontos[0], pontos[1], pontos[2], pontos[3], pontos[0]]), cor_borda, 3.0)
