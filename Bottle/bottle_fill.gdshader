shader_type spatial;
render_mode cull_disabled;
render_mode ensure_correct_normals;

//render_mode unshaded;

uniform vec2 scale = vec2(1.0);
uniform float fill_amount : hint_range(0.0, 1.0, 0.01) = 0.5;

group_uniforms colors;
uniform vec3 fluid_color : source_color;
uniform vec3 foam_color_a : source_color;
uniform vec3 foam_color_b : source_color;
uniform vec3 sss_color : source_color;
uniform vec3 background_color : source_color; // faking transparency cause I'm not that brave

group_uniforms wave;
uniform sampler2D wave_noise_a;
uniform sampler2D wave_noise_b;

group_uniforms foam;
uniform sampler2D foam_texture;
uniform sampler2D foam_dissolve_mask_a;
uniform sampler2D foam_dissolve_mask_b;
uniform float foam_amount : hint_range(0.01, 1.0, 0.1) = 1.0;
uniform float top_max : hint_range(0.01, 1.0, 0.1) = 1.0; 

uniform float foam_height : hint_range(0.0, 100.0, 0.1) = 50.0;
uniform float radius = 0.125;
uniform float border_width : hint_range(0.01, 1.0, 0.01) = 0.14;
uniform float ring_fall_off : hint_range(0.01, 10.0, 0.1) = 4.0;
uniform float foam_fall_off : hint_range(0.01, 1.0, 0.01) = 0.1;

group_uniforms bubbles;
uniform sampler2D bubbles_texture;
uniform sampler2D bubbles_mask;

group_uniforms lighting;
uniform float roughness : hint_range(0.0, 1.0, 0.01) = 0.1;
uniform float specular_intensity : hint_range(0.0, 100.0, 0.1) = 0.1;
uniform float rim_intensity : hint_range(0.0, 100.0, 0.1) = 0.1;
uniform float rim_amount : hint_range(0.0, 1.0, 0.01) = 0.1;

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
	
	float wave_value = (texture(wave_noise_a,pos.xz+disturbance+TIME*0.01).r * 1.0) * 
					   (texture(wave_noise_b,pos.xz-disturbance+TIME*0.01).r * 1.0);
	wave_value = wave_value * (length(coeff));
	wave_value = clamp(wave_value,0.0,1.0); // 0.0 - 1.0
	wave_value = (wave_value-0.5)*2.0;     // -1.0 - 1.0
	
	float wave = dot(pos.xz, coeff) + (wave_value+0.5) * 0.1;
	float fill_line = (fill_amount-0.5) * rot_scale;
	float liquid_line = fill_line + (wave - wave/2.0) * rot_scale;
	if (pos.y > liquid_line){discard;}
	
	vec3 w_uv = world_pos * 10.0;
	
	
	float foam_disturb = disturbance;
	//foam_disturb = 1.0;
	
	float foam_front = texture(foam_texture,vec2(w_uv.xy*0.5)).r;
	float foam_side  = texture(foam_texture,vec2(w_uv.zy*0.5)).r;
	float foam_value = mix(foam_front,foam_side,clamp(round(abs(world_normal.x)),0.0,1.0));
	float foam_mask = (liquid_line - pos.y) * (foam_height/foam_disturb) - 0.5 - foam_value * 0.1;
	foam_mask = clamp(-foam_mask, 0.0, 1.0);  
	foam_mask = pow(foam_mask,foam_fall_off);
	foam_mask = clamp(foam_mask * foam_disturb,0.0,1.0);
	vec3 foam_mix = mix(foam_color_b, foam_color_a, foam_value);
	
	vec3 fluid_foam = mix(fluid_color,foam_mix,foam_mask * foam_amount);
	
	// NOT DONE
	float speed = distance(w_uv.y, liquid_line + 0.15);
	float t = pow(disturbance * 100.0,0.1);
	float bubbles_front = texture(bubbles_texture,vec2(w_uv.x,w_uv.y + t)).r;
	float bubbles_side  = texture(bubbles_texture,vec2(w_uv.z,w_uv.y + t)).r;
	
	float bubbles_value = mix(bubbles_front,bubbles_side,clamp(round(abs(world_normal.x)),0.0,1.0));
	bubbles_value = mix(bubbles_value,0.0,clamp(abs(world_normal.y)*1.5,0.0,1.0));
	
	vec3 fluid_foam_bubbles = fluid_foam + bubbles_value * (0.5);
	
	ALBEDO = fluid_foam;
	//ALBEDO = fluid_foam_bubbles;
	
	float height = (pos.y - liquid_line+0.005);
	height *= 100.0;
	height = clamp(height,0.0,1.0);
	//height = pow(height,5.0);
	vec3 smooth_normal = mix(NORMAL,vec3(0.0,1.0,0.0), height);
	NORMAL = smooth_normal;
	//ALBEDO = vec3(height);
	
	if (!FRONT_FACING){
		vec3 cam_pos =  CAMERA_POSITION_WORLD - NODE_POSITION_WORLD;
		
		vec3 ray_vec = pos - cam_pos;
		float max_dist = length(ray_vec);
		vec3 ray_dir = ray_vec / max(max_dist, 0.0001);
		
		vec2 slope = 0.5 * rot_scale * coeff;
		vec3 plane_normal = normalize(vec3(-slope.x, 1.0, -slope.y));
		vec3 plane_origin = vec3(0.0, fill_line, 0.0);
		
		float denom = dot(ray_dir, plane_normal);
		float safe_denom = abs(denom) < 0.001 ? (denom < 0.0 ? -0.001 : 0.001) : denom;
		float dist = dot(plane_origin - cam_pos, plane_normal) / safe_denom; 
		
		dist = clamp(dist, 0.0, max_dist);
		vec3 hit = cam_pos + dist * ray_dir;
		vec3 local_hit = inverse(mat3(MODEL_MATRIX)) * hit;
		float radial_dist = length(local_hit.xz);
		
		vec2 forward_xz = normalize(MODEL_MATRIX[2].xz + vec2(0.0001));
		mat2 yaw_rot = mat2(vec2(forward_xz.y, -forward_xz.x), forward_xz);
		vec2 flat_uv_pos = yaw_rot * hit.xz;
		vec2 inside_uv = (flat_uv_pos / (2.0 * radius)) + vec2(0.5);
		
		float foam_mask_inside = smoothstep(radius - border_width, radius, radial_dist);
		foam_mask_inside = clamp(pow(foam_mask_inside * 2.5, ring_fall_off),0.0,1.0);
		
		float foam_value_inside = texture(foam_texture, inside_uv).r;
		vec3 foam_mix = mix(foam_color_b, foam_color_a, foam_value_inside);
		
		float  top_dissolve = texture(foam_dissolve_mask_a, inside_uv + TIME * 0.001).r + 
							  texture(foam_dissolve_mask_b, inside_uv - TIME * 0.002).r;
		top_dissolve = 1.0;
		float top_foam_mask = clamp(foam_disturb * (top_dissolve+0.5),0.0,1.0);
		top_foam_mask *= (foam_mask_inside + top_foam_mask);
		
		vec3 foam_fluid_mix = mix(fluid_color,foam_mix,clamp(top_foam_mask * foam_amount, 0.0, top_max));
		ALBEDO = foam_fluid_mix;
		
		vec3 new_normal = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		NORMAL = new_normal;
	}
	
	
	float NdotV = dot(NORMAL,VIEW);
	NdotV = clamp(pow(NdotV - rim_amount, 1.0/rim_intensity),0.0,1.0);
	
	float fresnel_value = NdotV;
	vec3 trans_color = mix(background_color, ALBEDO, 0.99);
	
	//ALBEDO = mix(background_color, trans_color, NdotV);
	
	//ALBEDO = vec3(fresnel_value);
	//ALBEDO = vec3(wave_value);
	//ALBEDO = fluid_foam_bubbles;
	//ALBEDO = vec3(foam_value);
	//ALBEDO = vec3(bubbles_value);
	//ALBEDO = vec3(disturbance);
}

void light() {
	
	float NdotL = dot(NORMAL,LIGHT) * (ATTENUATION) * 1.0;
	float VdotL = dot(VIEW, LIGHT);
	float d = dot(-VIEW, LIGHT);
	float dd = VdotL * VdotL;
	
	NdotL = clamp(NdotL,0.02,0.98);
	DIFFUSE_LIGHT += clamp(((LIGHT_COLOR) * NdotL) , 0.0,1.0);
	
	vec3 half_angle = normalize(LIGHT + VIEW);
	float blinn_term = clamp(dot(half_angle,NORMAL),0.0,1.0);
	blinn_term = pow(blinn_term,1.0/roughness);
	//DIFFUSE_LIGHT += vec3(blinn_term) * specular_intensity * ATTENUATION * DIFFUSE_LIGHT;
}
