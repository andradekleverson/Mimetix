extends CanvasLayer

var _aviso_id: int = 0
var _numero_fase: int = 1
var _textura_alvo: Texture2D = null
var _bloqueado: bool = false

var raiz: Control
var lbl_fase: Label
var lbl_forma: Label
var lbl_aviso: Label
var painel_aviso: PanelContainer
var lbl_derrubar: Label
var lbl_suspeita_pct: Label
var barra_suspeita: ProgressBar
var estilo_barra: StyleBoxFlat

var btn_pausar: Button
var btn_ajuda: Button
var retrato_alvo: TextureRect
var icone_cadeado: Control
var lbl_status_cracha: Label
var tela_ajuda: TelaAjuda


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Esconde os nós antigos da cena caso ainda existam
	for nome_antigo in ["MargemTopo", "LblAviso"]:
		var n := get_node_or_null(nome_antigo)
		if n and n is CanvasItem:
			n.visible = false

	_construir_hud()
	atualizar_suspeita(0.0)


func _construir_hud() -> void:
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	# --- TOPO ESQUERDO: FASE X + BARRA DE SUSPEITA + DISFARCE ---
	var vbox_esq := VBoxContainer.new()
	vbox_esq.position = Vector2(20, 14)
	vbox_esq.add_theme_constant_override("separation", 5)
	vbox_esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(vbox_esq)

	lbl_fase = Label.new()
	lbl_fase.text = "FASE 1"
	lbl_fase.add_theme_font_size_override("font_size", 24)
	lbl_fase.add_theme_color_override("font_color", Color("#8BD8CC"))
	lbl_fase.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lbl_fase.add_theme_constant_override("outline_size", 4)
	vbox_esq.add_child(lbl_fase)

	var linha_suspeita := HBoxContainer.new()
	linha_suspeita.add_theme_constant_override("separation", 8)
	linha_suspeita.alignment = BoxContainer.ALIGNMENT_BEGIN
	linha_suspeita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox_esq.add_child(linha_suspeita)

	var lbl_suspeita_titulo := Label.new()
	lbl_suspeita_titulo.text = "SUSPEITA:"
	lbl_suspeita_titulo.add_theme_font_size_override("font_size", 14)
	lbl_suspeita_titulo.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	lbl_suspeita_titulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lbl_suspeita_titulo.add_theme_constant_override("outline_size", 3)
	linha_suspeita.add_child(lbl_suspeita_titulo)

	barra_suspeita = ProgressBar.new()
	barra_suspeita.custom_minimum_size = Vector2(300, 20)
	barra_suspeita.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra_suspeita.min_value = 0.0
	barra_suspeita.max_value = 100.0
	barra_suspeita.show_percentage = false

	var fundo_barra := StyleBoxFlat.new()
	fundo_barra.bg_color = Color(0.08, 0.1, 0.14, 0.85)
	fundo_barra.border_color = Color("#8BD8CC", 0.45)
	fundo_barra.set_border_width_all(1)
	fundo_barra.set_corner_radius_all(4)
	barra_suspeita.add_theme_stylebox_override("background", fundo_barra)

	estilo_barra = StyleBoxFlat.new()
	estilo_barra.bg_color = Color("#00E676")
	estilo_barra.set_corner_radius_all(4)
	barra_suspeita.add_theme_stylebox_override("fill", estilo_barra)
	linha_suspeita.add_child(barra_suspeita)

	lbl_suspeita_pct = Label.new()
	lbl_suspeita_pct.text = "0%"
	lbl_suspeita_pct.custom_minimum_size = Vector2(40, 0)
	lbl_suspeita_pct.add_theme_font_size_override("font_size", 14)
	lbl_suspeita_pct.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	lbl_suspeita_pct.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lbl_suspeita_pct.add_theme_constant_override("outline_size", 3)
	linha_suspeita.add_child(lbl_suspeita_pct)

	lbl_forma = Label.new()
	lbl_forma.text = "DISFARCE ATUAL: Nenhum"
	lbl_forma.add_theme_font_size_override("font_size", 15)
	lbl_forma.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	lbl_forma.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lbl_forma.add_theme_constant_override("outline_size", 3)
	vbox_esq.add_child(lbl_forma)

	# --- TOPO DIREITO: PAUSAR [ESC] + CRACHÁ + BOTÃO "?" ---
	var vbox_dir := VBoxContainer.new()
	vbox_dir.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	vbox_dir.offset_left = -220
	vbox_dir.offset_top = 14
	vbox_dir.offset_right = -20
	vbox_dir.offset_bottom = 160
	vbox_dir.alignment = BoxContainer.ALIGNMENT_BEGIN
	vbox_dir.add_theme_constant_override("separation", 8)
	vbox_dir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(vbox_dir)

	btn_pausar = Button.new()
	btn_pausar.text = "PAUSAR [ESC]"
	btn_pausar.focus_mode = Control.FOCUS_NONE
	btn_pausar.size_flags_horizontal = Control.SIZE_SHRINK_END
	btn_pausar.add_theme_font_size_override("font_size", 14)
	btn_pausar.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.08, 0.12, 0.16, 0.85), Color("#8BD8CC")))
	btn_pausar.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.14, 0.22, 0.28, 0.95), Color("#8BD8CC")))
	btn_pausar.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.05, 0.08, 0.12, 1.0), Color("#8BD8CC")))
	btn_pausar.pressed.connect(_ao_clicar_pausar)
	vbox_dir.add_child(btn_pausar)

	var hbox_cracha := HBoxContainer.new()
	hbox_cracha.alignment = BoxContainer.ALIGNMENT_END
	hbox_cracha.add_theme_constant_override("separation", 8)
	hbox_cracha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox_dir.add_child(hbox_cracha)

	# Crachá / Credencial em código
	var cracha := PanelContainer.new()
	cracha.custom_minimum_size = Vector2(72, 84)
	cracha.add_theme_stylebox_override("panel", _criar_estilo_cracha())
	hbox_cracha.add_child(cracha)

	var vbox_cracha := VBoxContainer.new()
	vbox_cracha.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox_cracha.add_theme_constant_override("separation", 2)
	cracha.add_child(vbox_cracha)

	lbl_status_cracha = Label.new()
	lbl_status_cracha.text = "ALVO"
	lbl_status_cracha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_status_cracha.add_theme_font_size_override("font_size", 10)
	lbl_status_cracha.add_theme_color_override("font_color", Color("#8BD8CC"))
	vbox_cracha.add_child(lbl_status_cracha)

	var moldura_retrato := Control.new()
	moldura_retrato.custom_minimum_size = Vector2(54, 54)
	moldura_retrato.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox_cracha.add_child(moldura_retrato)

	retrato_alvo = TextureRect.new()
	retrato_alvo.set_anchors_preset(Control.PRESET_FULL_RECT)
	retrato_alvo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato_alvo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	moldura_retrato.add_child(retrato_alvo)

	icone_cadeado = Control.new()
	icone_cadeado.set_anchors_preset(Control.PRESET_FULL_RECT)
	icone_cadeado.draw.connect(_desenhar_cadeado)
	icone_cadeado.visible = false
	moldura_retrato.add_child(icone_cadeado)

	# Botão "?" clicável
	btn_ajuda = Button.new()
	btn_ajuda.text = "?"
	btn_ajuda.custom_minimum_size = Vector2(36, 36)
	btn_ajuda.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_ajuda.focus_mode = Control.FOCUS_NONE
	btn_ajuda.add_theme_font_size_override("font_size", 18)
	btn_ajuda.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.08, 0.12, 0.16, 0.85), Color("#8BD8CC"), 18))
	btn_ajuda.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.16, 0.28, 0.34, 0.95), Color("#8BD8CC"), 18))
	btn_ajuda.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.05, 0.08, 0.12, 1.0), Color("#8BD8CC"), 18))
	btn_ajuda.pressed.connect(_abrir_ajuda)
	hbox_cracha.add_child(btn_ajuda)

	# --- CENTRO SUPERIOR: AVISOS ---
	painel_aviso = PanelContainer.new()
	painel_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	painel_aviso.offset_left = -280
	painel_aviso.offset_right = 280
	painel_aviso.offset_top = 74
	painel_aviso.offset_bottom = 110
	painel_aviso.visible = false
	painel_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_aviso.add_theme_stylebox_override("panel", _criar_estilo_botao(Color(0.04, 0.06, 0.1, 0.82), Color(0.55, 0.85, 0.8, 0.5), 8))
	raiz.add_child(painel_aviso)

	lbl_aviso = Label.new()
	lbl_aviso.text = ""
	lbl_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_aviso.add_theme_font_size_override("font_size", 15)
	lbl_aviso.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	painel_aviso.add_child(lbl_aviso)

	# --- RODAPÉ ESQUERDO: CONTROLES ---
	var vbox_rodape := VBoxContainer.new()
	vbox_rodape.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	vbox_rodape.offset_left = 20
	vbox_rodape.offset_top = -90
	vbox_rodape.offset_right = 340
	vbox_rodape.offset_bottom = -14
	vbox_rodape.alignment = BoxContainer.ALIGNMENT_END
	vbox_rodape.add_theme_constant_override("separation", 3)
	vbox_rodape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(vbox_rodape)

	vbox_rodape.add_child(_criar_label_controle("A / D  →  Andar"))
	vbox_rodape.add_child(_criar_label_controle("E  →  Copiar aparência"))

	lbl_derrubar = _criar_label_controle("ESPAÇO  →  Derrubar amostras")
	lbl_derrubar.visible = false
	vbox_rodape.add_child(lbl_derrubar)

	# --- TELA DE AJUDA "?" ---
	tela_ajuda = TelaAjuda.new()
	add_child(tela_ajuda)


func _desenhar_cadeado() -> void:
	var c := icone_cadeado.size * 0.5
	icone_cadeado.draw_arc(Vector2(c.x, c.y - 7), 9.0, PI, TAU, 16, Color(0.85, 0.88, 0.92), 3.0)
	icone_cadeado.draw_rect(Rect2(c.x - 13, c.y - 6, 26, 21), Color(0.92, 0.72, 0.22), true)
	icone_cadeado.draw_rect(Rect2(c.x - 13, c.y - 6, 26, 21), Color(0.25, 0.18, 0.05), false, 2.0)
	icone_cadeado.draw_circle(Vector2(c.x, c.y + 3), 3.0, Color(0.15, 0.12, 0.08))
	icone_cadeado.draw_line(Vector2(c.x, c.y + 4), Vector2(c.x, c.y + 10), Color(0.15, 0.12, 0.08), 2.5)


func _criar_label_controle(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color(0.92, 0.96, 0.95, 0.92))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 3)
	return l


func _criar_estilo_botao(cor_fundo: Color, cor_borda: Color, raio: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor_fundo
	s.border_color = cor_borda
	s.set_border_width_all(2)
	s.set_corner_radius_all(raio)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


func _criar_estilo_cracha() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.12, 0.17, 0.9)
	s.border_color = Color("#8BD8CC")
	s.set_border_width_all(2)
	s.border_width_top = 6
	s.set_corner_radius_all(8)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


func _atualizar_cracha() -> void:
	if _bloqueado:
		retrato_alvo.visible = false
		icone_cadeado.visible = true
		icone_cadeado.queue_redraw()
		lbl_status_cracha.text = "BLOQUEADO"
		lbl_status_cracha.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	else:
		retrato_alvo.texture = _textura_alvo
		retrato_alvo.visible = true
		icone_cadeado.visible = false
		lbl_status_cracha.text = "ALVO"
		lbl_status_cracha.add_theme_color_override("font_color", Color("#8BD8CC"))


func _ao_clicar_pausar() -> void:
	if tela_ajuda.visible:
		return
	var cena := get_tree().current_scene
	if cena:
		var menu_pausa := cena.find_child("MenuPausa", true, false)
		if menu_pausa and menu_pausa.has_method("alternar_pausa"):
			menu_pausa.alternar_pausa()
			return
	var ev := InputEventAction.new()
	ev.action = "pausar"
	ev.pressed = true
	Input.parse_input_event(ev)


func _abrir_ajuda() -> void:
	if tela_ajuda.visible:
		return
	Audio.tocar_efeito(Audio.sfx_botao)
	tela_ajuda.abrir(_numero_fase, true)


# --- MÉTODOS PÚBLICOS (CHAMADOS PELA FASE_BASE) ---

func configurar_fase(titulo: String, numero: int, textura_alvo: Texture2D, bloqueado: bool) -> void:
	_numero_fase = numero
	_textura_alvo = textura_alvo
	_bloqueado = bloqueado
	definir_fase(titulo)
	lbl_derrubar.visible = numero >= 4
	_atualizar_cracha()
	# Abre automaticamente no início de cada fase até clicar no X
	tela_ajuda.call_deferred("abrir", numero, true)


func definir_fase(texto: String) -> void:
	lbl_fase.text = texto


func atualizar_forma(nome_forma: String) -> void:
	if nome_forma == "Alien" or nome_forma == "":
		lbl_forma.text = "DISFARCE ATUAL: Nenhum"
	else:
		lbl_forma.text = "DISFARCE ATUAL: " + nome_forma


func atualizar_suspeita(valor: float) -> void:
	var v := clampf(valor, 0.0, 100.0)
	barra_suspeita.value = v
	lbl_suspeita_pct.text = "%d%%" % int(round(v))

	if estilo_barra:
		if v < 50.0:
			estilo_barra.bg_color = Color("#00E676") # verde vibrante
		else:
			estilo_barra.bg_color = Color("#FF1744") # vermelho vibrante


func atualizar_botao_copiar(_texto: String, bloqueado: bool = false) -> void:
	_bloqueado = bloqueado
	_atualizar_cracha()


func mostrar_aviso(texto: String, duracao: float = 2.5) -> void:
	_aviso_id += 1
	var id_atual := _aviso_id
	lbl_aviso.text = texto
	painel_aviso.visible = texto != ""

	if duracao > 0.0 and texto != "":
		await get_tree().create_timer(duracao).timeout
		if id_atual == _aviso_id:
			lbl_aviso.text = ""
			painel_aviso.visible = false
