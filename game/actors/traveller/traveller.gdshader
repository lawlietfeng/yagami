shader_type canvas_item;
render_mode unshaded;
uniform sampler2D normal_atlas : filter_nearest, repeat_disable;
uniform vec2 lantern = vec2(500.,196.);
uniform vec2 wisp = vec2(310.,216.);
uniform float lantern_strength = 1.;
uniform float wisp_strength = 1.;
uniform float backlight = 1.;
uniform float eclipse_side = 1.;
uniform float impact = 0.;
uniform float powered = 1.;
uniform sampler2D blade_depth : filter_nearest, repeat_disable;
uniform vec3 blade_base;
uniform vec3 blade_end;
uniform vec3 blade_tint;
uniform float blade_power = 0.;
varying vec2 pos;

void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}

vec3 point_response(vec2 at, float reach, float depth, vec3 n, vec3 hue, float gloss) {
	vec2 d = (at - pos) * vec2(1.,-1.);
	vec3 v = normalize(vec3(d,depth));
	float dist = length(d);
	float f = 1.-smoothstep(0.,reach,dist);
	float diffuse = max(0.,dot(n,v));
	float spec = pow(max(0.,dot(n,normalize(v+vec3(0.,0.,1.)))),12.);
	return hue * f * (diffuse*.72 + spec*gloss + .045);
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	if (texel.a < .5) { discard; }
	vec3 n = normalize(texture(normal_atlas,UV).rgb*2.-1.);
	vec3 color = texel.rgb;
	float bright = dot(color,vec3(.28,.56,.16));
	float metal = smoothstep(.23,.6,bright) * (1.0-smoothstep(.67,.86,bright));
	vec2 d = TEXTURE_PIXEL_SIZE;
	float up = 1.-texture(TEXTURE,UV-vec2(0.,d.y)).a;
	float down = 1.-texture(TEXTURE,UV+vec2(0.,d.y)).a;
	float lf = 1.-texture(TEXTURE,UV-vec2(d.x,0.)).a;
	float rt = 1.-texture(TEXTURE,UV+vec2(d.x,0.)).a;
	float sun_rim = max(up,max(lf*max(-eclipse_side,0.),rt*max(eclipse_side,0.)));
	vec3 amber = point_response(lantern,114.,19.,n,vec3(1.,.46,.135),.34+metal*.84) * lantern_strength;
	vec3 aqua = point_response(wisp,79.,14.,n,vec3(.22,.61,.89),.17+metal*.56) * wisp_strength;
	vec3 wrap = vec3(1.,.58,.26)*backlight*sun_rim*(.21+.16*max(0.,n.y));
	float reflected = max(lf,rt)*(1.-down)*(.05+.09*(1.-bright));
	vec3 radiance = (amber+aqua)*(.36+color*.58) + wrap + vec3(.38,.41,.64)*reflected;
	// 高光保留白发与眼睛的色阶，靴子从深色栏杆前分离。
	float light_cap=1.-.75*smoothstep(.45,.91,bright);
	float outline=max(lf,rt)*max(0.,1.-down);
	radiance+=vec3(.17,.13,.18)*outline*(1.-smoothstep(.15,.42,bright));
	float lower_body = smoothstep(215.,263.,pos.y);
	radiance+=vec3(.13,.052,.018)*lower_body*outline;
	vec3 lit = color + powered*radiance*light_cap;
	// 剑身视作一段移动的反光面，深度图与法线贴图逐帧配对。
	if (blade_power > 0.) {
		float z = texture(blade_depth, UV).r * 255. - 128.;
		vec3 surface = vec3(pos, z);
		vec3 axis = blade_end - blade_base;
		float u = clamp(dot(surface-blade_base, axis) / max(1.,dot(axis,axis)), .12, .93);
		vec3 delta = mix(blade_base,blade_end,u) - surface;
		vec3 l = normalize(delta * vec3(1.,-1.,-1.) + vec3(0.,0.,3.));
		float falloff = 1.-smoothstep(2.,49.,length(delta));
		float facing = max(dot(n,l),0.);
		float glint = pow(max(dot(n,normalize(l+vec3(0.,0.,1.01))),0.),16.);
		float cloth = smoothstep(.06,.24,color.r-color.b);
		float polish = metal*(1.-cloth);
		float response = facing*(.23+.13*polish) + glint*(.09+.65*polish);
		// 保留背光暗部，白发和朱红祈愿布只吃少量反光。
		float visible = 1.-smoothstep(1.,14.,delta.z);
		float bounce = floor(16.*response*falloff*visible*blade_power+.5)/16.;
		lit += (1.-min(lit,vec3(1.))) * blade_tint * bounce * (1.-.55*cloth);
	}
	COLOR = vec4(mix(min(lit,vec3(1.)),vec3(1.,.83,.61),impact),1.);
}
