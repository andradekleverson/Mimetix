extends CanvasLayer

@onready var fundo_preto: ColorRect = $FundoPreto

var em_transicao := false


func _ready() -> void:
	# Faz a transição funcionar mesmo quando o jogo estiver pausado (ex: na cutscene)
	process_mode = Node.PROCESS_MODE_ALWAYS
	fundo_preto.color.a = 0.0
	fundo_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE


func mudar_cena(caminho_cena: String, duracao: float = 0.35) -> void:
	if em_transicao:
		return

	em_transicao = true
	fundo_preto.mouse_filter = Control.MOUSE_FILTER_STOP

	# 1. Escurece a tela (Fade Out)
	var tween_entrada := create_tween()
	tween_entrada.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween_entrada.tween_property(fundo_preto, "color:a", 1.0, duracao)
	await tween_entrada.finished

	# 2. Troca a cena (e garante que o jogo não fique pausado na troca)
	get_tree().paused = false
	get_tree().change_scene_to_file(caminho_cena)

	# 3. Clareia a nova tela (Fade In)
	var tween_saida := create_tween()
	tween_saida.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween_saida.tween_property(fundo_preto, "color:a", 0.0, duracao)
	await tween_saida.finished

	fundo_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	em_transicao = false
