class_name CoinShower
extends MultiMeshInstance3D
## Coins that pop out of a machine, spin and fly to the coin counter. Purely
## visual: the balance changes before the first coin moves.

signal coin_arrived

## Coins in the air at once, whatever the amount earned.
const MAX_COINS: int = 12
const _STAGGER: float = 0.05
const _GROW_SECONDS: float = 0.12
const _POP_SECONDS: float = 0.5
const _FLY_SECONDS: float = 0.5
const _GRAVITY: float = 11.0
const _SCALE: float = 0.24
## Distance from the camera at the counter, and the scale that looks as big as
## the counter's icon there.
const _END_DEPTH: float = 6.0
const _END_SCALE: float = 0.11

## Where the coins go, on the screen.
var target: Callable

var _coins: Array[FlyingCoin] = []


func _ready() -> void:
	multimesh.instance_count = MAX_COINS
	multimesh.visible_instance_count = 0
	set_process(false)


func _process(delta: float) -> void:
	for i: int in range(_coins.size() - 1, -1, -1):
		_coins[i].age += delta
		if _coins[i].age >= _POP_SECONDS + _FLY_SECONDS:
			_coins.remove_at(i)
			coin_arrived.emit()
	_draw_coins()
	set_process(not _coins.is_empty())


## One coin for each one earned, up to the limit.
func burst(earned: BigNumber, from: Vector3) -> void:
	var count: int = MAX_COINS
	if not earned.is_at_least(BigNumber.from_float(MAX_COINS)):
		count = ceili(earned.to_float())
	count = mini(count, MAX_COINS - _coins.size())
	for i: int in count:
		_coins.append(FlyingCoin.new(from, i * _STAGGER))
	set_process(not _coins.is_empty())


func _draw_coins() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var end: Vector3 = camera.project_position(target.call() as Vector2, _END_DEPTH)
	var shown: int = 0
	for coin: FlyingCoin in _coins:
		if coin.age > 0.0:
			multimesh.set_instance_transform(shown, _place(coin, end, camera.global_basis))
			shown += 1
	multimesh.visible_instance_count = shown


func _place(coin: FlyingCoin, end: Vector3, facing: Basis) -> Transform3D:
	var popping: float = minf(coin.age, _POP_SECONDS)
	var position_now: Vector3 = coin.from + coin.velocity * popping \
			+ Vector3.DOWN * _GRAVITY * popping * popping * 0.5
	var progress: float = clampf((coin.age - _POP_SECONDS) / _FLY_SECONDS, 0.0, 1.0)
	position_now = position_now.lerp(end, progress * progress * (3.0 - 2.0 * progress))
	var size: float = lerpf(_SCALE, _END_SCALE, progress) * minf(coin.age / _GROW_SECONDS, 1.0)
	# Every coin finishes its turns facing the camera.
	var left: float = 1.0 - coin.age / (_POP_SECONDS + _FLY_SECONDS)
	var spin: Basis = Basis(Vector3.UP, coin.turns * TAU * left) \
			* Basis(Vector3.RIGHT, coin.tilt * left)
	return Transform3D(facing * spin * Basis.from_scale(Vector3.ONE * maxf(size, 0.001)),
			position_now)


class FlyingCoin:
	var from: Vector3
	var velocity: Vector3
	## Full turns until it arrives.
	var turns: float
	var tilt: float
	## Seconds since it popped out. Negative while it waits for its turn.
	var age: float

	func _init(new_from: Vector3, delay: float) -> void:
		from = new_from
		age = -delay
		velocity = Vector3(randf_range(-2.0, 1.2), randf_range(4.2, 5.6), randf_range(0.6, 2.2))
		turns = randf_range(1.5, 2.5) * (1.0 if randf() < 0.5 else -1.0)
		tilt = randf_range(-0.7, 0.7)
