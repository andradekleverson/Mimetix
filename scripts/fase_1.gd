extends Node2D

# ===== CONFIGURAÇÕES (CONSTANTE/CONST) =====

# quantos pixels por segundo cada personagem anda:
const VELO_ALIEN := 185.0
const VELO_ALVO := 90.0

# distância máxima para apertar E e copiar:
const DISTANCIA_ROUBO := 130.0

# quão longe o alvo consegue enxergar o player:
const DISTANCIA_VISAO := 280.0

# velocidade da barra de suspeita:
const SUSPEITA_SOBE := 40.0
const SUSPEITA_DESCE := 25.0

# IA do Alvo (quantos segundos ele anda e quantos segundos fica parado)
const TEMPO_PATRULHA := 4.0
const TEMPO_DISTRAIDO := 3.0

# os dois pontos X onde o alvo bate e volta:
const ALVO_X_MIN := 720.0
const ALVO_X_MAX := 1560.0

# LIMTES DO MAPA - tamanho da fase e onde os pés ficam apoiados:
const LARGURA_MAPA := 2400.0
const ALTURA_TELA := 540.0
const CHAO_Y := 495.0

# tamanho e posições dos personagens:
const ALT_ALIEN := 120.0
const FATOR_LARGURA_ALIEN := 2.25
const ALT_ALVO := 220.0

# tamanho e posição do elevador:
const PORTA_X := 2145.0
const PORTA_W := 140.0
const PORTA_H := 240.0

# tamanho e posições dos esconderijos:
	
const ESCONDERIJOS := [
	{"x": 420.0, "w": 340.0, "h": 170.0},
	{"x": 1180.0, "w": 340.0, "h": 170.0}
]

# ===== ESTADOS (VARIÁVEL/VAR) DO JOGO =====

# condição do jogo ("jogo", "vitoria", "derrota"):
var estadoJogo := "jogo"

# HUD - exibe a aparência atual ("Alien" ou "Disfarçado"):
var formaAlien := "Alien"

# valor atual da barra de suspeita (0.0 a 100.0):
var barraSuspeita := 0.0

# disfarcado, escondido e sendo visto (true ou false):
var disfarce := false
var escondido := false
var alienVisivel := false

# lado que os personagens estão olhando (1.0 = direita, -1.0 = esquerda):
var jogador_dir := 1.0
var alvo_dir := 1.0

# troca de estados do alvo e cronômetro:
var alvo_est := "patrulha" # "patrulha", "distraido"
var timer_alvo := 0.0

# mensagem atual na tela e duração do aviso:
var msg := ""
var msg_t := 0.0

# feedback visual da transformação:
var fx := 0.0

# ===== REFERÊNCIAS AOS NÓS (@onready var) =====
@onready var cenario: Sprite2D = $Cenario
@onready var porta: Node2D = $Porta
@onready var sprite_porta: Sprite2D = $Porta/SpritePorta
@onready var label_saida: Label = $Porta/LabelSaida

@onready var alvo: Node2D = $Alvo
@onready var sprite_alvo: Sprite2D = $Alvo/SpriteAlvo
@onready var label_distraido: Label = $Alvo/LabelDistraido

@onready var jogador: Node2D = $Jogador
@onready var sprite_alien: Sprite2D = $Jogador/SpriteAlien
@onready var sprite_disfarce: Sprite2D = $Jogador/SpriteDisfarce

@onready var movel1: Sprite2D = $Esconderijos/Movel1
@onready var movel2: Sprite2D = $Esconderijos/Movel2

var fx_node: Node2D # feedback visual da transformação

# ===== FUNÇÃO QUE DÁ INÍCIO À FASE:
func _ready() -> void:
	# deixa as imagens do tamanho certo (função ajustar_escalas_e_posicoes):
	ajustar_escalas_e_posicoes()

	fx_node = Node2D.new() # cria um nó pro feedback visual da transformação
	fx_node.z_index = 2
	add_child(fx_node)
	fx_node.draw.connect(_desenhar_efeito_copia) # efeito visual da transformação, dentro da mesma camada Z dos personagens

	# Posições e visibilidade iniciais dos personagens:
	jogador.position = Vector2(150.0, CHAO_Y)
	sprite_alien.visible = true
	sprite_disfarce.visible = false
	sprite_alien.flip_h = false
	sprite_disfarce.flip_h = false
	sprite_alien.modulate.a = 1.0
	sprite_disfarce.modulate.a = 1.0
	jogador.modulate = Color.WHITE

	alvo.position = Vector2(950.0, CHAO_Y)
	sprite_alvo.flip_h = false
	label_distraido.visible = false

	print("Fase 1 iniciada! Use A/D (ou setas) para andar, E para copiar e R para reiniciar.")

# ===== FUNÇÃO ATIVA EM TEMPO REAL DURANTE A EXECUÇÃO DO JOGO:
func _process(delta: float) -> void:
	var dt := minf(0.05, delta)

	if Input.is_action_just_pressed("reiniciar"):
		get_tree().reload_current_scene()
		return # se R for apertado, reinicia a scene da fase1 e para o que estava executando anteriormente

	if estadoJogo != "jogo":
		return # para tudo e não executa mais nada, se o estado mudar pra "vitoria" ou "derrota"

	if Input.is_action_just_pressed("copiar"):
		tentar_roubar() # espera o E ser apertado, e chama a função

# mecânicas principais sendo atualizadas a cada instância de delta da função _process:
	atualizar_jogador(dt)
	atualizar_alvo(dt)
	verificar_esconderijo()
	atualizar_suspeita(dt)
	verificar_porta()

	if msg_t > 0.0:
		msg_t = maxf(0.0, msg_t - dt) # diminui o cronômetro dos avisos (mensagens) na tela do jogo

	if fx > 0.0:
		fx = maxf(0.0, fx - dt)
		fx_node.queue_redraw() # diminui o cronômetro do feedback visual da transformação

#  ===== FUNÇÕES EM GDSCRIPT PARA AJUSTAR AS IMAGENS (1/3):

func ajustar_escalas_e_posicoes() -> void:
	# 1. Cenário (altura 540px, repetindo até 2400px)
	if cenario.texture:
		var tex_h := float(cenario.texture.get_height())
		var escala_fundo := ALTURA_TELA / tex_h
		cenario.scale = Vector2(escala_fundo, escala_fundo)
		cenario.region_rect = Rect2(0, 0, LARGURA_MAPA / escala_fundo, tex_h)

	# 2. Porta (140x240 apoiada no chão, Centered = false)
	porta.position = Vector2(PORTA_X, CHAO_Y)
	ajustar_sprite_tamanho_fixo(sprite_porta, PORTA_W, PORTA_H)
	sprite_porta.position = Vector2(0.0, -PORTA_H)
	label_saida.position = Vector2(PORTA_W / 2.0 - 25.0, -PORTA_H - 28.0)

	# 3. Móveis (340x170 apoiados no chão, Centered = false)
	var moveis := [movel1, movel2]
	for i in range(moveis.size()):
		var m: Sprite2D = moveis[i]
		var h: Dictionary = ESCONDERIJOS[i]
		ajustar_sprite_tamanho_fixo(m, h.w, h.h)
		m.position = Vector2(h.x, CHAO_Y - h.h)

	# 4. Alvo (altura 220px proporcional, Centered = true)
	ajustar_sprite_proporcional(sprite_alvo, ALT_ALVO, 1.0)
	label_distraido.position = Vector2(-12.0, -ALT_ALVO - 32.0)

	# 5. Jogador: Alien (altura 120px, largura * 2.25) e Disfarce (igual ao Alvo)
	ajustar_sprite_proporcional(sprite_alien, ALT_ALIEN, FATOR_LARGURA_ALIEN)
	ajustar_sprite_proporcional(sprite_disfarce, ALT_ALVO, 1.0)

#  ===== FUNÇÕES EM GDSCRIPT PARA AJUSTAR AS IMAGENS (2/3):

func ajustar_sprite_tamanho_fixo(sprite: Sprite2D, largura: float, altura: float) -> void:
	if not sprite.texture:
		return
	var tex_w := float(sprite.texture.get_width())
	var tex_h := float(sprite.texture.get_height())
	sprite.scale = Vector2(largura / tex_w, altura / tex_h)

#  ===== FUNÇÕES EM GDSCRIPT PARA AJUSTAR AS IMAGENS (3/3):
func ajustar_sprite_proporcional(sprite: Sprite2D, altura: float, mult_largura: float) -> void:
	if not sprite.texture:
		return
	var tex_h := float(sprite.texture.get_height())
	var escala_y := altura / tex_h
	sprite.scale = Vector2(escala_y * mult_largura, escala_y)
	sprite.position = Vector2(0.0, -altura / 2.0)

#  ===== FUNÇÃO RESPONSÁVEL PELO MOVIMENTO DO JOGADOR  =====

func atualizar_jogador(dt: float) -> void:
	var dir := Input.get_axis("move_left", "move_right") # esse método devolve -1 se apertar esquerda, 1 se apertar direita, e 0 se não apertar nada.
	if dir != 0.0:
		jogador.position.x += dir * VELO_ALIEN * dt # calcula a posição do jogador no eixo horizontal X
		jogador.position.x = clampf(jogador.position.x, 30.0, LARGURA_MAPA - 30.0) # barreiras/paredes nos limites do mapa
		jogador_dir = -1.0 if dir < 0.0 else 1.0
		# espelhar a imagem quando o jogador andar para a esquerda:
		sprite_alien.flip_h = jogador_dir < 0.0
		sprite_disfarce.flip_h = jogador_dir < 0.0

#  ===== FUNÇÃO RESPONSÁVEL PELO MOVIMENTO DO ALVO  =====

func atualizar_alvo(dt: float) -> void:
	timer_alvo += dt

	if alvo_est == "distraido":
		if timer_alvo >= TEMPO_DISTRAIDO:
			alvo_est = "patrulha"
			timer_alvo = 0.0 # reseta o cronômetro
			label_distraido.visible = false
	else:
		alvo.position.x += alvo_dir * VELO_ALVO * dt
		if alvo.position.x >= ALVO_X_MAX:
			alvo.position.x = ALVO_X_MAX
			alvo_dir = -1.0
		elif alvo.position.x <= ALVO_X_MIN:
			alvo.position.x = ALVO_X_MIN
			alvo_dir = 1.0

		sprite_alvo.flip_h = alvo_dir < 0.0

		if timer_alvo >= TEMPO_PATRULHA:
			alvo_est = "distraido"
			timer_alvo = 0.0
			label_distraido.visible = true

#  ===== FUNÇÃO RESPONSÁVEL PELA MECÂNICA DOS ESCONDERIJOS =====

func verificar_esconderijo() -> void:
	escondido = false
	for h in ESCONDERIJOS:
		if h.x <= jogador.position.x - 20.0 and jogador.position.x + 20.0 <= h.x + h.w:
			escondido = true # muda pra true, se o jogador estiver pelo menos 20px para dentro das bordas
			break

	# Alien escondido fica com alpha 0.65; disfarçado escondido fica com alpha 0.8
	sprite_alien.modulate.a = 0.65 if (not disfarce and escondido) else 1.0
	sprite_disfarce.modulate.a = 0.8 if (disfarce and escondido) else 1.0
	# fora do móvel, ambos voltam para 1.0 (100% visível)

#  ===== FUNÇÃO RESPONSÁVEL PELA MECÂNICA DA BARRA DE SUSPEITA =====

func atualizar_suspeita(dt: float) -> void:
	var dx := jogador.position.x - alvo.position.x
	var distraido := (alvo_est == "distraido")

	alienVisivel = (not distraido) and (not disfarce) and (not escondido) and absf(dx) < DISTANCIA_VISAO and (dx * alvo_dir > 0.0)

	if alienVisivel:
		barraSuspeita += SUSPEITA_SOBE * dt
	else:
		barraSuspeita -= SUSPEITA_DESCE * dt

	if disfarce:
		barraSuspeita = 0.0

	barraSuspeita = clampf(barraSuspeita, 0.0, 100.0)

	if barraSuspeita >= 100.0:
		estadoJogo = "derrota" # CONDIÇÃO DE DERROTA ACIONADA
		jogador.modulate = Color(1.0, 0.35, 0.35, 1.0)
		say("Descoberto! A barra de suspeita atingiu 100%. Aperte R para reiniciar.", 5.0)

#  ===== FUNÇÃO RESPONSÁVEL PELA MECÂNICA DE ROUBO DE IDENTIDADE =====

func tentar_roubar() -> void:
	if disfarce:
		say("Você já copiou a aparência do alvo!", 2.0)
		return
	if dist_alvo() > DISTANCIA_ROUBO:
		say("Chegue mais perto do alvo", 2.5)
		return
	if alvo_est != "distraido":
		say("O alvo está olhando! Espere ele se distrair", 2.5)
		return

	disfarce = true
	formaAlien = "Disfarçado"
	barraSuspeita = 0.0
	fx = 0.8
	sprite_alien.visible = false
	sprite_disfarce.visible = true
	fx_node.queue_redraw()
	say("Aparência copiada! Agora atravesse a saída sem levantar suspeitas", 4.0)

#  ===== FUNÇÃO RESPONSÁVEL PELA MECÂNICA DA PORTA DE SAÍDA (ELEVADOR) =====

func verificar_porta() -> void:
	if jogador.position.x + 20.0 >= PORTA_X: # verifica se o jogador encostou na porta
		if disfarce:
			estadoJogo = "vitoria" # condição de vitória
			jogador.modulate = Color(0.4, 1.0, 0.55, 1.0) # pinta o jogador de verde
			say("Fase 1 concluída! Aperte R para jogar novamente.", 5.0)
		elif msg_t <= 0.0: # só avisa de novo quando o tempo zerar
			say("Você precisa da aparência do alvo para passar pela saída", 2.5)

#  ===== FUNÇÃO RESPONSÁVEL PELO EFEITO VISUAL DA TRANSFORMAÇÃO =====
func _desenhar_efeito_copia() -> void:
	if fx <= 0.0:
		return
	var centro := Vector2(jogador.position.x, CHAO_Y - 58.0)
	var raio := (0.8 - fx) * 160.0
	var cor := Color(0.0, 0.96, 1.0, fx)
	fx_node.draw_arc(centro, raio, 0.0, TAU, 48, cor, 4.0)

#  ===== FUNÇÃO RESPONSÁVEL POR CALCULAR A DISTÂNCIA ENTRE OS PERSONAGENS =====
func dist_alvo() -> float:
	return absf(jogador.position.x - alvo.position.x)

#  ===== FUNÇÃO RESPONSÁVEL PELA MECÂNICA DE AVISOS NA TELA =====
func say(texto: String, duracao: float) -> void:
	msg = texto
	msg_t = duracao
	print(texto)
