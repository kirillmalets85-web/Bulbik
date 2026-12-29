shader_type spatial;
// Дневное летнее небо на куполе-сфере: голубой градиент, солнце и лёгкие облака.
// Дешёвая замена Sky: на старых видеокартах (OpenGL 3.3) она сильно роняла FPS.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 sky_top : source_color = vec3(0.16, 0.42, 0.84);
uniform vec3 sky_horizon : source_color = vec3(0.7, 0.86, 0.98);
uniform vec3 below_horizon : source_color = vec3(0.32, 0.5, 0.36);
uniform float horizon_falloff = 0.55;
// Направление на солнце (совпадает со светом Sun в main.tscn).
uniform vec3 sun_dir = vec3(0.353, 0.788, 0.504);
uniform vec3 sun_color : source_color = vec3(1.0, 0.96, 0.82);
uniform float cloud_amount = 0.45;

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

		// Лёгкие облака: мягкие полосы шума по направлению взгляда.
		vec2 cp = dir.xz / (h + 0.35) * 2.4;
		float c = sin(cp.x * 1.3 + sin(cp.y * 0.9)) * sin(cp.y * 1.1 + sin(cp.x * 0.7));
		float cloud = smoothstep(0.35, 0.75, c) * cloud_amount * smoothstep(0.03, 0.2, h);
		col = mix(col, vec3(0.98, 0.99, 1.0), cloud);

		// Солнце: яркий диск и мягкое сияние вокруг.
		vec3 sd = normalize(sun_dir);
		float sdot = max(dot(dir, sd), 0.0);
		float disc = smoothstep(0.9990, 0.9994, sdot);
		float halo = pow(sdot, 90.0) * 0.45 + pow(sdot, 8.0) * 0.12;
		col += sun_color * (disc * 1.4 + halo);
	} else {
		col = mix(sky_horizon, below_horizon, clamp(-h * 5.0, 0.0, 1.0));
	}
	ALBEDO = col;
}
