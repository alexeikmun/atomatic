class_name CoinCounter
extends PanelContainer
## Shows the player's coins.

var _wallet: Wallet

@onready var _label: Label = %Label


func bind(wallet: Wallet) -> void:
	_wallet = wallet
	_wallet.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_label.text = tr(&"HUD_COINS").format({"amount": NumberFormatter.format(_wallet.coins)})
