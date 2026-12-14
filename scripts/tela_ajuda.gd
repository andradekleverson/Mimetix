extends CanvasLayer
class_name TelaAjuda

signal fechada

var _pausar_ao_abrir: bool = true

var overlay: ColorRect
var lbl_titulo: Label
var lbl_controles: Label
var lbl_objetivo: Label

const OBJETIVOS_FASE := {
	1: "Esconda-se atrás dos móveis para não ser visto, espere o alvo se distrair, copie a aparência dele com [E] e escape pelo elevador.",
	2: "Vá até o elevador primeiro para identificar o alvo autorizado. Depois volte, copie a aparência dele com [E] e fuja.",
	3: "Observe a patrulha dos tripulantes, identifique o alvo correto no elevador, copie a aparência dele com [E] e escape sem ser descoberto.",
	4: "Identifique o alvo no elevador, copie a aparência dele com [E] e use [ESPAÇO] para derrubar o móvel que bloqueia a saída.",
	5: "Derrube 3 tanques de amostras no Cientista usando [ESPAÇO] (evite atacá-lo quando estiver brilhando invulnerável), copie a aparência dele com [E] e fuja!"
}


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_ui()
	visible = false


func _construir_ui() -> void:
	overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.0, 0.0, 0.0, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(centro)

	var caixa := PanelContainer.new()
	caixa.custom_minimum_size = Vector2(480, 310)
	caixa.add_theme_stylebox_override("panel", _criar_estilo(Color(0.07, 0.1, 0.15, 0.97), Color("#8BD8CC"), 12))
	centro.add_child(caixa)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 26)
	margem.add_theme_constant_override("margin_right", 26)
	margem.add_theme_constant_override("margin_top", 20)
	margem.add_theme_constant_override("margin_bottom", 18)
	caixa.add_child(margem)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margem.add_child(vbox)

	lbl_titulo = Label.new()
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_size_override("font_size", 22)
	lbl_titulo.add_theme_color_override("font_color", Color("#8BD8CC"))
	vbox.add_child(lbl_titulo)

	# 1. CONTROLES (antes do conteúdo principal)
	var lbl_sub_controles := Label.new()
	lbl_sub_controles.text = "CONTROLES"
	lbl_sub_controles.add_theme_font_size_override("font_size", 13)
	lbl_sub_controles.add_theme_color_override("font_color", Color(0.65, 0.9, 0.85))
	vbox.add_child(lbl_sub_controles)

	lbl_controles = Label.new()
	lbl_controles.add_theme_font_size_override("font_size", 14)
	lbl_controles.add_theme_color_override("font_color", Color(0.95, 0.98, 0.98))
	vbox.add_child(lbl_controles)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	# 2. CONTEÚDO PRINCIPAL (Objetivo da fase)
	var lbl_sub_obj := Label.new()
	lbl_sub_obj.text = "OBJETIVO DA FASE"
	lbl_sub_obj.add_theme_font_size_override("font_size", 13)
	lbl_sub_obj.add_theme_color_override("font_color", Color(0.65, 0.9, 0.85))
	vbox.add_child(lbl_sub_obj)

	lbl_objetivo = Label.new()
	lbl_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_objetivo.add_theme_font_size_override("font_size", 15)
	lbl_objetivo.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	vbox.add_child(lbl_objetivo)

	# Espaçador para manter o X sempre embaixo
	var espaco := Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(espaco)

	# 3. BOTÃO "X" EMBAIXO
	var btn_fechar := Button.new()
	btn_fechar.text = "X"
	btn_fechar.custom_minimum_size = Vector2(44, 44)
	btn_fechar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_fechar.focus_mode = Control.FOCUS_NONE
	btn_fechar.add_theme_font_size_override("font_size", 18)
	btn_fechar.add_theme_stylebox_override("normal", _criar_estilo(Color(0.25, 0.08, 0.1, 0.95), Color(1.0, 0.45, 0.45), 22))
	btn_fechar.add_theme_stylebox_override("hover", _criar_estilo(Color(0.45, 0.12, 0.15, 1.0), Color(1.0, 0.6, 0.6), 22))
	btn_fechar.add_theme_stylebox_override("pressed", _criar_estilo(Color(0.18, 0.05, 0.07, 1.0), Color(1.0, 0.45, 0.45), 22))
	btn_fechar.pressed.connect(fechar)
	vbox.add_child(btn_fechar)


func _criar_estilo(cor_fundo: Color, cor_borda: Color, raio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor_fundo
	s.border_color = cor_borda
	s.set_border_width_all(2)
	s.set_corner_radius_all(raio)
	return s


func abrir(numero_fase: int, pausar_jogo: bool = true) -> void:
	_pausar_ao_abrir = pausar_jogo
	lbl_titulo.text = "FASE %d" % numero_fase

	var txt_controles := "• A / D  →  Andar\n• E  →  Copiar aparência"
	if numero_fase >= 4:
		txt_controles += "\n• ESPAÇO  →  Derrubar amostras"
	txt_controles += "\n• ESC  →  Pausar"
	lbl_controles.text = txt_controles

	lbl_objetivo.text = OBJETIVOS_FASE.get(numero_fase, OBJETIVOS_FASE[1])

	visible = true
	if _pausar_ao_abrir:
		get_tree().paused = true


func fechar() -> void:
	if not visible:
		return
	Audio.tocar_efeito(Audio.sfx_botao)
	visible = false

	if _pausar_ao_abrir:
		# Só despausa se não houver uma cutscene visível rodando (ex: Fase 5)
		var cena := get_tree().current_scene
		var cutscene := cena.find_child("CutsceneUI", true, false) if cena else null
		if not (cutscene and cutscene is CanvasLayer and cutscene.visible):
			get_tree().paused = false

	fechada.emit()
