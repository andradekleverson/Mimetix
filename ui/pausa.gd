extends Control

@onready var vbox: VBoxContainer = $CenterContainer/VBoxContainer
@onready var btn_continuar: Button = $CenterContainer/VBoxContainer/BtnContinuar
@onready var btn_reiniciar: Button = $CenterContainer/VBoxContainer/BtnReiniciar
@onready var btn_sair: Button = $CenterContainer/VBoxContainer/BtnSair

var lbl_controles: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_criar_bloco_controles()

	btn_continuar.pressed.connect(_on_continuar_pressed)
	btn_reiniciar.pressed.connect(_on_reiniciar_pressed)
	btn_sair.pressed.connect(_on_sair_pressed)


func _criar_bloco_controles() -> void:
	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.06, 0.1, 0.14, 0.9)
	estilo.border_color = Color("#8BD8CC")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 16
	estilo.content_margin_right = 16
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 10
	painel.add_theme_stylebox_override("panel", estilo)

	var box_texto := VBoxContainer.new()
	box_texto.add_theme_constant_override("separation", 4)
	painel.add_child(box_texto)

	var titulo := Label.new()
	titulo.text = "CONTROLES"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 14)
	titulo.add_theme_color_override("font_color", Color("#8BD8CC"))
	box_texto.add_child(titulo)

	lbl_controles = Label.new()
	lbl_controles.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl_controles.add_theme_font_size_override("font_size", 14)
	lbl_controles.add_theme_color_override("font_color", Color(0.95, 0.98, 0.98))
	box_texto.add_child(lbl_controles)

	vbox.add_child(painel)
	vbox.move_child(painel, 0) # coloca antes dos botões principais
	_atualizar_texto_controles()


func _atualizar_texto_controles() -> void:
	var numero_fase := 1
	var cena := get_tree().current_scene
	if cena and "numero_fase" in cena:
		numero_fase = cena.numero_fase

	var txt := "• A / D  →  Andar\n• E  →  Copiar aparência"
	if numero_fase >= 4:
		txt += "\n• ESPAÇO  →  Derrubar amostras"
	txt += "\n• ESC  →  Pausar / Voltar"
	lbl_controles.text = txt


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausar") and not event.is_echo():
		# Não abre a pausa se a tela "?" estiver aberta
		var cena := get_tree().current_scene
		if cena:
			var hud := cena.get_node_or_null("HUD")
			if hud and "tela_ajuda" in hud and hud.tela_ajuda and hud.tela_ajuda.visible:
				return
		get_viewport().set_input_as_handled()
		alternar_pausa()


func alternar_pausa() -> void:
	var pausado := not get_tree().paused
	if pausado:
		_atualizar_texto_controles()
	get_tree().paused = pausado
	visible = pausado
	mouse_filter = Control.MOUSE_FILTER_STOP if pausado else Control.MOUSE_FILTER_IGNORE
	Audio.pausar_musica(pausado)

	if not pausado:
		get_viewport().gui_release_focus()


func _on_continuar_pressed() -> void:
	call_deferred("_fechar_pausa")


func _fechar_pausa() -> void:
	get_viewport().gui_release_focus()
	get_tree().paused = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Audio.pausar_musica(false)


func _on_reiniciar_pressed() -> void:
	get_viewport().gui_release_focus()
	Audio.parar_musica()
	Audio.tocar_efeito(Audio.sfx_botao)
	get_tree().paused = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Transicao.mudar_cena(get_tree().current_scene.scene_file_path)


func _on_sair_pressed() -> void:
	get_viewport().gui_release_focus()
	get_tree().paused = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Audio.parar_musica()
	Audio.tocar_efeito(Audio.sfx_botao)
	Transicao.mudar_cena("res://telas/menu.tscn")
