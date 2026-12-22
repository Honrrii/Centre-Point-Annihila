## Rocks its Node3D children gently, as boats and floats do at their moorings.
class_name Afloat
extends Node3D

var _still: Array[Transform3D] = []
var _riders: Array[Node3D] = []
var _clock := 0.0


## strength: 1 for a boat, more for something small and light.
func ride(what: Node3D, strength := 1.0) -> void:
	add_child(what)
	what.set_meta("bob", strength)
	_riders.append(what)
	_still.append(what.transform)


func _process(delta: float) -> void:
	_clock += delta
	for i in _riders.size():
		var s: float = _riders[i].get_meta("bob")
		var t := _clock + i * 2.39
		var lean := Basis.from_euler(Vector3(sin(t * 0.83) * 0.012, sin(t * 0.21) * 0.03, sin(t * 1.17 + 1.0) * 0.032) * s)
		_riders[i].transform = Transform3D(_still[i].basis * lean, _still[i].origin + Vector3.UP * (0.014 + 0.018 * sin(t * 0.97)) * s)
