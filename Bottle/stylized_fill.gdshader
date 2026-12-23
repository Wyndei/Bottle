shader_type spatial;

render_mode unshaded;


uniform vec2 scale = vec2(1.0);
uniform float fill_amount : hint_range(0.0, 1.0, 0.01) = 0.5;

group_uniforms colors;
uniform sampler2D tex : source_color;
uniform sampler2D fill_mask;
uniform vec3 fill_color : source_color;
uniform float fill_opacity : hint_range(0.0, 1.0, 0.01) = 0.5;

group_uniforms wave;
uniform sampler2D wave_noise_a;
uniform sampler2D wave_noise_b;

instance uniform vec2 coeff;
instance uniform vec2 accel;
instance uniform float disturbance;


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
	float t = disturbance+TIME*0.01;
	t = TIME * 0.01;
	float wave_value = (texture(wave_noise_a,pos.xz + t).r * 1.0) * 
					   (texture(wave_noise_b,pos.xz - t).r * 1.0);
	wave_value = wave_value * (length(coeff));
	wave_value = clamp(wave_value,0.0,1.0); // 0.0 - 1.0
	wave_value = (wave_value-0.5)*2.0;     // -1.0 - 1.0
	
	float wave = dot(pos.xz, coeff) + (wave_value+0.5) * 1.0;
	float fill_line = (fill_amount-0.5) * rot_scale;
	float liquid_line = fill_line + (wave - wave/2.0) * rot_scale;
	
	float mask = texture(fill_mask,UV).r;
	float liquid_value = ceil(liquid_line - pos.y);
	liquid_value = clamp(liquid_value, 0.0, 1.0);
	liquid_value *= fill_opacity * mask;
	
	vec3 tex_color = texture(tex,UV).rgb;
	
	
	vec3 tex_fluid = mix(tex_color, fill_color, liquid_value);
	
	ALBEDO = tex_fluid;
	//ALBEDO = vec3(ceil(liquid_line - pos.y));
	
}
