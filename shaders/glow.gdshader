shader_type spatial;
// Новогодний огонёк: светится сам (unshaded) и мягко пульсирует.
// Дёшево: без источников света, без теней, без пост-эффектов.
render_mode unshaded;

uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float blink_speed = 2.4;
uniform float blink_amount = 0.35;
uniform float phase = 0.0;

void fragment() {
	float pulse = 0.5 + 0.5 * sin(TIME * blink_speed + phase);
	ALBEDO = glow_color.rgb * (1.0 - blink_amount * pulse);
}
