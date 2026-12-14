extends Area2D
class_name Elevador

@export var textura_elevador: Texture2D
@export var largura: float = 140.0
@export var altura: float = 240.0
@export var proxima_fase: String = "res://telas/tela_final.tscn"
@export var bloqueado_por_objeto: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var colisao: CollisionShape2D = $CollisionShape2D
@onready var lbl_saida: Label = $LblSaida


func _ready() -> void:
	add_to_group("elevadores")
	aplicar_dimensoes()


func aplicar_dimensoes() -> void:
	if textura_elevador:
		sprite.texture = textura_elevador

	sprite.centered = false
	sprite.position = Vector2(0.0, -altura)

	if sprite.texture:
		var tex_w := float(sprite.texture.get_width())
		var tex_h := float(sprite.texture.get_height())
		sprite.scale = Vector2(largura / tex_w, altura / tex_h)

	lbl_saida.position = Vector2(largura / 2.0 - 25.0, -altura - 28.0)

	if colisao.shape is RectangleShape2D:
		var ret := (colisao.shape as RectangleShape2D).duplicate() as RectangleShape2D
		ret.size = Vector2(largura, altura)
		colisao.shape = ret
		colisao.position = Vector2(largura / 2.0, -altura / 2.0)


func jogador_alcancou(jogador_x: float) -> bool:
	return jogador_x + 20.0 >= global_position.x
