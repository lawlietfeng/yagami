shader_type canvas_item;
render_mode unshaded;
uniform float clock = 0.;

void fragment(){
	vec2 v=UV*vec2(1016.,540.)-vec2(509.7,159.2);
	float r=length(v);
	vec2 t=v/max(1.0,r);
	vec3 c=texture(TEXTURE,UV).rgb;
	float edge=exp(-abs(r-116.9)*.162);
	float halo=exp(-abs(r-116.9)*.033);
	float bloom=sin(t.x*13.+t.y*16.+clock*1.27)
			+.64*sin(28.*t.x-23.*t.y-clock*2.12);
	float glow=.47+.3*sin(clock*1.13)+.22*sin(clock*1.74+.18);
	c+=vec3(1.,.61,.18)*(edge*(.026+bloom*.09)*smoothstep(.32,.9,c.r)+glow*halo*.075);
	COLOR=vec4(c,1.);
}
