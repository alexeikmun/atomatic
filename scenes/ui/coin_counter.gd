class_name CoinCounter
extends PanelContainer
## Shows the player's coins.

var _wallet: Wallet

@onready var _icon: CoinIcon = %Icon
@onready var _label: Label = %Label


func bind(wallet: Wallet) -> void:
	_wallet = wallet
	_wallet.changed.connect(_refresh)
	_refresh()


## The middle of the coin icon on the screen.
func coin_position() -> Vector2:
	return _icon.get_global_rect().get_center()


func bump() -> void:
	UiMotion.bump(self)


func _refresh() -> void:
	_label.text = NumberFormatter.format(_wallet.coins)
