shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float fade;

void fragment() {
	vec2 p = SCREEN_UV - 0.5;
	p.y *= max(1.0, SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y * 1.5);
	float edges = smoothstep(0.06, 0.35, dot(p,p));
	vec2 step_uv = SCREEN_PIXEL_SIZE * edges * 1.35;
	vec3 color = texture(frame, SCREEN_UV).rgb;
	vec3 soft = texture(frame, SCREEN_UV + step_uv).rgb
		+ texture(frame, SCREEN_UV - step_uv).rgb
		+ texture(frame, SCREEN_UV + vec2(step_uv.x,-step_uv.y)).rgb
		+ texture(frame, SCREEN_UV - vec2(step_uv.x,-step_uv.y)).rgb;
	color = mix(color, soft * 0.25, 0.72 * edges);
	color = color * (1.02 - 0.35 * edges) + vec3(0.003,0.011,0.032) * (1.0 - color);
	COLOR = vec4(mix(color, vec3(0.063,0.055,0.114), fade),1.0);
}
