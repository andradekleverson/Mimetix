extends Control

@onready var sub_titulo: Label = $CenterContainer/VBoxContainer/SubTitulo


func _ready() -> void:
	if Progresso.ultima_fase_jogada == "res://fases/fase_5.tscn":
		if Progresso.motivo_derrota == "sem_armarios":
			sub_titulo.text = "Você desperdiçou os armários! Espere o Cientista passar perto para derrubá-los."
		else:
			sub_titulo.text = "O cientista te capturou!"


func _on_btn_tentar_novamente_pressed() -> void:
	Audio.tocar_efeito(Audio.sfx_botao)
	Transicao.mudar_cena(Progresso.ultima_fase_jogada)


func _on_btn_menu_pressed() -> void:
	Audio.tocar_efeito(Audio.sfx_botao)
	Transicao.mudar_cena("res://telas/menu.tscn")
