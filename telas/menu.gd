extends Control

@onready var btn_novo_jogo: Button = $CenterContainer/VBoxContainer/BtnNovoJogo
@onready var btn_fases: MenuButton = $CenterContainer/VBoxContainer/BtnFases
@onready var btn_sair: Button = $CenterContainer/VBoxContainer/BtnSair

const CAMINHOS_FASES := {
	1: "res://fases/fase_1.tscn",
	2: "res://fases/fase_2.tscn",
	3: "res://fases/fase_3.tscn",
	4: "res://fases/fase_4.tscn",
	5: "res://fases/fase_5.tscn",
}

var popup_fases: PopupPanel
var lista_fases: VBoxContainer
var tela_ajuda: TelaAjuda


func _ready() -> void:
	Audio.parar_musica()
	btn_novo_jogo.pressed.connect(_on_novo_jogo_pressed)
	btn_sair.pressed.connect(_on_sair_pressed)

	# Mantém o popup nativo vazio para usar o nosso painel com os botões "?"
	btn_fases.get_popup().clear()
	btn_fases.pressed.connect(_abrir_lista_fases)

	_construir_popup_fases()

	tela_ajuda = TelaAjuda.new()
	add_child(tela_ajuda)


func _construir_popup_fases() -> void:
	popup_fases = PopupPanel.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.1, 0.15, 0.96)
	estilo.border_color = Color("#8BD8CC")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 10
	popup_fases.add_theme_stylebox_override("panel", estilo)
	add_child(popup_fases)

	lista_fases = VBoxContainer.new()
	lista_fases.add_theme_constant_override("separation", 6)
	popup_fases.add_child(lista_fases)


func _abrir_lista_fases() -> void:
	Audio.tocar_efeito(Audio.sfx_botao)
	_atualizar_lista_fases()

	var rect := btn_fases.get_global_rect()
	popup_fases.position = Vector2i(int(rect.position.x), int(rect.end.y + 4))
	popup_fases.popup()


func _atualizar_lista_fases() -> void:
	for filho in lista_fases.get_children():
		filho.queue_free()

	for num in range(1, 6):
		var caminho: String = CAMINHOS_FASES[num]
		var desbloqueada: bool = num <= Progresso.fase_desbloqueada
		var existe: bool = ResourceLoader.exists(caminho)
		var disponivel: bool = desbloqueada and existe

		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 6)
		lista_fases.add_child(linha)

		# Botão da Fase
		var btn_fase := Button.new()
		btn_fase.text = "Fase %d" % num
		btn_fase.custom_minimum_size = Vector2(150, 34)
		btn_fase.disabled = not disponivel
		btn_fase.focus_mode = Control.FOCUS_NONE
		btn_fase.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.1, 0.15, 0.22, 1.0), Color("#8BD8CC"), 6))
		btn_fase.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.16, 0.26, 0.34, 1.0), Color("#8BD8CC"), 6))
		btn_fase.pressed.connect(_on_fase_selecionada.bind(num))
		linha.add_child(btn_fase)

		# Botão "?" ao lado da fase
		var btn_ajuda := Button.new()
		btn_ajuda.text = "?"
		btn_ajuda.custom_minimum_size = Vector2(34, 34)
		btn_ajuda.disabled = not disponivel
		btn_ajuda.focus_mode = Control.FOCUS_NONE
		btn_ajuda.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.08, 0.12, 0.16, 1.0), Color("#8BD8CC"), 17))
		btn_ajuda.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.16, 0.28, 0.34, 1.0), Color("#8BD8CC"), 17))
		btn_ajuda.pressed.connect(_on_ajuda_fase_pressed.bind(num))
		linha.add_child(btn_ajuda)


func _criar_estilo_botao(cor_fundo: Color, cor_borda: Color, raio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor_fundo
	s.border_color = cor_borda
	s.set_border_width_all(2)
	s.set_corner_radius_all(raio)
	return s


func _on_fase_selecionada(num_fase: int) -> void:
	popup_fases.hide()
	Audio.tocar_efeito(Audio.sfx_botao)
	Transicao.mudar_cena(CAMINHOS_FASES[num_fase])


func _on_ajuda_fase_pressed(num_fase: int) -> void:
	popup_fases.hide()
	Audio.tocar_efeito(Audio.sfx_botao)
	tela_ajuda.abrir(num_fase, false)


func _on_novo_jogo_pressed() -> void:
	Audio.tocar_efeito(Audio.sfx_botao)
	Progresso.resetar()
	Transicao.mudar_cena("res://fases/fase_1.tscn")


func _on_sair_pressed() -> void:
	Audio.tocar_efeito(Audio.sfx_botao)
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()
