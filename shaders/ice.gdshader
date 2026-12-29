shader_type spatial;
// Ночной лёд катка: глубокий сине-голубой лёд с искрами и светящейся разметкой
// (центральный круг, точка и синяя линия вдоль забора). Без текстур — дёшево.

uniform vec3 ice_color : source_color = vec3(0.1, 0.22, 0.44);
uniform vec3 ice_color2 : source_color = vec3(0.22, 0.42, 0.68);
uniform vec3 line_red : source_color = vec3(0.95, 0.2, 0.2);
uniform vec3 line_blue : source_color = vec3(0.2, 0.5, 1.0);
uniform float roughness_value = 0.1;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float streak = sin(world_pos.x * 0.9 + sin(world_pos.z * 0.35) * 2.0) * 0.5 + 0.5;
	float streak2 = sin(world_pos.z * 0.55 + world_pos.x * 0.2) * 0.5 + 0.5;
	vec3 col = mix(ice_color, ice_color2, clamp(streak * 0.35 + streak2 * 0.2, 0.0, 1.0));

	// Редкие мелкие мерцающие искры на льду.
	vec2 spark_cell = floor(world_pos.xz * 4.0);
	vec2 spark_uv = fract(world_pos.xz * 4.0) - 0.5;
	float sh = fract(sin(dot(spark_cell, vec2(12.9898, 78.233))) * 43758.5453);
	float spark_dot = 1.0 - smoothstep(0.03, 0.12, length(spark_uv));
	float sparkle = step(0.97, sh) * spark_dot * (0.5 + 0.5 * sin(TIME * 2.5 + sh * 50.0));
	col += vec3(0.55, 0.75, 1.0) * sparkle;

	float r = length(world_pos.xz);
	float center_ring = 1.0 - smoothstep(0.03, 0.08, abs(r - 3.2));
	float center_dot = 1.0 - smoothstep(0.32, 0.38, r);
	float bx = max(abs(world_pos.x), abs(world_pos.z));
	float border = smoothstep(12.2, 12.26, bx) * (1.0 - smoothstep(12.48, 12.54, bx));

	col = mix(col, line_red, center_ring * 0.85);
	col = mix(col, line_red, center_dot * 0.85);
	col = mix(col, line_blue, border * 0.85);

	ALBEDO = col;
	EMISSION = line_red * (center_ring + center_dot) * 0.8 + line_blue * border * 0.8 + vec3(0.02, 0.04, 0.08);
	ROUGHNESS = roughness_value;
	SPECULAR = 0.7;
	METALLIC = 0.0;
}
