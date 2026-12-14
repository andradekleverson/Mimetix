extends CanvasLayer

@onready var label_fala: Label = $CaixaDialogo/LabelFala

var falas: PackedStringArray = [
	"Cientista: Eu sabia que havia um invasor na nave... há fardas repetidas demais andando por aí.",
	"Cientista: Como sou o único autorizado a entrar no laboratório, sei exatamente que você é o invasor.",
	"Alien: Ele é forte demais, não consigo me aproximar pra copiar a aparência dele direto sem que ele me capture...",
	"Alien: Mas há 4 armários com amostras aqui. Se eu derrubar 3 nele com ESPAÇO, consigo enfraquecê-lo e fugir!"
]

var indice: int = 0
var cooldown: float = 0.25


func _ready() -> void:
	visible = true
	get_tree().paused = true # congela jogador e boss automaticamente
	label_fala.text = falas[0]


func _process(delta: float) -> void:
	if cooldown > 0.0:
		cooldown = maxf(0.0, cooldown - delta)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or cooldown > 0.0:
		return

	var clicou: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var apertou_tecla: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode != KEY_ESCAPE

	if clicou or apertou_tecla:
		get_viewport().set_input_as_handled()
		_avancar()


func _avancar() -> void:
	indice += 1
	if indice >= falas.size():
		visible = false
		get_tree().paused = false # libera a batalha!
	else:
		cooldown = 0.15
		label_fala.text = falas[indice]
