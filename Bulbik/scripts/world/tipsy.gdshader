shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;
uniform float clock = 0.0;
void fragment(){
	vec2 p=SCREEN_UV-.5;
	float edge=smoothstep(.12,.7,length(p));
	float u=amount*edge;
	vec2 uv=SCREEN_UV+u*vec2(.006*sin(clock*1.9+6.*p.y),.004*cos(4.*p.x-clock*1.6));
	vec2 d=u*vec2(.01+.007*sin(clock*2.2),.004*cos(clock*1.7));
	vec3 a=texture(scene,uv).rgb;
	vec3 b=texture(scene,uv+d).rgb;
	vec3 c=texture(scene,uv-d).rgb;
	a=mix(a,vec3(b.r, .5*(b.g+c.g),c.b),.54*u);
	a=mix(a,vec3(.39,.065,.18),.16*u);
	COLOR=vec4(a,1.);
}
