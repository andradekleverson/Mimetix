extends Node

const CAMINHO_SAVE := "user://progresso.cfg"
var fase_desbloqueada: int = 1
var motivo_derrota: String = ""
var ultima_fase_jogada: String = "res://fases/fase_1.tscn"
var proxima_fase: String = "res://fases/fase_2.tscn"


func _ready() -> void:
	carregar()


func desbloquear_fase(numero: int) -> void:
	if numero > fase_desbloqueada:
		fase_desbloqueada = numero
		salvar()


func definir_ultima_fase(caminho_cena: String) -> void:
	if caminho_cena != "" and ResourceLoader.exists(caminho_cena):
		ultima_fase_jogada = caminho_cena
		salvar()


func resetar() -> void:
	fase_desbloqueada = 1
	motivo_derrota = ""
	ultima_fase_jogada = "res://fases/fase_1.tscn"
	salvar()


func salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progresso", "fase_desbloqueada", fase_desbloqueada)
	cfg.set_value("progresso", "ultima_fase_jogada", ultima_fase_jogada)
	cfg.save(CAMINHO_SAVE)


func carregar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CAMINHO_SAVE) == OK:
		fase_desbloqueada = cfg.get_value("progresso", "fase_desbloqueada", 1)
		var salva_fase: String = cfg.get_value("progresso", "ultima_fase_jogada", "res://fases/fase_1.tscn")
		if salva_fase != "" and ResourceLoader.exists(salva_fase):
			ultima_fase_jogada = salva_fase
