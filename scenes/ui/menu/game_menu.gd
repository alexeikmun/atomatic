class_name GameMenu
extends Control
## The menu behind Esc. The ship keeps working while it is open.

signal toggled(is_open: bool)
signal new_game_requested

@onready var _panel: GamePanel = %Panel
@onready var _choices: Control = %Choices
@onready var _question: Control = %Question


func _ready() -> void:
	hide()
	(%Backdrop as PanelBackdrop).clicked.connect(close)
	_panel.closed.connect(close)
	(%ContinueButton as Button).pressed.connect(close)
	(%NewGameButton as Button).pressed.connect(_ask.bind(true))
	(%KeepButton as Button).pressed.connect(_ask.bind(false))
	(%StartOverButton as Button).pressed.connect(new_game_requested.emit)


## Nothing else may react to keys while it is open.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		if _question.visible:
			_ask(false)
		else:
			close()


func open() -> void:
	if visible:
		return
	_ask(false)
	show()
	_panel.show()
	UiMotion.pop_in(_panel)
	toggled.emit(true)


func close() -> void:
	if visible:
		hide()
		toggled.emit(false)


## Starting over needs a second click, on another button.
func _ask(is_asking: bool) -> void:
	_question.visible = is_asking
	_choices.visible = not is_asking
	_panel.reset_size()
