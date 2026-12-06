@tool
extends MeshInstance3D

var damping : float = 3.0
var spring_constant : float = 200.0
var reaction : float = 4.0

var pos : Vector3 = Vector3.ZERO
var pos_old : Vector3 = Vector3.ZERO
var pos_old_old : Vector3 = Vector3.ZERO

var rot : Vector3 = Vector3.ZERO
var rot_old : Vector3 = Vector3.ZERO
var rot_old_old : Vector3 = Vector3.ZERO

var coeff : Vector2 = Vector2.ZERO
var coeff_old : Vector2 = Vector2.ZERO
var coeff_old_old : Vector2 = Vector2.ZERO

func _ready() -> void:
	coeff = Vector2.ZERO

func _process(delta: float) -> void:
	pos = global_position 
	rot = global_rotation
	
	var pos_accel : Vector3 = (pos - 2 * pos_old + pos_old_old) / delta / delta
	var rot_accel : Vector3 = ((rot - 2 * rot_old + rot_old_old) / delta / delta) / (PI*2)
	pos_old_old = pos_old
	pos_old = pos
	
	rot_old_old = rot_old
	rot_old = rot
	
	var accel : Vector2 = Vector2(pos_accel.x + rot_accel.z, pos_accel.z + rot_accel.x)
	
	coeff_old_old = coeff_old
	coeff_old = coeff
	coeff = delta * delta * (-spring_constant * coeff_old - (reaction * accel)) + \
			2 * coeff_old - coeff_old_old - delta * damping * (coeff_old - coeff_old_old)
	
	
	set_instance_shader_parameter("coeff", coeff)
	
	
	
