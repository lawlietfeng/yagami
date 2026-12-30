shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_view : hint_screen_texture,repeat_disable,filter_nearest;
uniform float horizon;
uniform float seconds;
uniform float strength;
void fragment() {
	vec2 uv=SCREEN_UV;
	float x=uv.x*640.;
	float depth=(uv.y-horizon)*360.;
	float ripple=1.6*sin(x*.04+seconds*2.8)+.68*sin(x*.15-seconds*3.5);
	if(depth<ripple) discard;
	vec2 reflected=vec2(uv.x,horizon-depth/360.);
	reflected.x+=round((1.+depth*.053)*sin(depth*1.38+seconds*3.)+sin(x*.04)*1.2)/640.;
	reflected.y+=round(sin(x*.061+seconds*1.37)*1.25)/360.;
	vec3 reflection=texture(scene_view,reflected).rgb;
	vec3 base=texture(scene_view,uv).rgb;
	float f=exp(-depth*.024);
	vec3 under=mix(base,vec3(.038,.139,.218),.55);
	vec3 water=mix(under,reflection*vec3(.53,.88,1.)+vec3(.015,.082,.13),strength*f*.68);
	float spec=step(.81,sin(x*.042-depth*.36+seconds*2.2))*step(.73,sin(depth*2.4+x*.033+seconds));
	water+=vec3(.064,.17,.20)*spec*f;
	if(depth-ripple<1.) water+=vec3(.15,.31,.33);
	COLOR=vec4(water,1.);
}
