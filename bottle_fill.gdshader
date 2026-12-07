shader_type spatial;
render_mode cull_disabled;

uniform vec3 color : source_color;
uniform vec3 foam_color : source_color;

uniform sampler2D wave_noise_a;
uniform sampler2D wave_noise_b;

uniform sampler2D bubbles_texture;

instance uniform vec2 coeff;

uniform vec2 scale = vec2(1.0);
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
	
	float wave_value = (texture(wave_noise_a,pos.xz+TIME*0.1).r * 3.0) *
					   (texture(wave_noise_b,pos.xz+TIME*0.2).r * 1.0);
	
	wave_value = wave_value;
	
	float wave = 0.05 * (length(coeff) * wave_value) + dot(pos.xz, coeff);
	float liquid_line = (((fill_amount-0.5)) + (wave - wave/2.0)) * rot_scale;
	if (pos.y > liquid_line){discard;}
	
	if (!FRONT_FACING){
		NORMAL = vec3(coeff.x,1.0,coeff.y);
	}
	
	
	ALBEDO = color;
	//ALBEDO = vec3(wave_value);
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
