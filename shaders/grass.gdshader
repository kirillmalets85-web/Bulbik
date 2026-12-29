shader_type spatial;
// Летнее футбольное поле: полосатый газон и белая разметка. Без текстур — дёшево.
// Ворота стоят на северной стороне поля (z = -half_length).

uniform vec3 grass_dark : source_color = vec3(0.16, 0.42, 0.16);
uniform vec3 grass_light : source_color = vec3(0.24, 0.58, 0.2);
uniform vec3 line_color : source_color = vec3(0.95, 0.96, 0.94);
uniform float half_width = 11.0;
uniform float half_length = 14.0;
uniform float stripe_width = 2.0;
uniform float line_width = 0.14;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float stripe(float d) {
	return 1.0 - smoothstep(line_width * 0.5, line_width * 0.5 + 0.04, abs(d));
}

void fragment() {
	vec2 p = world_pos.xz;

	// Полосы газона вдоль поля.
	float band = step(0.5, fract(p.x / stripe_width));
	vec3 col = mix(grass_dark, grass_light, band);
	// Мелкая неоднородность травы.
	float n = fract(sin(dot(floor(p * 2.0), vec2(12.9898, 78.233))) * 43758.5453);
	col *= 0.93 + 0.14 * n;

	float lines = 0.0;
	// Границы поля.
	lines = max(lines, stripe(abs(p.x) - half_width));
	lines = max(lines, stripe(abs(p.y) - half_length));
	// Средняя линия, центральный круг и точка.
	lines = max(lines, stripe(p.y));
	float r = length(p);
	lines = max(lines, stripe(r - 3.2));
	lines = max(lines, 1.0 - smoothstep(0.1, 0.14, r));

	// Штрафная площадь у ворот (z = -half_length).
	float box_front = -half_length + 4.6;
	float in_box = step(-half_length, p.y) * step(p.y, box_front) * step(abs(p.x), 7.0);
	lines = max(lines, stripe(abs(p.x) - 7.0) * in_box);
	lines = max(lines, stripe(p.y - box_front) * step(abs(p.x), 7.0));

	// Площадь вратаря.
	float goal_front = -half_length + 1.7;
	float in_goal_area = step(-half_length, p.y) * step(p.y, goal_front) * step(abs(p.x), 2.9);
	lines = max(lines, stripe(abs(p.x) - 2.9) * in_goal_area);
	lines = max(lines, stripe(p.y - goal_front) * step(abs(p.x), 2.9));

	// Одиннадцатиметровая отметка и дуга перед штрафной.
	vec2 spot = vec2(0.0, -half_length + 3.4);
	lines = max(lines, 1.0 - smoothstep(0.1, 0.14, length(p - spot)));
	lines = max(lines, stripe(length(p - spot) - 2.4) * step(box_front, p.y));

	col = mix(col, line_color, clamp(lines, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
