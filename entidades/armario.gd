extends Node2D
class_name Armario

signal derrubado(armario: Armario)

@export var textura_armario: Texture2D
@export var som_quebrar: AudioStream
@export var altura: float = 160.0
@export var deslocamento_y: float = 0.0 # positivo desce o sprite abaixo do chão
@export_range(0.0, 2.0, 0.05) var saturacao: float = 1.0 # menor que 1.0 tira saturação
@export var distancia_interacao: float = 130.0
@export var bloqueia_elevador: bool = false

var caiu: bool = false
var tempo_brilho: float = 0.0

@onready var sprite: Sprite2D = $SpriteArmario


func _ready() -> void:
	add_to_group("armarios")
	if textura_armario:
		sprite.texture = textura_armario
	ajustar_sprite()
	aplicar_saturacao()

	if bloqueia_elevador:
		var elevador := get_parent().get_node_or_null("Elevador")
		if elevador:
			elevador.bloqueado_por_objeto = true


func ajustar_sprite() -> void:
	if sprite.texture:
		var tex_h := float(sprite.texture.get_height())
		var escala := altura / tex_h
		sprite.scale = Vector2(escala, escala)
		sprite.position = Vector2(0.0, -altura / 2.0 + deslocamento_y)


func aplicar_saturacao() -> void:
	if is_equal_approx(saturacao, 1.0):
		return
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float saturacao = 1.0;

void fragment() {
	float cinza = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(vec3(cinza), COLOR.rgb, saturacao);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("saturacao", saturacao)
	sprite.material = mat


func _process(delta: float) -> void:
	if caiu:
		return

	var jogador := get_parent().get_node_or_null("Jogador") as Node2D
	if not jogador:
		return

	var perto := absf(jogador.global_position.x - global_position.x) < distancia_interacao
	if perto:
		# Brilho suave e lento quando o jogador está perto
		tempo_brilho += delta * 3.5
		var pulso := 1.0 + (sin(tempo_brilho) * 0.2 + 0.2)
		sprite.modulate = Color(pulso, pulso, pulso, 1.0)

		if Input.is_action_just_pressed("derrubar"):
			derrubar()
	else:
		sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)


func derrubar() -> void:
	caiu = true
	sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if som_quebrar:
		Audio.tocar_efeito(som_quebrar)
	else:
		Audio.tocar_efeito(Audio.sfx_botao)

	if bloqueia_elevador:
		var elevador := get_parent().get_node_or_null("Elevador")
		if elevador:
			elevador.bloqueado_por_objeto = false

	derrubado.emit(self)

	var tween := create_tween()
	tween.tween_property(self, "rotation_degrees", 90.0, 0.25)
	tween.parallel().tween_property(self, "modulate:a", 0.45, 0.3)
