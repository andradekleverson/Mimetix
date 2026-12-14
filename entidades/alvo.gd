extends Node2D
class_name Alvo

@export var animacoes_alvo: SpriteFrames
@export var e_alvo_correto: bool = true
@export var nome_disfarce: String = ""
@export var raio_patrulha: float = 180.0
@export var velocidade: float = 90.0
@export var tempo_patrulha: float = 4.0
@export var tempo_distraido: float = 3.0
@export var altura: float = 220.0

var x_min: float = 0.0
var x_max: float = 0.0
var direcao: float = 1.0
var estado: String = "patrulha" # "patrulha" ou "distraido"
var timer: float = 0.0

@onready var sprite_alvo: AnimatedSprite2D = $SpriteAlvo
@onready var lbl_distraido: Label = $LblDistraido


func _ready() -> void:
	add_to_group("alvos")
	x_min = position.x - raio_patrulha
	x_max = position.x + raio_patrulha
	if animacoes_alvo:
		sprite_alvo.sprite_frames = animacoes_alvo
	ajustar_sprite()
	lbl_distraido.visible = false
	sprite_alvo.flip_h = direcao < 0.0
	sprite_alvo.play("walking")


func ajustar_sprite() -> void:
	var tex := obter_textura_disfarce()
	if tex:
		var tex_h := float(tex.get_height())
		var escala_y := altura / tex_h
		sprite_alvo.scale = Vector2(escala_y, escala_y)
		sprite_alvo.position = Vector2(0.0, -altura / 2.0)

	lbl_distraido.text = "..."
	lbl_distraido.add_theme_font_size_override("font_size", 38)
	lbl_distraido.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	lbl_distraido.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl_distraido.add_theme_constant_override("outline_size", 8)
	lbl_distraido.position = Vector2(-22.0, -altura - 52.0)


func obter_textura_disfarce() -> Texture2D:
	if not sprite_alvo.sprite_frames:
		return null
	if sprite_alvo.sprite_frames.has_animation("soneca") and sprite_alvo.sprite_frames.get_frame_count("soneca") > 0:
		return sprite_alvo.sprite_frames.get_frame_texture("soneca", 0)
	if sprite_alvo.sprite_frames.has_animation("walking") and sprite_alvo.sprite_frames.get_frame_count("walking") > 0:
		return sprite_alvo.sprite_frames.get_frame_texture("walking", 0)
	return null


func atualizar(dt: float) -> void:
	timer += dt

	if estado == "distraido":
		if sprite_alvo.animation != "soneca":
			sprite_alvo.play("soneca")
		if timer >= tempo_distraido:
			estado = "patrulha"
			timer = 0.0
			lbl_distraido.visible = false
			sprite_alvo.play("walking")
	else:
		if sprite_alvo.animation != "walking":
			sprite_alvo.play("walking")
		position.x += direcao * velocidade * dt
		if position.x >= x_max:
			position.x = x_max
			direcao = -1.0
		elif position.x <= x_min:
			position.x = x_min
			direcao = 1.0

		sprite_alvo.flip_h = direcao < 0.0

		if timer >= tempo_patrulha:
			estado = "distraido"
			timer = 0.0
			lbl_distraido.visible = true
			sprite_alvo.play("soneca")


func esta_distraido() -> bool:
	return estado == "distraido"


func pode_ver(jogador_x: float, distancia_visao: float) -> bool:
	if esta_distraido():
		return false
	var dx := jogador_x - global_position.x
	return absf(dx) < distancia_visao and (dx * direcao > 0.0)
