class_name CoinFlights
extends Control
## Coins that fly over the UI to what was paid for. Purely visual.

const _MOST: int = 8
const _SIZE: float = 26.0
const _SECONDS: float = 0.45
const _STAGGER: float = 0.045
const _ARC_HEIGHT: float = 60.0

@export var coin_scene: PackedScene


## One for each coin, up to a limit. The callback runs when the last one is there.
func fly(amount: BigNumber, from: Vector2, to: Vector2, on_arrival: Callable) -> void:
	var count: int = _MOST
	if not amount.is_at_least(BigNumber.from_float(_MOST)):
		count = ceili(amount.to_float())
	for i: int in count:
		var coin: Control = coin_scene.instantiate() as Control
		add_child(coin)
		coin.size = Vector2.ONE * _SIZE
		coin.hide()
		var tween: Tween = coin.create_tween()
		tween.tween_interval(i * _STAGGER)
		tween.tween_callback(coin.show)
		tween.tween_method(_place.bind(coin, from, to), 0.0, 1.0, _SECONDS) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(coin.queue_free)
		if i == count - 1:
			tween.tween_callback(on_arrival)


func _place(progress: float, coin: Control, from: Vector2, to: Vector2) -> void:
	var arc: Vector2 = Vector2.UP * sin(progress * PI) * _ARC_HEIGHT
	coin.global_position = from.lerp(to, progress) + arc - coin.size * 0.5
