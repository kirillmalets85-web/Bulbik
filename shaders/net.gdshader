shader_type spatial;
// Футбольная сетка: полупрозрачная белая с тонкими нитями. Дёшево, без текстур.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 net_color : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform vec2 cells = vec2(20.0, 8.0);
uniform float line_width = 0.08;
uniform float line_alpha = 0.85;
uniform float fill_alpha = 0.10;

void fragment() {
	vec2 f = abs(fract(UV * cells) - 0.5);
	float line = smoothstep(0.5 - line_width - 0.03, 0.5 - line_width, max(f.x, f.y));
	ALBEDO = net_color.rgb;
	ALPHA = mix(fill_alpha, line_alpha, line);
}
