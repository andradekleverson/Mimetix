extends Area2D
class_name Esconderijo

@export var textura_movel: Texture2D
@export var largura: float = 340.0
@export var altura: float = 170.0
@export var margem_borda: float = 20.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var colisao: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("esconderijos")
	aplicar_dimensoes()


func aplicar_dimensoes() -> void:
	if textura_movel:
		sprite.texture = textura_movel

	sprite.centered = false
	sprite.position = Vector2(0.0, -altura)

	if sprite.texture:
		var tex_w := float(sprite.texture.get_width())
		var tex_h := float(sprite.texture.get_height())
		sprite.scale = Vector2(largura / tex_w, altura / tex_h)

	if colisao.shape is RectangleShape2D:
		var ret := (colisao.shape as RectangleShape2D).duplicate() as RectangleShape2D
		ret.size = Vector2(largura, altura)
		colisao.shape = ret
		colisao.position = Vector2(largura / 2.0, -altura / 2.0)


func jogador_esta_escondido(jogador_x: float) -> bool:
	return global_position.x <= jogador_x - margem_borda and jogador_x + margem_borda <= global_position.x + largura
