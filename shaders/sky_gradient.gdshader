shader_type spatial;
// Дешёвое градиентное небо на куполе-сфере.
// Заменяет Sky/ProceduralSkyMaterial: на старых видеокартах (OpenGL 3.3)
// генерация radiance-кубмапы неба не работает и роняет FPS до 3.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 sky_top : source_color = vec3(0.2, 0.42, 0.78);
uniform vec3 sky_horizon : source_color = vec3(0.62, 0.78, 0.93);
uniform vec3 below_horizon : source_color = vec3(0.62, 0.72, 0.62);
uniform float horizon_falloff = 0.62;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 dir = normalize(world_pos - CAMERA_POSITION_WORLD);
	float h = dir.y;
	vec3 col;
	if (h >= 0.0) {
		col = mix(sky_horizon, sky_top, pow(clamp(h, 0.0, 1.0), horizon_falloff));
	} else {
		col = mix(sky_horizon, below_horizon, clamp(-h * 5.0, 0.0, 1.0));
	}
	ALBEDO = col;
}
