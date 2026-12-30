shader_type canvas_item;
render_mode unshaded;
uniform float clock = 0.0;
uniform float wind = 0.0;

void fragment() {
	vec2 p = UV*vec2(1672.0,600.0);
	vec2 dir = p-vec2(839.0,262.0);
	float r = length(dir);
	vec2 norm = dir/max(r,1.0);
	float lick = sin(norm.x*14.0+norm.y*17.0-clock*1.3)
		+ 0.5*sin(34.0*norm.x-norm.y*29.0+clock*2.4);
	float rim = exp(-abs(r-193.0)*0.087);
	float halo = exp(-abs(r-192.0)*0.016);
	float light = 0.5+0.32*sin(clock*1.07)+0.18*cos(clock*1.71+0.65);
	vec3 c = texture(TEXTURE, UV).rgb;
	float gates = smoothstep(0.32,0.88,c.r);
	c += vec3(1.0,0.69,0.32)*(rim*lick*0.077*mix(0.25,1.0,gates)
		+ (light-0.45)*halo*0.095 * (0.45+gates));
	float lamp = exp(-length((p-vec2(119.5,338.0))*vec2(1.04,1.0))*0.029);
	c += vec3(1.0,0.52,0.15)*lamp*(0.18+0.12*sin(clock*0.84));
	c += vec3(0.032,0.015,0.01)*wind*smoothstep(0.3,0.94,UV.y);
	COLOR = vec4(c,1.0);
}
