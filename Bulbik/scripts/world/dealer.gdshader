shader_type spatial;
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform mat3 arm;
uniform vec3 shoulder;
void vertex() {
	float hand=smoothstep(.50,.73,-VERTEX.x)* (1.0-smoothstep(.92,1.18,VERTEX.y));
	VERTEX=mix(VERTEX,shoulder+arm*(VERTEX-shoulder),hand);
	NORMAL=normalize(mix(NORMAL,arm*NORMAL,hand));
}
void fragment() {
	ALBEDO=texture(skin,UV).rgb;
	ROUGHNESS=.88;
}
