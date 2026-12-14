extends Control

@export var caminho_fase_5: String = "res://fases/fase_5.tscn"
@export var texto_jogar_novamente: String = "JOGAR FASE NOVAMENTE"

@onready var btn_menu: BaseButton = $BtnMenu
@onready var btn_jogar_novamente: BaseButton = $BtnJogarNovamente


func _ready() -> void:
	Audio.tocar_musica(Audio.musica_fase_final)

	if btn_jogar_novamente:
		if btn_jogar_novamente is Button:
			(btn_jogar_novamente as Button).text = texto_jogar_novamente
		if not btn_jogar_novamente.pressed.is_connected(_on_btn_jogar_novamente_pressed):
			btn_jogar_novamente.pressed.connect(_on_btn_jogar_novamente_pressed)

	if btn_menu and not btn_menu.pressed.is_connected(_on_btn_menu_pressed):
		btn_menu.pressed.connect(_on_btn_menu_pressed)


func _on_btn_jogar_novamente_pressed() -> void:
	Audio.parar_musica()
	Audio.tocar_efeito(Audio.sfx_botao)

	var destino := ""
	if caminho_fase_5 != "" and ResourceLoader.exists(caminho_fase_5):
		destino = caminho_fase_5
	elif Progresso.ultima_fase_jogada != "" and ResourceLoader.exists(Progresso.ultima_fase_jogada):
		destino = Progresso.ultima_fase_jogada

	if destino != "":
		Transicao.mudar_cena(destino)


func _on_btn_menu_pressed() -> void:
	Audio.tocar_efeito(Audio.sfx_botao)
	Transicao.mudar_cena("res://telas/menu.tscn")
