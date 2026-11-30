extends TextureRect

@onready var _material := material as ShaderMaterial
var _tempo := 0.0


func _process(delta: float) -> void:
	_tempo += delta
	_material.set_shader_parameter("tempo_animacao", _tempo)
