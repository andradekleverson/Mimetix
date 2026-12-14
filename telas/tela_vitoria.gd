extends Control

@onready var vbox: VBoxContainer = $CenterContainer/VBoxContainer
@onready var btn_menu: Button = $CenterContainer/VBoxContainer/BtnMenu


func _ready() -> void:
	btn_menu.pressed.connect(_on_menu_pressed)
	_garantir_botao_jogar_novamente()


func _garantir_botao_jogar_novamente() -> void:
	# Se já existir o botão na cena, não duplica
	var btn_existente := vbox.get_node_or_null("BtnTentarNovamente") as Button
	if btn_existente:
		if not btn_existente.pressed.is_connected(_on_btn_tentar_novamente_pressed):
			btn_existente.pressed.connect(_on_btn_tentar_novamente_pressed)
		return

	# Se não existir na cena, cria por código acima do botão Menu
	var btn_jogar := Button.new()
	btn_jogar.name = "BtnJogarNovamente"
	btn_jogar.text = "JOGAR FASE NOVAMENTE"
	btn_jogar.custom_minimum_size = btn_menu.custom_minimum_size
	btn_jogar.focus_mode = Control.FOCUS_NONE
	btn_jogar.pressed.connect(_on_btn_tentar_novamente_pressed)

	vbox.add_child(btn_jogar)
	vbox.move_child(btn_jogar, btn_menu.get_index())


func _on_menu_pressed() -> void:
	Audio.tocar_efeito(Audio.sfx_botao)
	Transicao.mudar_cena("res://telas/menu.tscn")


func _on_btn_tentar_novamente_pressed() -> void:
	Audio.tocar_efeito(Audio.sfx_botao)
	if Progresso.ultima_fase_jogada != "":
		Transicao.mudar_cena(Progresso.ultima_fase_jogada)


func _on_btn_proxima_fase_pressed() -> void:
	Audio.tocar_efeito(Audio.sfx_botao)
	Transicao.mudar_cena(Progresso.proxima_fase)
