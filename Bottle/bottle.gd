@tool
extends MeshInstance3D

@export var damping : float = 5.0
@export var spring_constant : float = 500.0
@export var reaction : float = 1.0

var pos : Vector3 = Vector3.ZERO
var pos_old : Vector3 = Vector3.ZERO
var pos_old_old : Vector3 = Vector3.ZERO

var rot : Vector3 = Vector3.ZERO
var rot_old : Vector3 = Vector3.ZERO
var rot_old_old : Vector3 = Vector3.ZERO

var coeff : Vector2 = Vector2.ZERO
var coeff_old : Vector2 = Vector2.ZERO
var coeff_old_old : Vector2 = Vector2.ZERO

var disturbance : float = 0.0;

func _ready() -> void:
	coeff = Vector2.ZERO

func _process(delta: float) -> void:
	#global_rotation.x += delta * 5.0
	
	pos = global_position 
	rot = global_rotation
	
	var rot_diff : Vector3 = Vector3(angle_difference(rot_old.x, rot.x) - angle_difference(rot_old_old.x, rot_old.x),
									 angle_difference(rot_old.y, rot.y) - angle_difference(rot_old_old.y, rot_old.y),
									 angle_difference(rot_old.z, rot.z) - angle_difference(rot_old_old.z, rot_old.z))
	
	var pos_accel : Vector3 = (pos - 2 * pos_old + pos_old_old) / delta / delta
	var rot_accel : Vector3 = ((rot_diff) / delta / delta) / (PI*2) 
	pos_old_old = pos_old
	pos_old = pos
	
	rot_old_old = rot_old
	rot_old = rot
	
	var accel : Vector2 = Vector2(pos_accel.x + rot_accel.z, pos_accel.z + rot_accel.x)
	disturbance += accel.length() * 0.001;
	disturbance = clamp(disturbance,0.0,1.0)
	if disturbance != 0:
		disturbance = lerp(disturbance,0.0, (delta / pow(disturbance,2.0)) * 0.1)
	
	coeff_old_old = coeff_old
	coeff_old = coeff
	coeff = delta * delta * (-spring_constant * coeff_old - (reaction * accel)) + \
			2 * coeff_old - coeff_old_old - delta * damping * (coeff_old - coeff_old_old)
	
	
	set_instance_shader_parameter("accel", accel)
	set_instance_shader_parameter("coeff", coeff)
	set_instance_shader_parameter("disturbance", disturbance)
	
	
	
	
