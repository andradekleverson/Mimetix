extends Node

@export var musica_fases: AudioStream
@export var musica_fase_final: AudioStream
@export var sfx_botao: AudioStream
@export var sfx_copiar: AudioStream
@export var sfx_armario: AudioStream
@export var sfx_derrota: AudioStream
@export var sfx_vitoria: AudioStream

@onready var musica: AudioStreamPlayer = $Musica
@onready var efeito: AudioStreamPlayer = $Efeito


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	musica.volume_db = -10.0
	efeito.volume_db = 4.0
	musica.finished.connect(musica.play)


func tocar_musica(nova_musica: AudioStream) -> void:
	if nova_musica == null:
		return
	musica.stream_paused = false
	if musica.stream == nova_musica and musica.playing:
		return
	musica.stream = nova_musica
	musica.play()


func pausar_musica(pausado: bool) -> void:
	musica.stream_paused = pausado


func parar_musica() -> void:
	musica.stream_paused = false
	musica.stop()


func tocar_efeito(som: AudioStream) -> void:
	if som:
		efeito.stream = som
		efeito.play()


func tocar_efeito_pausando_musica(som: AudioStream, pausa_extra: float = 0.6) -> void:
	if som == null:
		return
	var retomar_depois := musica.playing or musica.stream_paused
	if musica.playing:
		musica.stream_paused = true
	efeito.stream = som
	efeito.play()
	await efeito.finished
	if pausa_extra > 0.0:
		await get_tree().create_timer(pausa_extra).timeout
	if retomar_depois and musica.stream_paused and not get_tree().paused:
		musica.stream_paused = false
