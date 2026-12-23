shader_type spatial;
render_mode cull_back;
//render_mode unshaded;

group_uniforms color;
uniform vec3 color : source_color;
uniform vec3 grunge_color : source_color;
uniform vec3 fresnel_color : source_color;
uniform float alpha : hint_range(0.0, 1.0, 0.01) = 0.1;

group_uniforms fresnel;
uniform float fresnel_size : hint_range(0.0, 10.0, 0.1) = 0.1;
uniform float fresnel_intensity : hint_range(0.0, 10.0, 0.1) = 0.1;
uniform float fresnel_strength : hint_range(0.0, 10.0, 0.1) = 1.0;

group_uniforms lighting;
uniform float roughness : hint_range(0.0, 1.0, 0.001) = 0.1;
uniform float specular_intensity : hint_range(0.0, 100.0, 0.1) = 0.1;

uniform sampler2D grunge_noise_a : filter_linear_mipmap;
uniform sampler2D grunge_noise_b : filter_linear_mipmap;
uniform sampler2D normal_noise_a : filter_linear_mipmap;
uniform sampler2D normal_noise_b : filter_linear_mipmap;

varying vec3 normal;
void vertex() {
	normal = NORMAL;
}

void fragment() {
	float grunge_val = (texture(grunge_noise_a,UV).r + texture(grunge_noise_b,UV).r*0.5)/2.0;
	vec3 normal_map = (texture(normal_noise_a,UV).rgb + texture(normal_noise_b,UV).rgb)/2.0;
	
	float NdotV = dot(-NORMAL,VIEW);
	NdotV = clamp(pow(NdotV + fresnel_size, 1.0/fresnel_intensity),0.0,1.0);
	
	float fresnel_value = NdotV;
	
	vec3 final_color = mix(color,grunge_color,grunge_val);
	final_color = mix(color, fresnel_color, fresnel_value * fresnel_strength * grunge_val);
	
	float final_alpha = clamp(mix(alpha,alpha+0.3,grunge_val), 0.0, 1.0);
	
	ALBEDO = final_color;
	ALPHA = final_alpha;
	
	NORMAL_MAP = normal_map;
}

void light() {
	float NdotL = dot(NORMAL,LIGHT) * (ATTENUATION) * 1.0;
	float NdotV = dot(-NORMAL,VIEW);
	
	NdotL = clamp(NdotL,0.02,0.98);
	DIFFUSE_LIGHT += clamp(((LIGHT_COLOR) * NdotL) , 0.0,1.0);
	
	float grunge_val = texture(grunge_noise_a,UV).r * texture(grunge_noise_b,UV).r;
	
	vec3 half_angle = normalize(LIGHT + VIEW);
	float blinn_term = clamp(dot(half_angle,NORMAL),0.0,1.0);
	blinn_term = pow(blinn_term,1.0/roughness);
	DIFFUSE_LIGHT += vec3(blinn_term) * (specular_intensity * (abs(grunge_val-1.0))) * ATTENUATION * DIFFUSE_LIGHT;
}
