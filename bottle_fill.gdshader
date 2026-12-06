shader_type spatial;
render_mode cull_disabled;

instance uniform vec2 coeff;

uniform vec2 scale;
uniform float fill_amount : hint_range(0.0, 1.0, 0.01) = 0.5;
varying vec3 pos;
varying float rot_scale;
varying vec3 world_vec_up;
varying vec3 weights;
void vertex() {
	pos = mat3(MODEL_MATRIX) * VERTEX;
	
	world_vec_up = vec3(0.0,1.0,0.0) * mat3(MODEL_MATRIX);
	rot_scale = mix(scale.x,scale.y, abs(dot(world_vec_up, vec3(0.0,1.0,0.0))));
}

void fragment() {
	
	float wave = 0.01 * length(coeff) + dot(pos.xz, coeff);
	float liquid_line = ((fill_amount*scale.y)-1.0 + (wave - wave/2.0)) * rot_scale;
	if (pos.y > liquid_line){discard;}
	
	if (!FRONT_FACING){
		NORMAL = vec3(coeff.x,1.0,coeff.y);
	}
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
