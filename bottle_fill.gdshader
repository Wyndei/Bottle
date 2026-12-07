shader_type spatial;
render_mode cull_disabled;

uniform vec3 fluid_color : source_color;
uniform vec3 foam_color : source_color;

uniform sampler2D wave_noise_a;
uniform sampler2D wave_noise_b;

uniform sampler2D bubbles_texture;

instance uniform vec2 coeff;

uniform vec2 scale = vec2(1.0);
uniform float fill_amount : hint_range(0.0, 1.0, 0.01) = 0.5;
varying vec3 pos;
varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 normal;
varying float rot_scale;
varying vec3 world_vec_up;
varying vec3 weights;
void vertex() {
	pos = mat3(MODEL_MATRIX) * VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	
	normal = NORMAL;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 1.0)).xyz;
	
	world_vec_up = vec3(0.0,1.0,0.0) * mat3(MODEL_MATRIX);
	rot_scale = mix(scale.x,scale.y, abs(dot(world_vec_up, vec3(0.0,1.0,0.0))));
}

void fragment() {
	float wave_value = (texture(wave_noise_a,pos.xz+TIME*0.1).r * 3.0) * 
					   (texture(wave_noise_b,pos.xz+TIME*0.1).r * 1.0);
	
	wave_value = wave_value * length(coeff);
	float wave = 0.05 * (length(coeff) * wave_value) + dot(pos.xz, coeff);
	float liquid_line = (((fill_amount-0.5)) + (wave - wave/2.0)) * rot_scale;
	if (pos.y > liquid_line){discard;}
	
	float foam_value = clamp(-((distance(pos.y,liquid_line)*50.0)-0.5),0.0,1.0);
	//foam_value += length(coeff);
	
	vec3 fluid_foam = mix(fluid_color,foam_color,foam_value);
	
	vec3 b_uv = world_pos * 5.0;
	float bubbles_front = texture(bubbles_texture,vec2(b_uv.x,b_uv.y - TIME * length(coeff) * 0.001)).r;
	float bubbles_side  = texture(bubbles_texture,vec2(b_uv.z,b_uv.y - TIME * length(coeff) * 0.001)).r;
	
	float bubbles_value = mix(bubbles_front,bubbles_side,clamp(round(abs(world_normal.x)),0.0,1.0));
	bubbles_value = mix(bubbles_value,0.0,clamp(abs(world_normal.y)*1.5,0.0,1.0));
	
	vec3 fluid_foam_bubbles = fluid_foam + bubbles_value * 0.2;// * length(coeff);
	
	ALBEDO = fluid_foam;
	//ALBEDO = vec3(foam_value);
	//ALBEDO = vec3(bubbles_value);
	//ALBEDO = normal;
	
	if (!FRONT_FACING){
		NORMAL = vec3(coeff.x,1.0,coeff.y);
		NORMAL = vec3(0.0,1.0,0.0);
		ALBEDO = foam_color;
	}
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
