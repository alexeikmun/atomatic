class_name StarField
extends MultiMeshInstance3D
## Small stars far below and around the area.

@export var count: int = 420
@export var nearest: float = 45.0
@export var farthest: float = 90.0
@export var smallest: float = 0.06
@export var largest: float = 0.22
@export var colors: Array[Color] = [Color.WHITE]


func _ready() -> void:
	# Always the same sky.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	multimesh.instance_count = count
	for i: int in count:
		# Not above, because the camera always looks down.
		var direction: Vector3 = Vector3(rng.randfn(), -absf(rng.randfn()) * 0.8, rng.randfn()).normalized()
		var place: Vector3 = direction * rng.randf_range(nearest, farthest)
		var star_size: float = rng.randf_range(smallest, largest)
		multimesh.set_instance_transform(i,
				Transform3D(Basis.from_scale(Vector3.ONE * star_size), place))
		multimesh.set_instance_color(i, colors[rng.randi_range(0, colors.size() - 1)])
