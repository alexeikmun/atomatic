extends Node3D
## Wires the world to the UI.

@onready var _player: Player = %Player
@onready var _prompt: InteractionPrompt = %InteractionPrompt


func _ready() -> void:
	_player.interactor.target_changed.connect(_prompt.show_target)
