shader_type canvas_item;
render_mode unshaded;
uniform vec4 slots;
uniform float light;
uniform bool spectral;

void fragment() {
	vec4 pixel=texture(TEXTURE,UV);
	int part=int(round(pixel.a*5.0))-1;
	if (part<0 || part>3) discard;
	if (slots[part]<0.5) discard;
	vec3 col=pixel.rgb;
	if(part==3 && spectral) col=vec3(.3,.71,.98)*(.7+col.g);
	COLOR=vec4(col*(.92+.29*light),1.);
}
