shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock=0.;
void fragment(){
	vec2 w=(INV_VIEW_MATRIX * vec4(VERTEX,1.)).xz;
	float r=length(UV-.5)*2.;
	float waves=sin(w.x*5.+clock*2.)*.4+sin(w.y*12.+w.x*3.-clock*2.)*.4+sin(21.*w.y+sin(w.x*5.+clock)*2.+clock)*.23;
	float glint=smoothstep(.52,.78,waves);
	vec3 col=mix(vec3(.025,.13,.22),vec3(.06,.47,.64),.47+.39*waves);
	col+=vec3(.24,.37,.4)*glint;
	ALBEDO=col+vec3(.04,.1,.15)*smoothstep(.78,.99,r);
}
