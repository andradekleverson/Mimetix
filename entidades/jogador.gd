extends Node2D
class_name Jogador

@export var velocidade: float = 185.0
@export var alt_alien: float = 120.0
@export var fator_largura_alien: float = 1.0
@export var alt_disfarce: float = 220.0

var direcao: float = 1.0
var disfarce: bool = false
var escondido: bool = false

@onready var sprite_alien: AnimatedSprite2D = $SpriteAlien
@onready var sprite_disfarce: AnimatedSprite2D = $SpriteDisfarce


func _ready() -> void:
	ajustar_sprites()
	sprite_alien.visible = true
	sprite_disfarce.visible = false
	sprite_alien.flip_h = false
	sprite_disfarce.flip_h = false
	sprite_alien.modulate.a = 1.0
	sprite_disfarce.modulate.a = 1.0
	modulate = Color.WHITE
	sprite_alien.play("idle")


func ajustar_sprites() -> void:
	_ajustar_proporcional_animado(sprite_alien, alt_alien, fator_largura_alien)
	_ajustar_proporcional_animado(sprite_disfarce, alt_disfarce, 1.0)


func _obter_primeira_textura(sprite: AnimatedSprite2D) -> Texture2D:
	if not sprite.sprite_frames:
		return null
	for nome in ["idle", "walking", "soneca"]:
		if sprite.sprite_frames.has_animation(nome) and sprite.sprite_frames.get_frame_count(nome) > 0:
			return sprite.sprite_frames.get_frame_texture(nome, 0)
	for nome in sprite.sprite_frames.get_animation_names():
		if sprite.sprite_frames.get_frame_count(nome) > 0:
			return sprite.sprite_frames.get_frame_texture(nome, 0)
	return null


func _ajustar_proporcional_animado(sprite: AnimatedSprite2D, altura: float, mult_largura: float) -> void:
	var tex := _obter_primeira_textura(sprite)
	if not tex:
		return
	var tex_h := float(tex.get_height())
	var escala_y := altura / tex_h
	sprite.scale = Vector2(escala_y * mult_largura, escala_y)
	sprite.position = Vector2(0.0, -altura / 2.0)


func atualizar_movimento(dt: float, largura_mapa: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		position.x += dir * velocidade * dt
		position.x = clampf(position.x, 30.0, largura_mapa - 30.0)
		direcao = -1.0 if dir < 0.0 else 1.0
		sprite_alien.flip_h = direcao < 0.0
		sprite_disfarce.flip_h = direcao < 0.0
		if sprite_alien.animation != "walking":
			sprite_alien.play("walking")
		if disfarce and sprite_disfarce.sprite_frames and sprite_disfarce.sprite_frames.has_animation("walking"):
			if not sprite_disfarce.is_playing() or sprite_disfarce.animation != "walking":
				sprite_disfarce.play("walking")
	else:
		if sprite_alien.animation != "idle":
			sprite_alien.play("idle")
		if disfarce and sprite_disfarce.sprite_frames:
			sprite_disfarce.pause()
			sprite_disfarce.frame = 0


func aplicar_escondido(esta_escondido: bool) -> void:
	escondido = esta_escondido
	sprite_alien.modulate.a = 0.65 if (not disfarce and escondido) else 1.0
	sprite_disfarce.modulate.a = 0.8 if (disfarce and escondido) else 1.0


func ativar_disfarce(novas_animacoes: SpriteFrames = null) -> void:
	disfarce = true
	if novas_animacoes:
		sprite_disfarce.sprite_frames = novas_animacoes
		_ajustar_proporcional_animado(sprite_disfarce, alt_disfarce, 1.0)
		if sprite_disfarce.sprite_frames.has_animation("walking"):
			sprite_disfarce.animation = "walking"
			sprite_disfarce.frame = 0
			sprite_disfarce.pause()
	sprite_alien.visible = false
	sprite_disfarce.visible = true
