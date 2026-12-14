extends Node2D
class_name FaseBase

@export var titulo_fase: String = "FASE 1"
@export var numero_fase: int = 1
@export var largura_mapa: float = 2400.0
@export var altura_tela: float = 540.0
@export var chao_y: float = 495.0

@export var distancia_roubo: float = 130.0
@export var distancia_visao: float = 280.0
@export var suspeita_sobe: float = 40.0
@export var suspeita_desce: float = 25.0

@export var exige_checar_elevador: bool = false
@export var falas_cutscene: PackedStringArray = []

var estado_jogo: String = "jogo" # "cutscene", "jogo", "vitoria", "derrota"
var barra_suspeita: float = 0.0
var copia_liberada: bool = true
var fx: float = 0.0
var indice_fala: int = 0
var armarios_restantes: int = 0
var _aviso_bloqueio_cd: float = 0.0

@onready var cenario: Sprite2D = $Cenario
@onready var jogador: Jogador = $Jogador
@onready var elevador: Elevador = $Elevador
@onready var hud: CanvasLayer = $HUD

var alvos: Array[Alvo] = []
var esconderijos: Array[Esconderijo] = []
var armario_bloqueador: Armario = null
var fx_node: Node2D


func _ready() -> void:
	Progresso.definir_ultima_fase(get_tree().current_scene.scene_file_path)
	if numero_fase == 5:
		Audio.tocar_musica(Audio.musica_fase_final)
	else:
		Audio.tocar_musica(Audio.musica_fases)
	ajustar_cenario()
	var cam := jogador.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.limit_right = int(largura_mapa)

	# Ordem de camadas: Jogador atrás dos móveis, Alvos na frente
	jogador.z_index = 1

	# Coleta automaticamente todos os Alvos, Esconderijos e Armários da fase
	for n in get_tree().get_nodes_in_group("alvos"):
		if n is Alvo:
			n.z_index = 3
			alvos.append(n)
	for n in get_tree().get_nodes_in_group("esconderijos"):
		if n is Esconderijo:
			n.z_index = 2
			esconderijos.append(n)
	for n in get_tree().get_nodes_in_group("armarios"):
		if n is Armario:
			n.z_index = 2
			n.derrubado.connect(_ao_derrubar_armario)
			armarios_restantes += 1
			if n.bloqueia_elevador:
				armario_bloqueador = n

	# Efeito visual do anel ciano ao copiar
	fx_node = Node2D.new()
	fx_node.z_index = 4
	add_child(fx_node)
	fx_node.draw.connect(_desenhar_efeito_copia)

	copia_liberada = not exige_checar_elevador

	# Pega automaticamente o sprite do alvo correto para o crachá do HUD
	var textura_alvo: Texture2D = null
	for a in alvos:
		if a.e_alvo_correto and a.sprite_alvo and a.sprite_alvo.sprite_frames:
			var sf := a.sprite_alvo.sprite_frames
			var anim := "idle" if sf.has_animation("idle") else ("walking" if sf.has_animation("walking") else sf.get_animation_names()[0])
			if sf.get_frame_count(anim) > 0:
				textura_alvo = sf.get_frame_texture(anim, 0)
			break

	# Configura o HUD
	hud.configurar_fase(titulo_fase, numero_fase, textura_alvo, not copia_liberada)
	hud.atualizar_forma("Nenhum")
	hud.atualizar_suspeita(0.0)

	# Inicia cutscene se houver falas configuradas (Fase 5)
	if falas_cutscene.size() > 0:
		estado_jogo = "cutscene"
		indice_fala = 0
		hud.mostrar_aviso(falas_cutscene[0] + "  [Espaço]", 999.0)


func _process(delta: float) -> void:
	var dt := minf(0.05, delta)

	if estado_jogo == "cutscene":
		if Input.is_action_just_pressed("derrubar"):
			indice_fala += 1
			if indice_fala < falas_cutscene.size():
				hud.mostrar_aviso(falas_cutscene[indice_fala] + "  [Espaço]", 999.0)
			else:
				estado_jogo = "jogo"
				hud.mostrar_aviso("Derrube 3 armários no Cientista com [Espaço]!", 3.5)
		return

	if estado_jogo != "jogo":
		return

	if _aviso_bloqueio_cd > 0.0:
		_aviso_bloqueio_cd = maxf(0.0, _aviso_bloqueio_cd - dt)

	if Input.is_action_just_pressed("copiar"):
		tentar_roubar()

	jogador.atualizar_movimento(dt, largura_mapa)

	# Impede o jogador de atravessar o armário que bloqueia o elevador
	if armario_bloqueador and not armario_bloqueador.caiu:
		var limite_bloqueio := armario_bloqueador.global_position.x - 70.0
		if jogador.global_position.x > limite_bloqueio:
			jogador.global_position.x = limite_bloqueio
			if _aviso_bloqueio_cd <= 0.0:
				hud.mostrar_aviso("Passagem bloqueada! Aperte [Espaço] para derrubar o armário.", 2.5)
				_aviso_bloqueio_cd = 2.6

	for a in alvos:
		a.atualizar(dt)

	verificar_esconderijos()
	atualizar_suspeita(dt)
	verificar_elevador()

	if fx > 0.0:
		fx = maxf(0.0, fx - dt)
		fx_node.queue_redraw()


func _ao_derrubar_armario(armario: Armario) -> void:
	armarios_restantes -= 1

	if armario == armario_bloqueador:
		hud.mostrar_aviso("Passagem liberada! Vá até o elevador.", 2.5)
		return

	for a in alvos:
		if a is AlvoBoss and not a.desmaiado:
			if absf(a.global_position.x - armario.global_position.x) <= 180.0:
				if a.invulneravel:
					Audio.tocar_efeito(Audio.sfx_derrota)
					hud.mostrar_aviso("Ele está invulnerável! Você desperdiçou um armário!", 3.0)
				else:
					var desmaiou: bool = a.tomar_dano()
					if desmaiou:
						hud.mostrar_aviso("O Cientista desmaiou! Aperte [E] para copiar!", 4.0)
						return
					else:
						hud.mostrar_aviso("Acertou o Cientista! Faltam " + str(a.vida_atual) + " armários.", 3.0)
			else:
				hud.mostrar_aviso("Você errou o Cientista!", 2.0)

			if armarios_restantes < a.vida_atual:
				Progresso.motivo_derrota = "sem_armarios"
				disparar_derrota("Sem armários suficientes para deter o Cientista!")
			return


func disparar_derrota(mensagem: String) -> void:
	if estado_jogo == "derrota":
		return
	estado_jogo = "derrota"
	Audio.parar_musica()
	Audio.tocar_efeito(Audio.sfx_derrota)
	jogador.modulate = Color(1.0, 0.35, 0.35, 1.0)
	hud.mostrar_aviso(mensagem, 1.5)
	await get_tree().create_timer(1.2).timeout
	Transicao.mudar_cena("res://telas/tela_derrota.tscn")


func ajustar_cenario() -> void:
	if cenario and cenario.texture:
		var tex_h := float(cenario.texture.get_height())
		var escala_fundo := altura_tela / tex_h
		cenario.scale = Vector2(escala_fundo, escala_fundo)
		cenario.region_rect = Rect2(0, 0, largura_mapa / escala_fundo, tex_h)


func verificar_esconderijos() -> void:
	var esta_escondido := false
	for e in esconderijos:
		if e.jogador_esta_escondido(jogador.global_position.x):
			esta_escondido = true
			break
	jogador.aplicar_escondido(esta_escondido)


func atualizar_suspeita(dt: float) -> void:
	var mult_suspeita := 0.0
	if not jogador.disfarce and not jogador.escondido:
		for a in alvos:
			if a.pode_ver(jogador.global_position.x, distancia_visao):
				var mult: float = a.obter_multiplicador_suspeita() if a is AlvoBoss else 1.0
				mult_suspeita = maxf(mult_suspeita, mult)

	if mult_suspeita > 0.0:
		barra_suspeita += suspeita_sobe * mult_suspeita * dt
	else:
		barra_suspeita -= suspeita_desce * dt

	if jogador.disfarce:
		barra_suspeita = 0.0

	barra_suspeita = clampf(barra_suspeita, 0.0, 100.0)
	hud.atualizar_suspeita(barra_suspeita)

	for a in alvos:
		if a is AlvoBoss and not a.desmaiado:
			if barra_suspeita >= 60.0 and mult_suspeita > 0.0:
				a.alerta_por_suspeita = true
			elif barra_suspeita < 60.0:
				a.alerta_por_suspeita = false

	if barra_suspeita >= 100.0:
		Progresso.motivo_derrota = "descoberto"
		disparar_derrota("Você foi descoberto!")


func tentar_roubar() -> void:
	if not copia_liberada:
		hud.mostrar_aviso("Cheque o elevador primeiro para liberar a cópia!", 2.5)
		return

	if jogador.disfarce:
		hud.mostrar_aviso("Você já copiou a aparência do alvo!", 2.0)
		return

	var alvo_proximo: Alvo = null
	var menor_dist := INF
	for a in alvos:
		var d := absf(jogador.global_position.x - a.global_position.x)
		if d < menor_dist:
			menor_dist = d
			alvo_proximo = a

	if alvo_proximo == null or menor_dist > distancia_roubo:
		hud.mostrar_aviso("Chegue mais perto do alvo", 2.5)
		return

	if not alvo_proximo.esta_distraido():
		if alvo_proximo is AlvoBoss:
			hud.mostrar_aviso("Derrube armários no Cientista antes de copiar!", 2.5)
		else:
			hud.mostrar_aviso("O alvo está olhando! Espere ele se distrair", 2.5)
		return

	if not alvo_proximo.e_alvo_correto:
		hud.mostrar_aviso("Esse não é o alvo certo!", 2.5)
		return

	jogador.ativar_disfarce(alvo_proximo.sprite_alvo.sprite_frames)
	Audio.tocar_efeito_pausando_musica(Audio.sfx_copiar)
	barra_suspeita = 0.0
	fx = 0.8
	fx_node.queue_redraw()
	var nome_hud: String = alvo_proximo.nome_disfarce if alvo_proximo.nome_disfarce != "" else String(alvo_proximo.name)
	hud.atualizar_forma(nome_hud)
	hud.atualizar_suspeita(0.0)
	hud.atualizar_botao_copiar("[E] Copiar: Concluído", false)
	hud.mostrar_aviso("Aparência copiada! Vá até o elevador.", 3.5)


func verificar_elevador() -> void:
	if not elevador.jogador_alcancou(jogador.global_position.x):
		return

	if elevador.bloqueado_por_objeto:
		hud.mostrar_aviso("O elevador está bloqueado! Aperte [Espaço] no armário.", 2.5)
		return

	if not copia_liberada:
		copia_liberada = true
		hud.atualizar_botao_copiar("[E] Copiar: Pronto", false)
		hud.mostrar_aviso("Alvo identificado! Cópia liberada [E].", 3.0)
		return

	if jogador.disfarce:
		estado_jogo = "vitoria"
		Progresso.desbloquear_fase(numero_fase + 1)
		Progresso.proxima_fase = elevador.proxima_fase
		Audio.tocar_efeito(Audio.sfx_vitoria)
		jogador.modulate = Color(0.4, 1.0, 0.55, 1.0)
		hud.mostrar_aviso(titulo_fase + " concluída!", 1.5)
		await get_tree().create_timer(1.0).timeout
		if elevador.proxima_fase == "res://telas/tela_final.tscn":
			Transicao.mudar_cena(elevador.proxima_fase)
		else:
			Transicao.mudar_cena("res://telas/tela_vitoria.tscn")
	else:
		hud.mostrar_aviso("Você precisa da aparência do alvo para usar o elevador!", 2.5)


func _desenhar_efeito_copia() -> void:
	if fx <= 0.0:
		return
	var centro := Vector2(jogador.global_position.x, chao_y - 58.0)
	var raio := (0.8 - fx) * 160.0
	var cor := Color(0.0, 0.96, 1.0, fx)
	fx_node.draw_arc(centro, raio, 0.0, TAU, 48, cor, 4.0)
