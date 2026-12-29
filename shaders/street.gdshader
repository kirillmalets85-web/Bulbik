shader_type spatial;
// Улица города: асфальт с разметкой, тротуары из плитки, площадь у магазина.
// Всё рисуется по мировым координатам, без текстур — дёшево для старого железа.

uniform vec3 grass_color : source_color = vec3(0.27, 0.4, 0.2);
uniform vec3 asphalt : source_color = vec3(0.22, 0.23, 0.26);
uniform vec3 asphalt_light : source_color = vec3(0.27, 0.28, 0.31);
uniform vec3 sidewalk : source_color = vec3(0.64, 0.62, 0.58);
uniform vec3 curb : source_color = vec3(0.8, 0.8, 0.77);
uniform vec3 line_color : source_color = vec3(0.93, 0.93, 0.87);
uniform float road_half = 4.0;
uniform float walk_half = 8.0;
uniform float road_start_z = 40.0;
uniform float road_end_z = -40.0;
uniform float shop_z = -44.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

float band(float d, float half_w) {
	return 1.0 - smoothstep(half_w, half_w + 0.03, abs(d));
}

void fragment() {
	vec2 p = world_pos.xz;
	float ax = abs(p.x);
	// Зона улицы: от старта до фасада магазина.
	float in_street = step(shop_z, p.y) * step(p.y, road_start_z + 2.0);
	float on_road = step(ax, road_half) * step(road_end_z, p.y) * step(p.y, road_start_z);
	float on_walk = step(road_half, ax) * step(ax, walk_half) * in_street * (1.0 - on_road);

	vec3 col = grass_color * (0.9 + 0.16 * hash21(p * 1.3));

	if (on_walk > 0.5) {
		col = sidewalk * (0.93 + 0.1 * hash21(p * 2.0));
		// Швы плитки 1.5 x 1.5 м.
		float gx = abs(fract(p.x / 1.5 + 0.5) - 0.5) * 1.5;
		float gz = abs(fract(p.y / 1.5 + 0.5) - 0.5) * 1.5;
		float seam = max(1.0 - smoothstep(0.015, 0.045, gx), 1.0 - smoothstep(0.015, 0.045, gz));
		col *= 1.0 - 0.16 * seam;
		// Светлый бордюр вдоль дороги.
		float on_road_z = step(road_end_z, p.y) * step(p.y, road_start_z);
		col = mix(curb, col, smoothstep(road_half + 0.18, road_half + 0.34, ax) * on_road_z);
	}

	if (on_road > 0.5) {
		col = mix(asphalt, asphalt_light, 0.35 + 0.4 * hash21(p * 0.7));
		// Прерывистая осевая линия: штрих 2.5 м, пропуск 2.5 м.
		float dash = step(0.5, fract((p.y - road_end_z) / 5.0));
		col = mix(col, line_color, band(p.x, 0.07) * dash);
		// Сплошные краевые линии.
		col = mix(col, line_color, band(ax - (road_half - 0.35), 0.06));
		// «Зебра» перед магазином (z от -37 до -33).
		float zebra = step(-37.0, p.y) * step(p.y, -33.0);
		float stripe = step(0.5, fract((p.x + 8.0) / 1.6));
		col = mix(col, line_color, zebra * stripe * step(ax, road_half - 0.5));
	}

	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
